@warning_ignore_start("integer_division")
class_name FlowField
extends Node
## Shared grid navigation toward one target. A breadth-first search from the target's cell runs only
## when the target changes cell (throttled) and some agent has used the field since the last search,
## so the cost does not grow with the number of agents and open arenas rarely pay it at all.
## A cell is blocked when an agent of `agent_radius` centred there would overlap `obstacle_mask`.

@export var bounds := Rect2(160, 220, 1680, 720)  ## Area covered by the grid (screen space).
@export var cell_size := 20.0
@export var agent_radius := 10.0
@export_flags_2d_physics var obstacle_mask := 1
@export_range(0.02, 1.0, 0.01, "suffix:s") var rebuild_interval := 0.15

const DX: Array[int] = [1, -1, 0, 0, 1, 1, -1, -1]
const DY: Array[int] = [0, 0, 1, -1, 1, -1, 1, -1]

var target: Node2D

var _w := 0
var _h := 0
var _blocked := PackedByteArray()
var _dist := PackedInt32Array()  ## Steps to the target cell; -1 = unreachable.
var _next := PackedInt32Array()  ## Cached best neighbour per cell for this build; -2 = not computed.
var _target_cell := -1
var _since_build := INF
var _used := true  ## An agent asked for a direction since the last search.


func _physics_process(delta: float) -> void:
	if _blocked.is_empty():
		_build_grid()
	_since_build += delta
	if target and _used and _since_build >= rebuild_interval:
		var cell := _cell_index(target.global_position)
		if cell != _target_cell and cell >= 0:
			_rebuild(cell)


func is_ready() -> bool:
	return _target_cell >= 0


## Direction an agent at `from` should move to reach the target along walkable cells.
## Off-grid or unreachable positions fall back to a straight line.
func direction(from: Vector2, target_pos: Vector2) -> Vector2:
	var straight := (target_pos - from).normalized()
	_used = true
	var i := _cell_index(from)
	if i < 0 or _target_cell < 0:
		return straight
	if _next[i] == -2:
		_next[i] = _best_neighbour(i, target_pos)
	if _next[i] < 0:
		return straight
	return (_cell_center(_next[i]) - from).normalized()


## A random walkable point connected to the target's area, or Vector2.INF if none was found.
func random_reachable_point(attempts := 12) -> Vector2:
	if _target_cell < 0:
		return Vector2.INF
	for t in attempts:
		var i := randi() % _dist.size()
		if _dist[i] > 0:
			return _cell_center(i)
	return Vector2.INF


func _build_grid() -> void:
	_w = ceili(bounds.size.x / cell_size)
	_h = ceili(bounds.size.y / cell_size)
	_blocked.resize(_w * _h)
	_dist.resize(_w * _h)
	_next.resize(_w * _h)
	var shape := CircleShape2D.new()
	shape.radius = agent_radius
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.collision_mask = obstacle_mask
	var space := get_viewport().world_2d.direct_space_state
	for i in _w * _h:
		query.transform = Transform2D(0.0, _cell_center(i))
		_blocked[i] = 1 if not space.intersect_shape(query, 1).is_empty() else 0


func _rebuild(start: int) -> void:
	_since_build = 0.0
	_used = false
	_target_cell = start
	_dist.fill(-1)
	_next.fill(-2)
	_dist[start] = 0
	var queue := PackedInt32Array([start])
	var head := 0
	while head < queue.size():
		var i := queue[head]
		head += 1
		var x := i % _w
		var y := i / _w
		var nd := _dist[i] + 1
		for k in 8:
			var nx := x + DX[k]
			var ny := y + DY[k]
			if nx < 0 or ny < 0 or nx >= _w or ny >= _h:
				continue
			var j := ny * _w + nx
			if _blocked[j] or _dist[j] != -1:
				continue
			if k >= 4 and (_blocked[y * _w + nx] or _blocked[ny * _w + x]):
				continue  # no cutting past blocked corners
			_dist[j] = nd
			queue.append(j)


## Closest-to-target neighbour (strictly closer for reachable cells; any reachable one for blocked
## cells); ties go to the one best aligned with the target. -1 = none or already at the target.
func _best_neighbour(i: int, target_pos: Vector2) -> int:
	if _dist[i] == 0:
		return -1
	var x := i % _w
	var y := i / _w
	var to_target := target_pos - _cell_center(i)
	var limit := _dist[i] - 1 if _dist[i] > 0 else 1 << 30
	var best := -1
	var best_dist := 1 << 30
	var best_align := -INF
	for k in 8:
		var nx := x + DX[k]
		var ny := y + DY[k]
		if nx < 0 or ny < 0 or nx >= _w or ny >= _h:
			continue
		var j := ny * _w + nx
		var d := _dist[j]
		if d < 0 or d > limit:
			continue
		if k >= 4 and (_blocked[y * _w + nx] or _blocked[ny * _w + x]):
			continue
		var align := Vector2(DX[k], DY[k]).normalized().dot(to_target)
		if d < best_dist or (d == best_dist and align > best_align):
			best = j
			best_dist = d
			best_align = align
	return best


func _cell_index(p: Vector2) -> int:
	var c := Vector2i(((p - bounds.position) / cell_size).floor())
	if c.x < 0 or c.y < 0 or c.x >= _w or c.y >= _h:
		return -1
	return c.y * _w + c.x


func _cell_center(i: int) -> Vector2:
	return bounds.position + (Vector2(i % _w, i / _w) + Vector2(0.5, 0.5)) * cell_size


## True if `p` lies on a walkable cell connected to the target's area.
func is_reachable(p: Vector2) -> bool:
	var i := _cell_index(p)
	return i >= 0 and _target_cell >= 0 and _dist[i] > 0
