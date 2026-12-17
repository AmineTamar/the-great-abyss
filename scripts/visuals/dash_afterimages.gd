extends Node2D
## Fading silhouettes left along a dash path. Reads a Dash sibling; drawn in world space. Visual only.

@export var dash: Dash
@export var color := Color(0.45, 0.8, 1.0, 0.5)
@export_range(0.005, 0.2, 0.005, "suffix:s") var spawn_interval := 0.03
@export_range(0.05, 1.0, 0.01, "suffix:s") var lifetime := 0.25
@export var height := 116.0  ## Match the character placeholder.
@export var width := 37.0

var _ghosts: Array[Vector3] = []  # x, y = global feet position, z = age
var _since_spawn := 0.0


func _ready() -> void:
	top_level = true
	global_position = Vector2.ZERO


func _process(delta: float) -> void:
	for i in range(_ghosts.size() - 1, -1, -1):
		_ghosts[i].z += delta
		if _ghosts[i].z >= lifetime:
			_ghosts.remove_at(i)
	if dash and dash.is_active():
		_since_spawn += delta
		if _since_spawn >= spawn_interval or _ghosts.is_empty():
			_since_spawn = 0.0
			var p := (get_parent() as Node2D).global_position
			_ghosts.append(Vector3(p.x, p.y, 0.0))
	if not _ghosts.is_empty() or dash and dash.is_active():
		queue_redraw()


func _draw() -> void:
	var r := width / 2.0
	var capsule := PackedVector2Array()  # single polygon, so translucent ghosts have no overlap seams
	for i in 13:
		capsule.append(Vector2(0, -height + r) + Vector2.LEFT.rotated(PI * i / 12.0) * r)
	for i in 13:
		capsule.append(Vector2(0, -r) + Vector2.RIGHT.rotated(PI * i / 12.0) * r)
	for gh in _ghosts:
		var c := Color(color, color.a * (1.0 - gh.z / lifetime))
		draw_set_transform(Vector2(gh.x, gh.y))
		draw_colored_polygon(capsule, c)
	draw_set_transform(Vector2.ZERO)
