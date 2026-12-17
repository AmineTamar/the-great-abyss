class_name Enemy
extends CharacterBody2D
## Melee pursuer and base for every enemy type. Walks straight at its target when its body fits along the
## line, otherwise follows a shared FlowField; keeps soft separation via a CrowdGrid (stronger when
## overlapping, sidestepping neighbours that block the way) and eases off just short of the target so crowds
## ring it instead of stacking on one point. Velocity follows the desired direction smoothly and never exceeds
## the current speed. Deals contact damage. Collides with world geometry only, so it never blocks the player.
## Optionally spawns inert (no collision, damage or targeting) during a warning. Joins the "enemies" group
## when active. Variants override _act() (see spitter.gd, charger.gd, exploder.gd, hollow_warden.gd).

signal killed(enemy: Enemy)

@export var speed := 175.0
@export_range(0.0, 0.5, 0.01) var speed_variation := 0.05  ## ± fraction of `speed`, rolled once per enemy.
@export var contact_damage := 10.0
@export var contact_range := 24.0  ## Feet-to-feet distance that counts as touching the target.
@export var xp_value := 1.0  ## XP dropped on death.
@export var is_boss := false  ## Bosses ignore stagger and knockback.
@export_range(0.0, 1.0, 0.05) var slow_resistance := 0.0  ## Fraction of incoming slows ignored.
@export_range(0.05, 1.0, 0.01, "suffix:s") var sight_check_interval := 0.25
@export_flags_2d_physics var sight_mask := 1

@export_group("Crowd")
@export var separation_radius := 38.0  ## Neighbours closer than this push apart (body ≈ 40 px wide).
@export var separation_strength := 1.0
@export var overlap_push := 3.0  ## Extra push when bodies overlap deeply (grows with overlap³).
@export_range(0.0, 2.0, 0.05) var sidestep := 0.3  ## Turns the part of the push that blocks the way into sideways movement.
@export var crowd_patience := 2.0  ## Near the target, pursuit is divided by (1 + this × crowding ahead): enemies queue instead of packing in.
@export var patience_range := 200.0  ## Patience applies fully within this distance of the target and fades out over the same distance beyond.
@export var hold_distance := 16.0  ## Pursuit eases to zero at this distance from the target (backs off if closer).
@export var steering := 10.0  ## How quickly velocity follows the desired direction (1/s). Lower = smoother.

@export_group("Elite")
@export var elite_health_mult := 4.0
@export var elite_damage_mult := 1.5
@export var elite_speed_mult := 1.1
@export var elite_xp_mult := 6.0

var target: Node2D
var target_health: Health
var flow: FlowField
var crowd: CrowdGrid
var spawn_warning_left := 0.0
var move_dir := Vector2.DOWN  ## Last movement direction (for visuals).
var elite := false
var self_destructed := false  ## Died by its own attack (no reward).
var body_radius := 10.0  ## Feet collision radius.
var slow := 0.0  ## Current slow fraction.
var radiance_left := 0.0  ## Radiance mark time left (see Radiance).
var radiance_mark := -1  ## Ability that applied the mark (Radiance.Q / Radiance.E), -1 = none.
var fleeing := false  ## Frightened: runs away harmlessly, then vanishes (no reward).
var quiet_death := false  ## Skip death effects (vanishing enemies).
var shatter_left := 0.0  ## Frost: explodes on death while > 0.
var shatter_source: Object

var _active_layer := 0
var _clear_line := false
var _sight_timer := 0.0
var _sight_query := PhysicsShapeQueryParameters2D.new()
var _side := 1.0  ## Current sidestep side.
var _slow_left := 0.0
var _stagger_left := 0.0
var _knockback := Vector2.ZERO
var _flee_from := Vector2.ZERO
var _flee_left := 0.0

@onready var health: Health = $Health


## Turns this enemy into an elite. Call before adding it to the tree.
func make_elite() -> void:
	elite = true
	var h := get_node(^"Health") as Health
	h.max_health *= elite_health_mult
	contact_damage *= elite_damage_mult
	speed *= elite_speed_mult
	xp_value *= elite_xp_mult


func _ready() -> void:
	health.died.connect(_on_died)
	speed *= 1.0 + randf_range(-speed_variation, speed_variation)
	_side = 1.0 if randf() < 0.5 else -1.0
	_active_layer = collision_layer
	_sight_timer = 0.0  # check on the first active tick, so open-ground enemies never wake the flow field
	var feet := ($Feet as CollisionShape2D).shape
	_sight_query.shape = feet  # body-wide check: gaps it cannot fit count as blocked
	_sight_query.collision_mask = sight_mask
	if feet is CircleShape2D:
		body_radius = (feet as CircleShape2D).radius
	if spawn_warning_left > 0.0:
		collision_layer = 0
	else:
		_activate()


func is_spawning() -> bool:
	return spawn_warning_left > 0.0


## Slows by `amount` (0..1, reduced by `slow_resistance`) for `duration`; the strongest slow wins.
func apply_slow(amount: float, duration: float) -> void:
	amount *= 1.0 - slow_resistance
	if amount >= slow or _slow_left <= 0.0:
		slow = amount
	_slow_left = maxf(_slow_left, duration)


## Interrupts movement and attacks for `duration` and pushes by `knockback` (px/s, decaying). Elites resist;
## bosses ignore it.
func stagger(duration: float, knockback: Vector2) -> void:
	if is_boss or fleeing:
		return
	if elite:
		duration *= 0.3
		knockback *= 0.3
	_stagger_left = maxf(_stagger_left, duration)
	_knockback = knockback


