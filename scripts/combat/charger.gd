extends Enemy
## Charger: pursues, then within `trigger_range` stops and telegraphs a charge lane that tracks the target
## until `lock_time` before the charge, rushes along the locked lane (stops at walls), and recovers briefly.

enum State { CHASE, AIM, CHARGE, RECOVER }

@export var trigger_range := 360.0
@export_range(0.2, 3.0, 0.05, "suffix:s") var windup := 0.8
@export_range(0.0, 1.0, 0.05, "suffix:s") var lock_time := 0.3  ## Direction is fixed for this long before charging.
@export var charge_speed := 640.0
@export_range(0.1, 2.0, 0.05, "suffix:s") var charge_time := 0.5
@export_range(0.1, 3.0, 0.05, "suffix:s") var recover_time := 0.9
@export_range(0.5, 10.0, 0.1, "suffix:s") var charge_cooldown := 2.5
@export var charge_damage := 22.0
@export var lane_width := 26.0

var state := State.CHASE
var _left := 0.0
var _cooldown := 1.0
var _dir := Vector2.RIGHT
var _lane: DangerZone
var _base_contact := 0.0


func _ready() -> void:
	super()
	_base_contact = contact_damage


func _act(delta: float, to_target: Vector2, dist: float) -> void:
	_left -= delta
	match state:
		State.CHASE:
			_cooldown -= delta
			_steer(_pursue(to_target, dist, hold_distance, hold_distance), delta)
			if _cooldown <= 0.0 and dist <= trigger_range and _clear_line:
				state = State.AIM
				_left = windup
				_dir = to_target.normalized()
				_lane = DangerZone.new()
				_lane.shape = DangerZone.Shape.LANE
				_lane.radius = lane_width
				_lane.length = charge_speed * _charge_time()
				_lane.delay = windup
				_lane.source = self
				_world().add_child(_lane)
				_lane.global_position = global_position
		State.AIM:
			velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-12.0 * delta))
			if _left > lock_time and dist > 1.0:
				_dir = to_target / dist
			if is_instance_valid(_lane):
				_lane.direction = _dir
				_lane.global_position = global_position
			if _left <= 0.0:
				state = State.CHARGE
				_left = _charge_time()
				contact_damage = charge_damage * (elite_damage_mult if elite else 1.0)
		State.CHARGE:
			velocity = _dir * charge_speed * (1.0 - slow * 0.5)
			if _left <= 0.0 or get_slide_collision_count() > 0:
				state = State.RECOVER
				_left = recover_time
				contact_damage = _base_contact
		State.RECOVER:
			velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-10.0 * delta))
			if _left <= 0.0:
				state = State.CHASE
				_cooldown = charge_cooldown
	if state == State.RECOVER or state == State.AIM:
		queue_redraw()


func _charge_time() -> float:
	return charge_time * (1.3 if elite else 1.0)


func _draw() -> void:
	if state == State.RECOVER:  # dazed: small circling dots
		var t := Time.get_ticks_msec() / 1000.0
		for i in 3:
			var a := t * 5.0 + TAU * i / 3.0
			draw_circle(Vector2(cos(a) * 14.0, -62.0 + sin(a) * 5.0), 3.0, Color(0.85, 0.85, 0.9))
