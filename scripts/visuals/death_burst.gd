extends Node2D
## Death effect: bright flash, expanding ground ring, fading splat and flying shards. Frees itself.

static var live := 0  ## Instances alive (performance overlay).

var color := Color(0.85, 0.18, 0.2)
var lifetime := 0.45
var height := 22.0  ## Shards start from this height above the ground.
var shards := 10
var spread := 46.0

var _age := 0.0
var _angles: PackedFloat32Array = []


func _ready() -> void:
	for i in shards:
		_angles.append(TAU * i / shards + randf_range(-0.25, 0.25))


func _process(delta: float) -> void:
	_age += delta
	if _age >= lifetime:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := _age / lifetime
	var g := CameraTilt.GROUND
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, g))
	draw_circle(Vector2.ZERO, 22.0, Color(color.darkened(0.5), 0.45 * (1.0 - t)))
	draw_arc(Vector2.ZERO, 10.0 + 40.0 * t, 0.0, TAU, 32, Color(color.lightened(0.3), 1.0 - t), 3.0)
	draw_set_transform(Vector2.ZERO)
	if t < 0.3:
		draw_circle(Vector2(0, -height), 26.0 * (1.0 - t / 0.3), Color(1, 0.95, 0.85, 0.9))
		draw_arc(Vector2(0, -height), 14.0 + 50.0 * t, 0.0, TAU, 24, Color(1, 1, 1, 0.8 * (1.0 - t / 0.3)), 2.0)
	for a in _angles:
		var dir := Vector2.RIGHT.rotated(a)
		var p := Vector2(0, -height) + dir * spread * t + Vector2(0, 50.0 * t * t)
		var s := 6.0 * (1.0 - t * 0.6)
		draw_rect(Rect2(p - Vector2(s, s) / 2.0, Vector2(s, s)), Color(color.lightened(0.15), 1.0 - t))


func _enter_tree() -> void:
	live += 1


func _exit_tree() -> void:
	live -= 1
