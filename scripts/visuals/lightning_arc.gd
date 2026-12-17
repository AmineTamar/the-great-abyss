extends Node2D
## Short-lived thick jagged lightning through `points` (world space) with small side branches and a bright core.
## Visual only; frees itself.

var points := PackedVector2Array()
var color := Color(0.7, 0.75, 1.0)
var lifetime := 0.22

var _age := 0.0
var _jagged := PackedVector2Array()
var _branches: Array[PackedVector2Array] = []


func _ready() -> void:
	z_index = 35
	top_level = true
	for i in points.size() - 1:
		var a := points[i]
		var b := points[i + 1]
		var side := (b - a).orthogonal().normalized()
		for s in 5:
			var t := s / 5.0
			_jagged.append(a.lerp(b, t) + side * (randf_range(-9.0, 9.0) if s > 0 else 0.0))
	if not points.is_empty():
		_jagged.append(points[points.size() - 1])
	for i in range(2, _jagged.size() - 1, 3):  # side branches
		var from := _jagged[i]
		var dir := (_jagged[i] - _jagged[i - 1]).normalized().rotated(randf_range(-1.0, 1.0))
		var b := PackedVector2Array([from])
		for k in 3:
			b.append(b[b.size() - 1] + dir.rotated(randf_range(-0.6, 0.6)) * randf_range(10.0, 18.0))
		_branches.append(b)


func _process(delta: float) -> void:
	_age += delta
	if _age >= lifetime:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	if _jagged.size() < 2:
		return
	var a := 1.0 - _age / lifetime
	draw_polyline(_jagged, Color(color, 0.3 * a), 16.0)
	draw_polyline(_jagged, Color(color.lightened(0.3), 0.8 * a), 6.0)
	draw_polyline(_jagged, Color(1, 1, 1, a), 2.5)
	for b in _branches:
		draw_polyline(b, Color(color.lightened(0.4), 0.7 * a), 2.5)
	for i in range(1, points.size()):
		draw_circle(points[i], 14.0 * a, Color(color, 0.5 * a))
		draw_circle(points[i], 7.0 * a, Color(1, 1, 1, 0.9 * a))
