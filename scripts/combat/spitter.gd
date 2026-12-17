extends Enemy
## Spitter: keeps about `keep_distance` from the target and, with a clear line, winds up (a growing orb
## above its head, slowing down) and spits a slow magenta shot. Elites spit a three-shot fan.

@export var keep_distance := 300.0
@export var fire_range := 520.0
@export_range(0.5, 10.0, 0.1, "suffix:s") var attack_interval := 2.6
@export_range(0.1, 2.0, 0.05, "suffix:s") var windup := 0.65
@export var shot_damage := 12.0
@export var shot_speed := 340.0

var _attack_left := 1.5
var _wind_left := 0.0


func _act(delta: float, to_target: Vector2, dist: float) -> void:
	if _wind_left > 0.0:
		_steer(Vector2.ZERO, delta)
		_wind_left -= delta
		queue_redraw()
		if _wind_left <= 0.0:
			_fire(to_target)
		return
	_steer(_pursue(to_target, dist, keep_distance, 90.0), delta)
	_attack_left -= delta
	if _attack_left <= 0.0 and dist <= fire_range and _clear_line:
		_wind_left = windup
		_attack_left = attack_interval


func _fire(to_target: Vector2) -> void:
	queue_redraw()
	var dir := to_target.normalized()
	var angles: Array[float] = [0.0]
	if elite:
		angles = [-0.26, 0.0, 0.26]
	for a in angles:
		var shot := EnemyShot.new()
		shot.direction = dir.rotated(a)
		shot.speed = shot_speed
		shot.damage = shot_damage * (elite_damage_mult if elite else 1.0)
		shot.target = target
		shot.target_health = target_health
		_world().add_child(shot)
		shot.global_position = global_position


func _draw() -> void:
	if _wind_left <= 0.0:
		return
	var t := 1.0 - _wind_left / windup
	var top := Vector2(0, -78)
	draw_circle(top, 6.0 + 10.0 * t, Color(0.95, 0.2, 0.75, 0.3))
	draw_circle(top, 3.0 + 6.0 * t, Color(0.15, 0.0, 0.1))
	draw_circle(top, 2.0 + 4.5 * t, Color(0.95, 0.2, 0.75))
