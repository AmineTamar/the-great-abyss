extends CharacterBody2D
## Lightkeeper: screen-relative movement (InputMap actions, keyboard or left stick), directional dash
## (invulnerable while active), camera zoom, and aiming fully independent of movement:
## AUTO (default) lets the weapon track enemies; MANUAL (toggle with C / right-stick click) aims at the
## mouse cursor without holding a button. The right stick aims manually whenever it is deflected.
## Abilities: Q Lantern Detonation, E Burning Memory, R Dawn Ascension (child nodes). Home resets the zoom.
## Visuals live in child nodes.

signal aim_mode_changed(mode: AimMode)

enum AimMode { AUTO, MANUAL }

@export var speed := 350.0  ## World pixels per second (base; run upgrades scale it via speed_scale).
@export_range(0.0, 0.9, 0.01) var stick_dead_zone := 0.22  ## Radial dead zone for analog movement.
@export_range(0.0, 0.9, 0.01) var aim_dead_zone := 0.3  ## Radial dead zone for right-stick aiming.
@export var aim_mode := AimMode.AUTO
@export var default_zoom := 0.766  ## Zoom on start and on Home.
@export var max_zoom := 3.0
@export var zoom_step := 1.1  ## Factor per mouse-wheel notch.

var facing := Vector2.DOWN  ## Last movement (or dash) direction, screen space, normalised.
var move_input := Vector2.ZERO  ## Current movement input, length 0..1.
var _dash_requested := false
var _manual_dir := Vector2.DOWN  ## Last manual aim direction (persists when the stick is released).
var _aim_with_mouse := true  ## Last manual aim device: mouse motion sets it, stick input clears it.
var speed_scale := 1.0  ## Run modifier (Fleetfoot).

@onready var dash: Dash = $Dash
@onready var health: Health = $Health
@onready var weapon: ProjectileWeapon = $MagicBolt
@onready var camera: Camera2D = $Camera2D
@onready var detonation: LanternDetonation = $LanternDetonation
@onready var memory: BurningMemory = $BurningMemory
@onready var ultimate: DawnAscension = $DawnAscension


func _ready() -> void:
	_set_zoom(default_zoom)
	get_viewport().size_changed.connect(func() -> void: _set_zoom(camera.zoom.x))
	dash.started.connect(func(_dir: Vector2) -> void: health.immune = true)
	dash.ended.connect(func(_blocked: bool) -> void: health.immune = false)


func _physics_process(delta: float) -> void:
	if health.is_dead():
		velocity = Vector2.ZERO
		return
	move_input = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down", stick_dead_zone)
	weapon.manual_direction = _read_aim()
	if _dash_requested:
		_dash_requested = false  # never buffered past this tick
		dash.try_start(move_input if move_input != Vector2.ZERO else facing)
	if dash.is_active():
		facing = dash.direction
		dash.physics_update(self, delta)
		return
	dash.physics_update(self, delta)  # cooldown only
	velocity = move_input * speed * speed_scale  # instant start, stop and reversal
	move_and_slide()
	if move_input != Vector2.ZERO:
		facing = move_input.normalized()


func _process(_delta: float) -> void:
	if not health.is_dead():
		weapon.manual_direction = _read_aim()  # per frame too, so the aim indicator follows without lag


## Asks for a dash on the next physics tick. Ignored if the dash is active or cooling down.
func request_dash() -> void:
	_dash_requested = true


func toggle_aim_mode() -> void:
	aim_mode = AimMode.MANUAL if aim_mode == AimMode.AUTO else AimMode.AUTO
	aim_mode_changed.emit(aim_mode)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"dash"):  # echoes excluded, so holding never repeats
		request_dash()
	elif event.is_action_pressed(&"aim_toggle"):
		toggle_aim_mode()
	elif event.is_action_pressed(&"ability_q"):
		if not health.is_dead():
			detonation.try_cast()
	elif event.is_action_pressed(&"ability_e"):
		if not health.is_dead():
			memory.try_cast()
	elif event.is_action_pressed(&"ultimate"):
		if not health.is_dead():
			ultimate.try_cast()
	elif event is InputEventMouseMotion:
		_aim_with_mouse = true
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_set_zoom(camera.zoom.x * zoom_step)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_set_zoom(camera.zoom.x / zoom_step)
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_HOME:
		_set_zoom(default_zoom)


## Never zoom out past the point where the view would extend beyond the camera limits.
func _set_zoom(z: float) -> void:
	var view := get_viewport_rect().size
	var min_zoom := maxf(view.x / (camera.limit_right - camera.limit_left), view.y / (camera.limit_bottom - camera.limit_top))
	z = clampf(z, min_zoom, maxf(max_zoom, min_zoom))
	camera.zoom = Vector2(z, z)


## Manual aim direction for the weapon, or ZERO to let it target automatically.
## The mouse points at bolt height, so the aim line runs from the feet to the point below the cursor.
func _read_aim() -> Vector2:
	var stick := Input.get_vector(&"aim_left", &"aim_right", &"aim_up", &"aim_down", aim_dead_zone)
	if stick != Vector2.ZERO:
		_aim_with_mouse = false
		_manual_dir = stick.normalized()
		return _manual_dir
	if aim_mode == AimMode.AUTO:
		return Vector2.ZERO
	if _aim_with_mouse:
		var to_cursor := get_global_mouse_position() + Vector2(0, weapon.projectile_height) - global_position
		if to_cursor.length() > 1.0:
			_manual_dir = to_cursor.normalized()
	return _manual_dir
