extends Node2D
## Brief impact spark: an expanding ring and a bright core at `height` above the ground. Frees itself.

static var live := 0  ## Instances alive (performance overlay).

var color := Color(1.0, 0.84, 0.3)
var height := 30.0
var lifetime := 0.14
var size := 14.0

var _age := 0.0


func _ready() -> void:
	z_index = 30


func _process(delta: float) -> void:
	_age += delta
	if _age >= lifetime:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := _age / lifetime
	var top := Vector2(0, -height)
	draw_circle(top, size * 0.6 * (1.0 - t), Color(1, 1, 0.9, 1.0 - t))
	draw_arc(top, size * (0.4 + t), 0.0, TAU, 20, Color(color, 1.0 - t), 2.5)


func _enter_tree() -> void:
	live += 1


func _exit_tree() -> void:
	live -= 1
