extends Node2D
## Placeholder character visual: shadow, capsule body, head with eyes, and a ground arrow
## showing the parent's `facing`. Origin = feet. Visual only.

@export var height := 116.0  ## Total height in world px (≈12.4% of viewport at zoom 0.766).
@export var body_color := Color(0.25, 0.62, 0.95)
@export var arrow_color := Color(1.0, 0.8, 0.25)

var _facing := Vector2.DOWN


func _process(_delta: float) -> void:
	var f: Vector2 = get_parent().get("facing")
	if f != _facing:
		_facing = f
		queue_redraw()


func _draw() -> void:
	var g := CameraTilt.GROUND
	var outline := body_color.darkened(0.6)
	# Ground shadow and facing arrow, flattened onto the floor.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, g))
	draw_circle(Vector2.ZERO, 22.0, Color(0, 0, 0, 0.35))
	var dir := Vector2(_facing.x, _facing.y / g).normalized()  # screen direction -> ground plane
	var side := dir.orthogonal()
	draw_colored_polygon(PackedVector2Array([dir * 46.0, dir * 26.0 + side * 12.0, dir * 26.0 - side * 12.0]), arrow_color)
	draw_set_transform(Vector2.ZERO)
	# Body (capsule) and head.
	var r := height * 0.16
	var head_r := height * 0.15
	var head := Vector2(0, -height + head_r)
	var top := head.y + head_r * 0.6 + r  # upper capsule centre, tucked under the head
	draw_circle(Vector2(0, -r), r, body_color)
	draw_circle(Vector2(0, top), r, body_color)
	draw_rect(Rect2(-r, top, r * 2.0, -r - top), body_color)
	draw_circle(head, head_r, body_color.lightened(0.25))
	draw_circle(head, head_r, outline, false, 2.0)
	# Eyes slide toward the facing side; hidden when facing away.
	if _facing.y > -0.7:
		var eye_c := head + Vector2(_facing.x * head_r * 0.45, 2.0)
		var spread := head_r * (0.4 - absf(_facing.x) * 0.15)
		for s in [-1.0, 1.0]:
			if absf(_facing.x) < 0.7 or signf(_facing.x) == s:
				draw_circle(eye_c + Vector2(s * spread, 0), 3.0, outline)
