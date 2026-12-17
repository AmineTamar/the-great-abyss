class_name XpField
extends Node2D
## All dropped pickups of a run in one node: XP crystals (value sets colour and size) and healing orbs.
## They stay until collected. Within the pickup radius of the collector they are pulled in, accelerating, and
## collected on contact. Drops merge into a nearby pickup of the same kind (and into the nearest one beyond
## `max_pickups`), so object counts stay low. Drawn as one triangle mesh; redrawn only when something changes.

signal collected(kind: int, value: float)

enum Kind { XP, HEAL }

@export var pickup_radius := 100.0  ## Base attraction radius (scaled by `pickup_mult`).
@export var collect_distance := 22.0
@export var merge_radius := 30.0
@export var max_pickups := 300
@export var pull_start_speed := 150.0
@export var pull_acceleration := 2600.0
@export var pull_max_speed := 1500.0
@export var tiers := PackedFloat32Array([1.0, 4.0, 12.0, 40.0])  ## Minimum value per colour tier.
@export var tier_colors := PackedColorArray([Color(0.35, 0.7, 1.0), Color(0.35, 1.0, 0.5), Color(0.8, 0.45, 1.0), Color(1.0, 0.85, 0.25)])

var collector: Node2D
var pickup_mult := 1.0
var _pos := PackedVector2Array()
var _value := PackedFloat32Array()
var _kind := PackedInt32Array()
var _speed := PackedFloat32Array()  ## 0 = resting, > 0 = being pulled.
var _dirty := true
var _indices := PackedInt32Array()  ## Mesh buffers, reused between redraws.
var _points := PackedVector2Array()
var _colors := PackedColorArray()


func _ready() -> void:
	z_index = -1


func count() -> int:
	return _pos.size()


func drop(pos: Vector2, value: float, kind := Kind.XP) -> void:
	if value <= 0.0:
		return
	var nearest := -1
	var nearest_d := INF
	for i in _pos.size():
		if _kind[i] != kind or _speed[i] > 0.0:
			continue
		var d := _pos[i].distance_squared_to(pos)
		if d < nearest_d:
			nearest_d = d
			nearest = i
	if nearest >= 0 and (nearest_d <= merge_radius * merge_radius or _pos.size() >= max_pickups):
		_value[nearest] += value
	else:
		_pos.append(pos + Vector2(randf_range(-6, 6), randf_range(-4, 4)))
		_value.append(value)
		_kind.append(kind)
		_speed.append(0.0)
	_dirty = true


func clear() -> void:
	_pos.clear()
	_value.clear()
	_kind.clear()
	_speed.clear()
	_dirty = true


func _physics_process(delta: float) -> void:
	if collector == null:
		return
	var to := collector.global_position + Vector2(0, -20)
	var radius := pickup_radius * pickup_mult
	var i := _pos.size() - 1
	while i >= 0:
		var d := _pos[i].distance_to(to)
		if _speed[i] <= 0.0 and d <= radius:
			_speed[i] = pull_start_speed
		if _speed[i] > 0.0:
			_speed[i] = minf(_speed[i] + pull_acceleration * delta, pull_max_speed)
			var step := _speed[i] * delta
			if d <= collect_distance + step:
				var kind := _kind[i]
				var value := _value[i]
				_remove(i)
				collected.emit(kind, value)
			else:
				_pos[i] += (to - _pos[i]) / d * step
			_dirty = true
		i -= 1
	if _dirty:
		_dirty = false
		queue_redraw()


func _remove(i: int) -> void:
	_pos.remove_at(i)
	_value.remove_at(i)
	_kind.remove_at(i)
	_speed.remove_at(i)


func _draw() -> void:
	if _pos.is_empty():
		return
	_indices.clear()
	_points.clear()
	_colors.clear()
	for i in _pos.size():
		var color := Color(1.0, 0.35, 0.45)
		var size := 9.0
		if _kind[i] == Kind.XP:
			var tier := 0
			for t in tiers.size():
				if _value[i] >= tiers[t]:
					tier = t
			color = tier_colors[tier]
			size = 5.0 + 2.5 * tier
		var p := _pos[i] - global_position
		var top := p + Vector2(0, -size * 1.2)
		_quad(p, Vector2(size * 0.9, size * 0.35), Color(0, 0, 0, 0.3))  # shadow
		_quad(top, Vector2(size * 0.8, size * 1.25), color.darkened(0.55))
		_quad(top, Vector2(size * 0.55, size), color)
		_quad(top + Vector2(-size * 0.15, -size * 0.3), Vector2(size * 0.18, size * 0.3), Color(1, 1, 1, 0.8))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _indices, _points, _colors)


## Diamond with half-extents `r` around `c`.
func _quad(c: Vector2, r: Vector2, color: Color) -> void:
	var first := _points.size()
	_points.append_array([c + Vector2(0, -r.y), c + Vector2(r.x, 0), c + Vector2(0, r.y), c + Vector2(-r.x, 0)])
	for k in 4:
		_colors.append(color)
	_indices.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
