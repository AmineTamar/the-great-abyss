@tool
extends Node2D
## Placeholder floor: a checkered platform in the 35° view with a cliff face on its south edge.
## Visual only; walkable bounds come from the level's collision.

@export var rect := Rect2(160, 220, 1680, 720):  ## Floor area in screen space.
	set(value):
		rect = value
		queue_redraw()
@export var tile := 80.0:  ## Tile width in world units (depth is foreshortened).
	set(value):
		tile = maxf(value, 8.0)
		queue_redraw()
@export var cliff_depth := 140.0  ## Visible drop below the south edge, in world units.
@export var color_a := Color(0.29, 0.31, 0.36)
@export var color_b := Color(0.33, 0.35, 0.41)
@export var cliff_color := Color(0.17, 0.18, 0.23)


func _draw() -> void:
	var th := tile * CameraTilt.GROUND
	var cols := ceili(rect.size.x / tile)
	var rows := ceili(rect.size.y / th)
	for r in rows:
		for c in cols:
			var cell := Rect2(rect.position + Vector2(c * tile, r * th), Vector2(tile, th)).intersection(rect)
			draw_rect(cell, color_a if (r + c) % 2 == 0 else color_b)
	var cliff := Rect2(rect.position.x, rect.end.y, rect.size.x, cliff_depth * CameraTilt.HEIGHT)
	draw_rect(cliff, cliff_color)
	draw_line(Vector2(rect.position.x, rect.end.y), rect.end, color_b.lightened(0.3), 2.0)
