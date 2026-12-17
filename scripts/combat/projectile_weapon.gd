class_name ProjectileWeapon
extends Node2D
## Automatic projectile weapon. Fires toward `manual_direction` when set, otherwise at a sticky automatic
## target: the current target is kept until it dies, leaves range or loses its line of fire, or another
## valid enemy is clearly closer (`switch_distance_ratio`). Searches run at most every
## `retarget_interval`. Holds fire without a direction; switching modes never resets the cooldown.
## Place at the owner's feet; projectiles go to the "projectile_container" group node.
## With `aim_source` set it follows that weapon's aim instead of targeting on its own (secondary weapons).
## Exported values are the rank-1 base; `rank` bonuses (Upgrades) and run-wide `stats` apply on use.
## Rank behaviours: impact bursts (blast), burning ground (burn), delayed extra volleys (volley).
## Automatic targeting prefers an engaged boss unless another enemy is within `threat_radius`.

signal fired(direction: Vector2)

@export var weapon_id := &"magic_bolt"
@export var damage := 10.0
@export_range(0.05, 5.0, 0.01, "or_greater", "suffix:s") var attack_interval := 0.35
@export var projectile_speed := 1400.0
@export var attack_range := 600.0
@export_range(1, 12) var projectile_count := 1
@export_range(0.0, 90.0, 1.0, "suffix:°") var spread_degrees := 12.0  ## Between projectiles when count > 1.
@export_range(0, 20) var pierce := 0
@export var explosion_radius := 0.0  ## > 0: projectiles burst on impact (area damage).
@export var aim_source: ProjectileWeapon

@export_group("Targeting")
@export_range(0.0, 1.0, 0.01) var switch_distance_ratio := 0.8  ## Switch only to an enemy closer than this × the current distance.
@export_range(0.0, 0.5, 0.01, "suffix:s") var retarget_interval := 0.1
@export_flags_2d_physics var hit_mask := 1 | 4
@export_flags_2d_physics var sight_mask := 1  ## Geometry that blocks automatic targeting.
@export var target_group := &"enemies"
@export var max_sight_checks := 6  ## Nearest candidates tested for a clear line of fire.
@export var threat_radius := 150.0  ## Closer enemies win over the boss.
@export_range(0.05, 1.0, 0.01, "suffix:s") var volley_delay := 0.2

@export_group("Projectile visuals")
@export var projectile_color := Color(1.0, 0.84, 0.3)
@export var projectile_height := 30.0  ## Visual height of the bolt above the ground.
@export var projectile_radius := 6.0
@export var projectile_glow_radius := 12.0
@export var projectile_trail_length := 50.0  ## ≈ 2 ticks of travel at 1400 px/s, so fast bolts read as a streak.
@export_enum("Bolt", "Blade", "Ember") var projectile_style := 0
@export var impact_effect := true

var rank := 1
var stats: RunStats  ## Optional run modifiers.
var damage_dealt := 0.0
var manual_direction := Vector2.ZERO  ## Non-zero = manual aim (set by the owner every tick).
var target: Node2D  ## Current automatic target, or null.
var aim_direction := Vector2.DOWN  ## Last direction the weapon aimed at (for indicators).
var has_aim := false  ## True while aiming manually or at a target.
var _cooldown := 0.0
var _retarget_left := 0.0
var _tracking := false  ## A target was assigned. (A freed target compares equal to null, so track it separately.)
var _volleys_left := 0
var _volley_timer := 0.0


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if is_instance_valid(aim_source):
		has_aim = aim_source.has_aim
		aim_direction = aim_source.current_direction()
	elif manual_direction != Vector2.ZERO:
		aim_direction = manual_direction
		has_aim = true
	else:
		_update_target(delta)
		has_aim = target != null
		if has_aim:
			aim_direction = (target.global_position - global_position).normalized()
	if has_aim and _cooldown <= 1e-5:
		_fire(aim_direction)
		_cooldown = effective_interval()
		_volleys_left = roundi(Upgrades.bonus(weapon_id, rank, "volley"))
		_volley_timer = volley_delay
	elif _volleys_left > 0:
		_volley_timer -= delta
		if _volley_timer <= 0.0:
			_volleys_left -= 1
			_volley_timer = volley_delay
			_fire(aim_direction)


## Attack interval after rank and run bonuses.
func effective_interval() -> float:
	return attack_interval / ((stats.attack_speed if stats else 1.0) * (1.0 + Upgrades.bonus(weapon_id, rank, "speed")))


