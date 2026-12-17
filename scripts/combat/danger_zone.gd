class_name DangerZone
extends Node2D
## Telegraphed enemy attack area on the ground: a red circle (or a lane) that fills up over `delay`, then
## deals `damage` once to the target if it stands inside (ground-plane distance) and flashes. With damage 0
## it is a pure warning (e.g. a charge lane the attacker moves along). Cancels if `source` dies first.

signal detonated

enum Shape { CIRCLE, LANE }

var shape := Shape.CIRCLE
var radius := 90.0  ## Circle radius, or half the lane width.
var direction := Vector2.RIGHT  ## Lane direction.
var length := 300.0  ## Lane length.
var delay := 1.0
var damage := 0.0
var target: Node2D
var target_health: Health
var source: Enemy  ## Optional: cancels the zone if it dies.
var color := Color(1.0, 0.15, 0.1)

var _age := 0.0
var _flash := -1.0


func _ready() -> void:
	z_index = 1
	add_to_group(&"danger_zones")


func _physics_process(delta: float) -> void:
	if _flash >= 0.0:
		_flash += delta
		if _flash >= 0.18:
			queue_free()
		queue_redraw()
		return
	if source != null and (not is_instance_valid(source) or source.health.is_dead()):
		queue_free()
		return
	_age += delta
	queue_redraw()
	if _age < delay:
		return
	if damage > 0.0 and is_instance_valid(target) and target_health and contains(target.global_position):
		target_health.take_damage(damage)
	detonated.emit()
	_flash = 0.0


func contains(p: Vector2) -> bool:
	if shape == Shape.CIRCLE:
		return Hit.ground_distance(global_position, p) <= radius
	var local := p - global_position
	var along := local.dot(direction)
	return along >= 0.0 and along <= length and absf(local.dot(direction.orthogonal())) <= radius


func _draw() -> void:
	var t := clampf(_age / delay, 0.0, 1.0) if delay > 0.0 else 1.0
	if _flash >= 0.0:
		var a := 1.0 - _flash / 0.18
		_shape(Color(1.0, 0.85, 0.6, 0.6 * a), 1.0)
		return
	var pulse := 0.5 + 0.5 * sin(_age * 20.0)
	_shape(Color(color, 0.12), 1.0)
	_shape(Color(color, 0.25 + 0.1 * pulse), t)
	if shape == Shape.CIRCLE:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, CameraTilt.GROUND))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 40, Color(color, 0.9), 3.0)
		draw_set_transform(Vector2.ZERO)
	else:
		var side := direction.orthogonal() * radius
		var end := direction * length
		draw_polyline(PackedVector2Array([side, end + side, end - side, -side, side]), Color(color, 0.9), 2.5)


## Filled zone; `fill` 0..1 grows the circle from the centre or the lane from its start.
func _shape(c: Color, fill: float) -> void:
	if fill <= 0.02:
		return
	if shape == Shape.CIRCLE:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, CameraTilt.GROUND))
		draw_circle(Vector2.ZERO, radius * fill, c)
		draw_set_transform(Vector2.ZERO)
	else:
		var side := direction.orthogonal() * radius
		var end := direction * length * fill
		draw_colored_polygon(PackedVector2Array([side, end + side, end - side, -side]), c)
