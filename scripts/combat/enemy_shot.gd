class_name EnemyShot
extends Node2D
## Enemy projectile: flies straight, damages the target when it reaches its body, stops at world geometry or
## at its range. Drawn as a dark-ringed magenta orb (never gold/blue like player attacks).

var direction := Vector2.RIGHT
var speed := 380.0
var max_range := 750.0
var damage := 10.0
var hit_radius := 16.0
var target: Node2D
var target_health: Health
var world_mask := 1
var color := Color(0.95, 0.2, 0.75)
var height := 30.0

var _travelled := 0.0


func _ready() -> void:
	add_to_group(&"enemy_shots")


func _physics_process(delta: float) -> void:
	var step := speed * delta
	var to := global_position + direction * step
	var query := PhysicsRayQueryParameters2D.create(global_position, to, world_mask)
	if not get_world_2d().direct_space_state.intersect_ray(query).is_empty():
		queue_free()
		return
	global_position = to
	_travelled += step
	if is_instance_valid(target) and global_position.distance_to(target.global_position) <= hit_radius:
		if target_health:
			target_health.take_damage(damage)
		queue_free()
		return
	if _travelled >= max_range:
		queue_free()
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, CameraTilt.GROUND))
	draw_circle(Vector2.ZERO, 7.0, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO)
	var top := Vector2(0, -height)
	var pulse := 1.0 + 0.2 * sin(_travelled * 0.06)
	draw_line(top, top - direction * 18.0, Color(color, 0.4), 8.0)
	draw_circle(top, 13.0 * pulse, Color(color, 0.25))
	draw_circle(top, 9.0, Color(0.15, 0.0, 0.1))
	draw_circle(top, 6.5, color)
	draw_circle(top, 2.5, Color(0.2, 0.0, 0.15))
