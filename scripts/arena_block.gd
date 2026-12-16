@tool
class_name ArenaBlock
extends StaticBody2D
## Placeholder obstacle: a box with a ground footprint and a height, drawn in the 35° view.
## Origin = centre of the front (south) edge, so Y-sorting matches the player's feet.

@export var size := Vector2(80, 80):  ## Footprint width and ground depth, in world units.
	set(value):
		size = value
		queue_redraw()
@export var height := 80.0:
	set(value):
		height = value
		queue_redraw()
@export var color := Color(0.36, 0.42, 0.55):
	set(value):
		color = value
		queue_redraw()


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	var shape := RectangleShape2D.new()
	shape.size = Vector2(size.x, size.y * CameraTilt.GROUND)
	var col := CollisionShape2D.new()
	col.shape = shape
	col.position.y = -shape.size.y / 2.0
	add_child(col)


func _draw() -> void:
	var w := size.x
	var d := size.y * CameraTilt.GROUND
	var h := height * CameraTilt.HEIGHT
	var front := Rect2(-w / 2.0, -h, w, h)
	var top := Rect2(-w / 2.0, -h - d, w, d)
	draw_rect(front, color.darkened(0.35))
	draw_rect(top, color.lightened(0.15))
	draw_rect(Rect2(-w / 2.0, -h - d, w, h + d), color.darkened(0.6), false, 2.0)
	draw_line(Vector2(-w / 2.0, -h), Vector2(w / 2.0, -h), color.darkened(0.6), 2.0)
