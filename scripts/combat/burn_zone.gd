class_name BurnZone
extends Node2D
## Burning ground along a path (or around one point): every `tick` it damages each enemy within `radius`
## (ground distance) of the path once, however many segments overlap it, for `duration`. Flames flicker
## and fade at the end. Credits `source`. World-space node (add to the world at the origin).

var points := PackedVector2Array()
var radius := 60.0
var duration := 3.0
var tick := 0.4
var damage := 10.0
var crit_chance := 0.0
var source: Object
var color := Color(1.0, 0.45, 0.1)

var _age := 0.0
var _tick_left := 0.0
var _bounds := Rect2()


func _ready() -> void:
	z_index = -1
	_bounds = Rect2(points[0], Vector2.ZERO)
	for p in points:
		_bounds = _bounds.expand(p)
	_bounds = _bounds.grow(radius / CameraTilt.GROUND + 40.0)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= duration:
		queue_free()
		return
	_tick_left -= delta
	if _tick_left > 0.0:
		return
	_tick_left = tick
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		var p := enemy.global_position
		if _bounds.has_point(p) and path_distance(points, p) <= radius + enemy.body_radius:
			Hit.deal(enemy.health, damage, crit_chance, source, Hit.BURN)


func _process(_delta: float) -> void:
	queue_redraw()


## Smallest ground-plane distance from `p` to the polyline (a single point counts as a circle centre).
static func path_distance(path: PackedVector2Array, p: Vector2) -> float:
	var g := CameraTilt.GROUND
	var q := Vector2(p.x, p.y / g)
	if path.size() == 1:
		return q.distance_to(Vector2(path[0].x, path[0].y / g))
	var best := INF
	for i in path.size() - 1:
		var a := Vector2(path[i].x, path[i].y / g)
		var b := Vector2(path[i + 1].x, path[i + 1].y / g)
		best = minf(best, q.distance_to(Geometry2D.get_closest_point_to_segment(q, a, b)))
	return best


func _draw() -> void:
	var fade := clampf((duration - _age) / 0.5, 0.0, 1.0) * minf(_age / 0.1, 1.0)
	var t := Time.get_ticks_msec() / 1000.0
	var w := radius * 2.0 * CameraTilt.GROUND
	if points.size() == 1:
		draw_set_transform(points[0], 0.0, Vector2(1.0, CameraTilt.GROUND))
		draw_circle(Vector2.ZERO, radius, Color(color.darkened(0.3), 0.35 * fade))
		draw_circle(Vector2.ZERO, radius * 0.6, Color(color, 0.35 * fade))
		draw_set_transform(Vector2.ZERO)
	else:
		draw_polyline(points, Color(color.darkened(0.3), 0.35 * fade), w)
		draw_polyline(points, Color(color, 0.4 * fade), w * 0.55)
		draw_polyline(points, Color(1.0, 0.85, 0.4, 0.5 * fade), w * 0.15)
	var step := maxi(1, int(points.size() / 14.0))
	for i in range(0, points.size(), step):
		for k in (3 if points.size() == 1 else 2):
			var s0 := float(i * 7 + k * 13)
			var off := Vector2(sin(s0) * radius * 0.6, cos(s0 * 1.3) * radius * 0.6 * CameraTilt.GROUND)
			var base := points[i] + off
			var h := (16.0 + 10.0 * sin(t * 9.0 + s0)) * fade * (1.0 if points.size() > 1 else 1.3)
			draw_colored_polygon(PackedVector2Array([base + Vector2(-6, 0), base + Vector2(0, -h), base + Vector2(6, 0)]),
				Color(1.0, 0.55 + 0.25 * sin(t * 7.0 + s0), 0.1, 0.85 * fade))
