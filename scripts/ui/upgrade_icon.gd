class_name UpgradeIcon
extends Control
## Procedural placeholder icon for an upgrade, weapon or ability, drawn with simple geometry (no artwork).
## Use as a Control (set `id`) or call the static `paint()` from any CanvasItem's _draw.

var id: StringName:
	set(value):
		id = value
		queue_redraw()


func _draw() -> void:
	paint(self, id, Rect2(Vector2.ZERO, size), Upgrades.color(id) if id != &"" else Color.WHITE)


## Draws the icon for `icon_id` into `rect`. Ability keys: &"dash", &"q", &"e", &"r".
static func paint(ci: CanvasItem, icon_id: StringName, rect: Rect2, color: Color) -> void:
	var c := rect.get_center()
	var r := minf(rect.size.x, rect.size.y) * 0.4
	var w := maxf(r * 0.12, 2.0)
	match icon_id:
		&"magic_bolt":  # comet
			for i in 4:
				var p := c + Vector2(-1, 1).normalized() * r * (0.35 + 0.22 * i)
				ci.draw_circle(p, r * (0.22 - 0.045 * i), Color(color, 0.8 - 0.18 * i))
			ci.draw_circle(c + Vector2(r * 0.25, -r * 0.25), r * 0.38, color)
			ci.draw_circle(c + Vector2(r * 0.25, -r * 0.25), r * 0.18, Color.WHITE)
		&"orbiting_shards":
			ci.draw_arc(c, r * 0.75, 0.0, TAU, 32, Color(color, 0.4), w * 0.6)
			ci.draw_circle(c, r * 0.18, Color(color, 0.7))
			for i in 3:
				_diamond(ci, c + Vector2.RIGHT.rotated(TAU * i / 3.0 - 0.4) * r * 0.75, r * 0.25, color)
		&"chain_lightning":
			var pts := PackedVector2Array([c + Vector2(-r * 0.2, -r), c + Vector2(r * 0.35, -r * 0.2),
				c + Vector2(-r * 0.25, r * 0.05), c + Vector2(r * 0.25, r), ])
			ci.draw_polyline(pts, Color(color, 0.4), w * 3.0)
			ci.draw_polyline(pts, Color.WHITE, w)
			ci.draw_line(pts[1], pts[1] + Vector2(r * 0.55, r * 0.1), color, w * 0.7)
		&"ember_burst", &"e_flames":
			_flame(ci, c + Vector2(0, r * 0.35), r, color)
			if icon_id == &"e_flames":
				_flame(ci, c + Vector2(-r * 0.6, r * 0.6), r * 0.5, color.lightened(0.2))
		&"frost_nova":
			for i in 6:
				var d := Vector2.RIGHT.rotated(TAU * i / 6.0)
				ci.draw_line(c, c + d * r, color, w)
				ci.draw_line(c + d * r * 0.6, c + d * r * 0.6 + d.rotated(0.8) * r * 0.25, color, w * 0.7)
				ci.draw_line(c + d * r * 0.6, c + d * r * 0.6 + d.rotated(-0.8) * r * 0.25, color, w * 0.7)
		&"spirit_blades":
			ci.draw_arc(c, r * 0.8, -2.2, 0.6, 20, color, w * 2.2)
			ci.draw_arc(c + Vector2(-r * 0.2, r * 0.2), r * 0.55, -2.2, 0.6, 16, Color(color, 0.5), w * 1.4)
		&"power":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.7, -r * 0.1),
				c + Vector2(r * 0.25, -r * 0.1), c + Vector2(r * 0.25, r), c + Vector2(-r * 0.25, r),
				c + Vector2(-r * 0.25, -r * 0.1), c + Vector2(-r * 0.7, -r * 0.1)]), color)
		&"rapid_fire", &"fleetfoot", &"quickstep", &"twin_step", &"dash":
			var n := 2 if icon_id != &"twin_step" else 3
			for i in n:
				var x := -r * 0.6 + i * r * 0.55
				ci.draw_polyline(PackedVector2Array([c + Vector2(x, -r * 0.6), c + Vector2(x + r * 0.45, 0),
					c + Vector2(x, r * 0.6)]), color, w * 1.6)
		&"multishot":
			for a: float in [-0.45, 0.0, 0.45]:
				var d := Vector2.UP.rotated(a)
				ci.draw_line(c + d * r * 0.1 + Vector2(0, r * 0.6), c + d * r * 0.9, color, w)
				ci.draw_circle(c + d * r * 0.9, r * 0.14, color)
		&"piercing":
			ci.draw_line(c + Vector2(0, -r), c + Vector2(0, r), Color(color, 0.4), w * 2.0)
			ci.draw_line(c + Vector2(-r, 0), c + Vector2(r * 0.7, 0), color, w)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(r, 0), c + Vector2(r * 0.6, -r * 0.25),
				c + Vector2(r * 0.6, r * 0.25)]), color)
		&"vitality", &"vigor":
			ci.draw_circle(c + Vector2(-r * 0.35, -r * 0.2), r * 0.42, color)
			ci.draw_circle(c + Vector2(r * 0.35, -r * 0.2), r * 0.42, color)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.76, -r * 0.05), c + Vector2(r * 0.76, -r * 0.05),
				c + Vector2(0, r * 0.85)]), color)
		&"regeneration", &"mend":
			ci.draw_rect(Rect2(c - Vector2(r * 0.2, r * 0.75), Vector2(r * 0.4, r * 1.5)), color)
			ci.draw_rect(Rect2(c - Vector2(r * 0.75, r * 0.2), Vector2(r * 1.5, r * 0.4)), color)
		&"magnetism":
			ci.draw_arc(c + Vector2(0, -r * 0.1), r * 0.6, 0.0, PI, 20, color, w * 2.2)
			ci.draw_line(c + Vector2(-r * 0.6, -r * 0.1), c + Vector2(-r * 0.6, -r * 0.7), color, w * 2.2)
			ci.draw_line(c + Vector2(r * 0.6, -r * 0.1), c + Vector2(r * 0.6, -r * 0.7), color, w * 2.2)
		&"expansion", &"q_echo":
			for i in 3:
				ci.draw_arc(c, r * (0.3 + 0.33 * i), 0.0, TAU, 28, Color(color, 1.0 - 0.25 * i), w)
		&"critical":
			ci.draw_arc(c, r * 0.65, 0.0, TAU, 28, color, w)
			for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				ci.draw_line(c + d * r * 0.35, c + d * r, color, w)
			ci.draw_circle(c, r * 0.12, color)
		&"wisdom":
			ci.draw_arc(c + Vector2(0, r * 0.5), r * 0.9, -2.4, -0.74, 16, color, w)
			ci.draw_arc(c + Vector2(0, -r * 0.5), r * 0.9, 0.74, 2.4, 16, color, w)
			ci.draw_circle(c, r * 0.28, color)
		&"q_mastery", &"q":
			ci.draw_circle(c, r * 0.3, color)
			ci.draw_arc(c, r * 0.62, 0.0, TAU, 28, color, w * 1.3)
			for i in 8:
				var d := Vector2.RIGHT.rotated(TAU * i / 8.0)
				ci.draw_line(c + d * r * 0.78, c + d * r, color, w)
		&"solar_flare":
			_diamond(ci, c, r * 0.5, Color(1.0, 0.45, 0.9))
			for i in 4:
				_diamond(ci, c + Vector2.RIGHT.rotated(TAU * i / 4.0 + PI / 4.0) * r * 0.75, r * 0.18, color)
		&"kindled_soul", &"r":
			ci.draw_circle(c, r * 0.45, color)
			ci.draw_circle(c, r * 0.25, Color.WHITE)
			for i in 12:
				var d := Vector2.RIGHT.rotated(TAU * i / 12.0)
				ci.draw_line(c + d * r * 0.6, c + d * r * (0.85 if i % 2 == 0 else 0.75), color, w)
		&"e":
			ci.draw_polyline(PackedVector2Array([c + Vector2(-r, r * 0.6), c + Vector2(-r * 0.3, r * 0.1),
				c + Vector2(r * 0.2, r * 0.5), c + Vector2(r * 0.8, -r * 0.2)]), Color(color, 0.6), w * 1.6)
			_flame(ci, c + Vector2(r * 0.2, r * 0.1), r * 0.7, color)
		&"fortune":
			ci.draw_circle(c, r * 0.7, color)
			ci.draw_arc(c, r * 0.5, 0.0, TAU, 24, color.darkened(0.4), w)
		_:
			ci.draw_arc(c, r * 0.8, 0.0, TAU, 6, color, w)


static func _diamond(ci: CanvasItem, at: Vector2, s: float, color: Color) -> void:
	ci.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -s), at + Vector2(s * 0.7, 0), at + Vector2(0, s),
		at + Vector2(-s * 0.7, 0)]), color)


static func _flame(ci: CanvasItem, base: Vector2, r: float, color: Color) -> void:
	ci.draw_colored_polygon(PackedVector2Array([base + Vector2(0, -r * 1.25), base + Vector2(r * 0.5, -r * 0.3),
		base + Vector2(r * 0.4, r * 0.2), base + Vector2(0, r * 0.4), base + Vector2(-r * 0.4, r * 0.2),
		base + Vector2(-r * 0.5, -r * 0.3)]), color)
	ci.draw_colored_polygon(PackedVector2Array([base + Vector2(0, -r * 0.55), base + Vector2(r * 0.22, 0),
		base + Vector2(0, r * 0.25), base + Vector2(-r * 0.22, 0)]), Color(1, 1, 0.8))
