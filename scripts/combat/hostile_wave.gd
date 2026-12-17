class_name HostileWave
extends Node2D
## Boss shockwave: a ring that expands on the ground from its centre. It hits the target once when the ring's
## band passes over its feet, unless the target stands in the gap (if any) or is invulnerable (dash through
## it). Dark violet with a bright edge so it never reads as a player effect.

var max_radius := 560.0
var speed := 360.0
var band := 34.0
var damage := 22.0
var gap_angle := 0.0
var gap_width := 0.0  ## Radians; 0 = no gap.
var target: Node2D
var target_health: Health
var color := Color(0.75, 0.2, 1.0)

var _radius := 0.0
var _done := false


func _ready() -> void:
	z_index = 2
	add_to_group(&"danger_zones")


func _physics_process(delta: float) -> void:
	_radius += speed * delta
	if _radius >= max_radius + band:
		queue_free()
		return
	queue_redraw()
	if _done or not is_instance_valid(target) or target_health == null:
		return
	var d := target.global_position - global_position
	if absf(Hit.ground_distance(global_position, target.global_position) - _radius) > band * 0.5 + 6.0:
		return
	if gap_width > 0.0 and absf(angle_difference(Vector2(d.x, d.y / CameraTilt.GROUND).angle(), gap_angle)) < gap_width * 0.5:
		return
	if target_health.take_damage(damage):
		_done = true


func _draw() -> void:
	var fade := clampf((max_radius + band - _radius) / 80.0, 0.0, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, CameraTilt.GROUND))
	draw_arc(Vector2.ZERO, max_radius, 0.0, TAU, 64, Color(color, 0.15 * fade), 2.0)
	var from := gap_angle + gap_width * 0.5
	var to := gap_angle - gap_width * 0.5 + TAU
	if gap_width <= 0.0:
		from = 0.0
		to = TAU
	draw_arc(Vector2.ZERO, _radius, from, to, 64, Color(color.darkened(0.3), 0.55 * fade), band)
	draw_arc(Vector2.ZERO, _radius + band * 0.5, from, to, 64, Color(1.0, 0.75, 1.0, 0.9 * fade), 3.0)
	draw_set_transform(Vector2.ZERO)
