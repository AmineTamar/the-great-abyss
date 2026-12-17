extends Node2D
## Area-effect flash on the ground: a flattened disc and ring that expand to `radius` and fade. Visual only;
## frees itself. `expand` = false shows the full radius at once (explosions), true grows it (novas).

var color := Color(1.0, 0.5, 0.15)
var radius := 80.0
var lifetime := 0.3
var expand := false

var _age := 0.0


func _ready() -> void:
	z_index = 2


func _process(delta: float) -> void:
	_age += delta
	if _age >= lifetime:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := _age / lifetime
	var r := radius * (0.35 + 0.65 * minf(t * 3.0, 1.0)) if not expand else radius * minf(t * 2.5, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, CameraTilt.GROUND))
	draw_circle(Vector2.ZERO, r, Color(color, 0.35 * (1.0 - t)))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, Color(color.lightened(0.4), 1.0 - t), 4.0)
	draw_set_transform(Vector2.ZERO)