func is_staggered() -> bool:
	return _stagger_left > 0.0


## Turns away from `from` and runs, harmless and untargetable, then vanishes after `duration`. No reward.
func flee(from: Vector2, duration: float) -> void:
	if is_boss or health.is_dead():
		return
	fleeing = true
	self_destructed = true
	contact_damage = 0.0
	remove_from_group(&"enemies")
	_flee_from = from
	_flee_left = duration
	_stagger_left = 0.0


## Removes the enemy without death effects or rewards.
func vanish() -> void:
	quiet_death = true
	self_destruct()


func move_speed() -> float:
	return speed * (1.0 - slow)


func _physics_process(delta: float) -> void:
	if spawn_warning_left > 0.0:
		spawn_warning_left -= delta
		if spawn_warning_left <= 0.0:
			_activate()
		return
	if target == null:
		return
	if _slow_left > 0.0:
		_slow_left -= delta
		if _slow_left <= 0.0:
			slow = 0.0
	if radiance_left > 0.0:
		radiance_left -= delta
		if radiance_left <= 0.0:
			radiance_mark = -1
	shatter_left = maxf(shatter_left - delta, 0.0)
	if fleeing:
		var away := global_position - _flee_from
		velocity = away.normalized() * speed * 1.3 if away.length_squared() > 1.0 else Vector2.RIGHT * speed
		move_dir = velocity.normalized()
		move_and_slide()
		_flee_left -= delta
		modulate.a = clampf(_flee_left / 0.6, 0.0, 1.0)
		if _flee_left <= 0.0:
			vanish()
		return
	if _stagger_left > 0.0:
		_stagger_left -= delta
		velocity = _knockback
		_knockback = _knockback.lerp(Vector2.ZERO, 1.0 - exp(-7.0 * delta))
		move_and_slide()
		return
	var to_target := target.global_position - global_position
	var dist := to_target.length()
	_sight_timer -= delta
	if _sight_timer <= 0.0:
		_sight_timer += sight_check_interval
		_sight_query.transform = Transform2D(0.0, global_position)
		_sight_query.motion = to_target
		_clear_line = get_world_2d().direct_space_state.cast_motion(_sight_query)[0] >= 1.0
	_act(delta, to_target, dist)
	if velocity.length_squared() > 1.0:
		move_dir = velocity.normalized()
	move_and_slide()
	if contact_damage > 0.0 and dist <= contact_range and target_health:
		target_health.take_damage(contact_damage)


## Behaviour hook: sets `velocity` for this tick. Default: pursue the target.
func _act(delta: float, to_target: Vector2, dist: float) -> void:
	_steer(_pursue(to_target, dist, hold_distance, hold_distance), delta)


## Eases velocity toward `desired` (length ≤ 1, scaled by the current speed).
func _steer(desired: Vector2, delta: float) -> void:
	velocity = velocity.lerp(desired.limit_length(1.0) * move_speed(), 1.0 - exp(-steering * delta))


## Desired movement toward the target with crowd separation. Pursuit eases to zero at `hold` and backs off
## (at most half speed) when closer; `ease_over` is the distance over which it ramps.
func _pursue(to_target: Vector2, dist: float, hold: float, ease_over: float) -> Vector2:
	var desired := Vector2.ZERO
	if dist > 0.01:
		var path := to_target / dist
		if not _clear_line and flow:
			path = flow.direction(global_position, target.global_position)
		var chase := clampf((dist - hold) / ease_over, -0.5, 1.0)
		desired = path * chase
		if crowd:
			var push := crowd.separation(self, separation_radius, overlap_push, path) * separation_strength
			if chase > 0.0:  # wait behind blocking neighbours, and edge around them
				var patience := crowd_patience * clampf(2.0 - dist / patience_range, 0.0, 1.0)
				desired = (path / (1.0 + patience * crowd.crowding) + _sidestep(push, path)) * chase
			desired += push
	return desired


## Sideways movement around neighbours that push back against `path`, on the current side (per-enemy random at
## spawn; changes only when the other side is clearly more open).
func _sidestep(push: Vector2, path: Vector2) -> Vector2:
	var blocked := -push.dot(path)
	if blocked <= 0.0 or sidestep <= 0.0:
		return Vector2.ZERO
	var lateral := path.orthogonal()
	var open := push.dot(lateral)
	if absf(open) > 0.5 * blocked:  # switch sides only when the other side is clearly open (no flip-flopping)
		_side = signf(open)
	return lateral * _side * blocked * sidestep


## Where enemy attacks (shots, zones) should be added: the projectile container, else the parent.
func _world() -> Node:
	var c := get_tree().get_first_node_in_group(&"projectile_container")
	return c if c else get_parent()


## Dies by its own attack: no XP, no kill credit.
func self_destruct() -> void:
	self_destructed = true
	health.kill()


func _activate() -> void:
	collision_layer = _active_layer
	add_to_group(&"enemies")


func _on_died() -> void:
	if shatter_left > 0.0 and is_instance_valid(shatter_source) and not quiet_death:
		shatter_source.call_deferred(&"shatter", global_position)  # deferred: no deep death chains
	remove_from_group(&"enemies")
	collision_layer = 0
	set_physics_process(false)
	killed.emit(self)
	queue_free()
