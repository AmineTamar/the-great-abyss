extends Node2D
## Small health bar above a character, drawn over everything so the owner stays easy to find in crowds.
## Redraws only when health changes. Visual only.

@export var health: Health
@export var enabled := true:
	set(value):
		enabled = value
		visible = value
@export var offset_y := -132.0  ## Bar centre above the feet.
@export var size := Vector2(56, 8)
@export var fill_color := Color(0.3, 0.85, 0.45)
@export var low_color := Color(0.95, 0.3, 0.25)
@export_range(0.0, 1.0, 0.01) var low_ratio := 0.3
@export var back_color := Color(0.05, 0.06, 0.08, 0.8)
@export var border_color := Color(0.0, 0.0, 0.0, 0.9)


func _ready() -> void:
	z_index = 45
	if health:
		health.health_changed.connect(func(_c: float, _m: float) -> void: queue_redraw())


func _draw() -> void:
	if health == null or health.max_health <= 0.0:
		return
	var ratio := clampf(health.current / health.max_health, 0.0, 1.0)
	var rect := Rect2(Vector2(-size.x / 2.0, offset_y - size.y / 2.0), size)
	draw_rect(rect.grow(1.5), border_color)
	draw_rect(rect, back_color)
	draw_rect(Rect2(rect.position, Vector2(size.x * ratio, size.y)), low_color if ratio <= low_ratio else fill_color)