func effective_damage() -> float:
	return damage * (1.0 + Upgrades.bonus(weapon_id, rank, "damage")) * (stats.damage_mult if stats else 1.0)


func effective_count() -> int:
	return projectile_count + roundi(Upgrades.bonus(weapon_id, rank, "count")) + (stats.extra_projectiles if stats else 0)


## Direction the next attack will take, valid between ticks too (for indicators): the manual direction,
## else toward the current target, else the last aim.
func current_direction() -> Vector2:
	if manual_direction != Vector2.ZERO:
		return manual_direction
	if is_instance_valid(target):
		var to_target := target.global_position - global_position
		if to_target.length_squared() > 0.01:
			return to_target.normalized()
	return aim_direction


func _update_target(delta: float) -> void:
	_retarget_left -= delta
	if _tracking and (not is_instance_valid(target) or not _in_range(target)):
		target = null  # dead, freed or out of range: replace now
		_tracking = false
		_retarget_left = 0.0
	if _retarget_left > 0.0:
		return
	_retarget_left = retarget_interval
	var boss := get_tree().get_first_node_in_group(&"boss") as Node2D
	if boss and _in_range(boss) and _clear_line(boss) and find_target(threat_radius * threat_radius) == null:
		target = boss
		_tracking = true
		return
	if target == null or not _clear_line(target):
		target = find_target()
		_tracking = target != null
		return
	var current := global_position.distance_squared_to(target.global_position)
	var closer := find_target(current * switch_distance_ratio * switch_distance_ratio)
	if closer:
		target = closer


## Nearest member of `target_group` closer than sqrt(max_dist_sq) (default: attack range) with a clear
## line of fire, or null.
func find_target(max_dist_sq := -1.0) -> Node2D:
	if max_dist_sq < 0.0:
		max_dist_sq = attack_range * attack_range
	var origin := global_position
	var dists := PackedFloat64Array()
	var nodes: Array[Node2D] = []
	for node in get_tree().get_nodes_in_group(target_group):
		var enemy := node as Node2D
		var d := origin.distance_squared_to(enemy.global_position)
		if d < max_dist_sq:
			dists.append(d)
			nodes.append(enemy)
	for _attempt in mini(nodes.size(), max_sight_checks):  # nearest first (ties: lower instance id), no full sort
		var best := -1
		for i in dists.size():
			if dists[i] == INF:
				continue
			if best < 0 or dists[i] < dists[best] \
					or (dists[i] == dists[best] and nodes[i].get_instance_id() < nodes[best].get_instance_id()):
				best = i
		if _clear_line(nodes[best]):
			return nodes[best]
		dists[best] = INF
	return null


func _in_range(node: Node2D) -> bool:
	return is_instance_valid(node) and node.is_in_group(target_group) \
		and global_position.distance_squared_to(node.global_position) <= attack_range * attack_range


func _clear_line(node: Node2D) -> bool:
	var query := PhysicsRayQueryParameters2D.create(global_position, node.global_position, sight_mask)
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _fire(dir: Vector2) -> void:
	var parent := get_tree().get_first_node_in_group(&"projectile_container")
	if parent == null:
		parent = get_tree().current_scene if get_tree().current_scene else get_tree().root
	var spread := deg_to_rad(spread_degrees)
	var count := effective_count()
	var dmg := effective_damage()
	var extra_pierce := roundi(Upgrades.bonus(weapon_id, rank, "pierce")) + (stats.extra_pierce if stats else 0)
	var area := (1.0 + Upgrades.bonus(weapon_id, rank, "area")) * (stats.area_mult if stats else 1.0)
	for i in count:
		var p := Projectile.new()
		p.direction = dir.rotated((i - (count - 1) / 2.0) * spread)
		p.speed = projectile_speed
		p.max_range = attack_range
		p.damage = dmg
		p.pierce = pierce + extra_pierce
		p.crit_chance = stats.crit_chance if stats else 0.0
		p.source = self
		p.explosion_radius = explosion_radius * area
		p.style = projectile_style
		p.blast = Upgrades.bonus(weapon_id, rank, "blast") > 0.0
		p.burn = roundi(Upgrades.bonus(weapon_id, rank, "burn"))
		p.hit_mask = hit_mask
		p.color = projectile_color
		p.height = projectile_height
		p.radius = projectile_radius
		p.glow_radius = projectile_glow_radius
		p.trail_length = projectile_trail_length
		p.impact_effect = impact_effect
		parent.add_child(p)
		p.global_position = global_position
	fired.emit(dir)
