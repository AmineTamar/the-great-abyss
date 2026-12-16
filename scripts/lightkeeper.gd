extends CharacterBody2D
## Lightkeeper: screen-relative WASD movement and camera zoom. Visuals live in child nodes.

@export var speed := 160.0  ## World pixels per second.
@export var default_zoom := 0.766  ## Zoom on start and on R.
@export var max_zoom := 3.0
@export var zoom_step := 1.1  ## Factor per mouse-wheel notch.

var facing := Vector2.DOWN  ## Last movement direction (screen space, normalised).

@onready var camera: Camera2D = $Camera2D


func _ready() -> void:
	_set_zoom(default_zoom)
	get_viewport().size_changed.connect(func() -> void: _set_zoom(camera.zoom.x))


func _physics_process(_delta: float) -> void:
	var dir := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))).normalized()
	velocity = dir * speed  # instant start, stop and reversal
	move_and_slide()
	if dir != Vector2.ZERO:
		facing = dir


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_set_zoom(camera.zoom.x * zoom_step)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_set_zoom(camera.zoom.x / zoom_step)
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		_set_zoom(default_zoom)


## Never zoom out past the point where the view would extend beyond the camera limits.
func _set_zoom(z: float) -> void:
	var view := get_viewport_rect().size
	var min_zoom := maxf(view.x / (camera.limit_right - camera.limit_left), view.y / (camera.limit_bottom - camera.limit_top))
	z = clampf(z, min_zoom, maxf(max_zoom, min_zoom))
	camera.zoom = Vector2(z, z)
