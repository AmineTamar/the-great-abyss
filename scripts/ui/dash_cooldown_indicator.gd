extends Control
## Temporary debug readout for a Dash: full bright bar + "READY", or a refilling bar + seconds left.
## Lives on a CanvasLayer so it ignores camera zoom. Untick `visible` to disable it.

@export var dash: Dash
@export var ready_color := Color(0.35, 0.9, 1.0)
@export var cooling_color := Color(0.45, 0.5, 0.6)

var _shown := -1.0  # last drawn cooldown, to redraw only on change


func _process(_delta: float) -> void:
	var left := dash.cooldown_left() if dash else 0.0
	if not is_equal_approx(left, _shown):
		_shown = left
		queue_redraw()


func _draw() -> void:
	if not dash:
		return
	var font := ThemeDB.fallback_font
	var left := dash.cooldown_left()
	var is_ready := left <= 0.0
	var fill := 1.0 if is_ready or dash.effective_cooldown() <= 0.0 else 1.0 - left / dash.effective_cooldown()
	var bar := Rect2(Vector2(0, 18), Vector2(size.x, size.y - 18))
	draw_string(font, Vector2(0, 14), "DASH  [Space / A]", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
	draw_rect(bar, Color(0, 0, 0, 0.55))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * fill, bar.size.y)), ready_color if is_ready else cooling_color)
	draw_rect(bar, Color(1, 1, 1, 0.8), false, 1.0)
	var label := "READY" if is_ready else "%.1fs" % left
	draw_string(font, bar.position + Vector2(0, bar.size.y - 5), label, HORIZONTAL_ALIGNMENT_CENTER, bar.size.x, 13,
		Color(0.05, 0.08, 0.1) if is_ready else Color.WHITE)
