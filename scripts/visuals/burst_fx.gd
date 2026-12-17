class_name BurstFx
extends Node2D
## Generic one-shot area effect on the ground: flash disc, expanding rings, radiating sparks, outward ice
## spikes and rising embers, all flattened to the floor where appropriate. Configure, add to the world and
## position; it frees itself. Particle counts scale with Feedback.intensity. Visual only.

static var live := 0

var color := Color(1.0, 0.8, 0.3)
var core_color := Color(1.0, 0.97, 0.85)
var radius := 100.0
var lifetime := 0.45
var rings := 1
var fill := 0.35  ## Flash disc opacity.
var sparks := 10
var spikes := 0
var embers := 0
var height := 20.0
var grow := true  ## Rings expand from the centre (false: appear at full size).

var _age := 0.0
var _angles := PackedFloat32Array()
var _speeds := PackedFloat32Array()


static func spawn(parent: Node, at: Vector2, settings: Dictionary) -> BurstFx:
	if parent == null:
		return null
	var fx := BurstFx.new()
	for key: String in settings:
		fx.set(key, settings[key])
	parent.add_child(fx)
	fx.global_position = at
	return fx


func _ready() -> void:
	z_index = 3
	var count := int((sparks + embers) * Feedback.intensity)
	for i in count:
		_angles.append(randf() * TAU)
		_speeds.append(randf_range(0.55, 1.0))


func _process(delta: float) -> void:
	_age += delta
	if _age >= lifetime:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := _age / lifetime
	var fade := 1.0 - t
	var g := CameraTilt.GROUND
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, g))
	var r := radius * (minf(t * 2.6, 1.0) if grow else 1.0)
	if fill > 0.0:
		draw_circle(Vector2.ZERO, r, Color(color, fill * fade))
		draw_circle(Vector2.ZERO, r * 0.45 * fade, Color(core_color, 0.6 * fade))
	for k in rings:
		var rk := r * (1.0 - 0.18 * k)
		if rk > 1.0:
			draw_arc(Vector2.ZERO, rk, 0.0, TAU, 48, Color(core_color if k == 0 else color, fade), 5.0 - k)
	for i in spikes:
		var a := TAU * i / spikes
		var d := Vector2.RIGHT.rotated(a)
		var base := d * r * 0.8
		var tip := d * r * (1.05 + 0.15 * sin(i * 7.0))
		var side := d.orthogonal() * radius * 0.05
		draw_colored_polygon(PackedVector2Array([base + side, tip, base - side]), Color(core_color, 0.9 * fade))
	draw_set_transform(Vector2.ZERO)
	var spark_count := mini(int(sparks * Feedback.intensity), _angles.size())
	for i in spark_count:
		var d := Vector2.RIGHT.rotated(_angles[i])
		d.y *= g
		var p0 := d * radius * (0.2 + 0.9 * t) * _speeds[i] + Vector2(0, -height)
		var p1 := p0 - d * 22.0 * fade
		draw_line(p0, p1, Color(core_color, fade), 3.0)
	for i in range(spark_count, _angles.size()):
		var d := Vector2.RIGHT.rotated(_angles[i]) * radius * 0.6 * _speeds[i]
		d.y *= g
		var p := d * t + Vector2(0, -height - 60.0 * t * _speeds[i])
		draw_circle(p, 3.0 * fade + 1.0, Color(color.lightened(0.3), fade))


func _enter_tree() -> void:
	live += 1


func _exit_tree() -> void:
	live -= 1
