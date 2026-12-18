extends Node2D
## Feet-anchored Lightkeeper visual with an optional animated sprite. Both appearances share
## the ground shadow, movement arrow, damage flash, hit-grace blink and dash translucency.

const FloatingText := preload("res://scripts/visuals/floating_text.gd")
const DIRECTIONS := ["e", "se", "s", "sw", "w", "nw", "n", "ne"]
const SPRITE_HEIGHTS := [48, 64, 80, 96]
const SOURCE_PIVOT := Vector2(128.0, 204.0)  ## Fixed pivot from animation_metadata.json.
const SOURCE_HEIGHT := 199.0  ## Reference silhouette height used by the supplied preview.

@export var height := 116.0  ## Total height in world px (≈12.4% of viewport at zoom 0.766).
@export var body_color := Color(0.25, 0.62, 0.95)
@export var arrow_color := Color(1.0, 0.8, 0.25)
@export var flash_color := Color(1.0, 0.35, 0.3)
@export var show_facing_arrow := false  ## Movement arrow; off by default (the aim indicator shows attack direction).
@export_range(0.0, 1.0, 0.01) var dash_alpha := 0.7
@export var pilot_frames: SpriteFrames  ## Assigned only in the survival arena.

@export_group("Shadow")
@export var shadow_radius := 24.0
@export_range(0.0, 1.0, 0.01) var shadow_opacity := 0.5

var _facing := Vector2.DOWN
var _flash := 0.0
var _health: Health
var _dash: Dash
var _sprite: AnimatedSprite2D
var _debug_label: Label
var _size_index := 1
var _run_speed := 1.0


func _ready() -> void:
	_health = get_parent().get_node_or_null(^"Health") as Health
	_dash = get_parent().get_node_or_null(^"Dash") as Dash
	if _health:
		_health.damaged.connect(_on_damaged)
	if pilot_frames:
		_setup_pilot()


func _setup_pilot() -> void:
	_sprite = AnimatedSprite2D.new()
	_sprite.name = "AnimatedCharacter"
	_sprite.sprite_frames = pilot_frames
	_sprite.centered = false
	_sprite.offset = -SOURCE_PIVOT
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_sprite)

	var layer := CanvasLayer.new()
	add_child(layer)
	_debug_label = Label.new()
	_debug_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_debug_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_debug_label.add_theme_font_size_override(&"font_size", 13)
	_debug_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_debug_label.add_theme_constant_override(&"outline_size", 4)
	layer.add_child(_debug_label)
	_debug_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_debug_label.offset_left = -360.0
	_debug_label.offset_right = -20.0
	_debug_label.offset_top = -44.0
	_debug_label.offset_bottom = -24.0
	_apply_display_size()
	_update_animation()


func _process(delta: float) -> void:
	var f: Vector2 = get_parent().get("facing")
	var flashing := _flash > 0.0
	_flash = maxf(_flash - delta, 0.0)
	if f != _facing or flashing:  # one extra redraw clears the flash colour
		_facing = f
		queue_redraw()
	var alpha := 1.0
	if _dash and _dash.is_active():
		alpha = dash_alpha
	elif _health and _health.is_invulnerable():
		alpha = 0.45 if fmod(Time.get_ticks_msec() / 70.0, 2.0) < 1.0 else 1.0
	modulate.a = alpha
	if _sprite:
		_sprite.self_modulate = Color.WHITE.lerp(flash_color, 0.85) if _flash > 0.0 else Color.WHITE
		_update_animation()


func _update_animation() -> void:
	var move_input: Vector2 = get_parent().get("move_input")
	var running := (move_input != Vector2.ZERO or (_dash and _dash.is_active())) and not (_health and _health.is_dead())
	var direction := posmod(roundi(_facing.angle() / (TAU / DIRECTIONS.size())), DIRECTIONS.size())
	var clip := StringName(("run_" if running else "idle_") + DIRECTIONS[direction])
	if _sprite.animation == clip:
		return

	var preserve_phase := running and String(_sprite.animation).begins_with("run_")
	var frame := _sprite.frame
	var progress := _sprite.frame_progress
	_sprite.speed_scale = _run_speed if running else 1.0
	_sprite.play(clip)
	if preserve_phase:
		# The eight Run clips share a frame count, timing and stride cycle.
		_sprite.set_frame_and_progress(frame, progress)
	_refresh_debug_label()


func _unhandled_input(event: InputEvent) -> void:
	if not _sprite:
		return
	if event.is_action_pressed(&"pilot_toggle"):
		_sprite.visible = not _sprite.visible
		_apply_display_size()
	elif event.is_action_pressed(&"pilot_size"):
		_size_index = (_size_index + 1) % SPRITE_HEIGHTS.size()
		_apply_display_size()
	elif event.is_action_pressed(&"pilot_slower"):
		_run_speed = maxf(0.25, _run_speed - 0.25)
	elif event.is_action_pressed(&"pilot_faster"):
		_run_speed = minf(2.0, _run_speed + 0.25)
	else:
		return
	if String(_sprite.animation).begins_with("run_"):
		_sprite.speed_scale = _run_speed
	_refresh_debug_label()
	get_viewport().set_input_as_handled()


func _apply_display_size() -> void:
	_sprite.scale = Vector2.ONE * (SPRITE_HEIGHTS[_size_index] / SOURCE_HEIGHT)
	var health_bar := get_parent().get_node_or_null(^"HealthBar") as Node2D
	if health_bar:
		health_bar.set(&"offset_y", -_display_height() - 16.0)
		health_bar.queue_redraw()
	queue_redraw()


func _display_height() -> float:
	return float(SPRITE_HEIGHTS[_size_index]) if _sprite and _sprite.visible else height


func _refresh_debug_label() -> void:
	var clip := String(_sprite.animation)
	var direction := clip.get_slice("_", 1).to_upper()
	var fps := pilot_frames.get_animation_speed(_sprite.animation) * _sprite.speed_scale
	var appearance := "%s %s  ·  %.0f FPS" % [clip.get_slice("_", 0).capitalize(), direction, fps]
	if not _sprite.visible:
		appearance = "Placeholder %s" % direction
	_debug_label.text = "%s  ·  %d px  ·  Run %.2fx" % [appearance, _display_height(), _run_speed]


func _on_damaged(amount: float) -> void:
	_flash = 0.15
	queue_redraw()
	var label := FloatingText.new()
	label.add(amount)
	label.color = flash_color
	get_parent().get_parent().add_child(label)
	label.global_position = global_position + Vector2(0, -_display_height() - 10.0)


func _draw() -> void:
	var g := CameraTilt.GROUND
	var color := body_color.lerp(flash_color, 0.85) if _flash > 0.0 else body_color
	var outline := body_color.darkened(0.6)
	# Ground shadow and facing arrow, flattened onto the floor.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, g))
	draw_circle(Vector2.ZERO, shadow_radius * 1.25, Color(0, 0, 0, shadow_opacity * 0.4))  # soft edge
	draw_circle(Vector2.ZERO, shadow_radius, Color(0, 0, 0, shadow_opacity))
	var dir := Vector2(_facing.x, _facing.y / g).normalized()  # screen direction -> ground plane
	var side := dir.orthogonal()
	if show_facing_arrow:
		draw_colored_polygon(PackedVector2Array([dir * 46.0, dir * 26.0 + side * 12.0, dir * 26.0 - side * 12.0]), arrow_color)
	draw_set_transform(Vector2.ZERO)
	if _sprite and _sprite.visible:
		return
	# Body (capsule) and head.
	var r := height * 0.16
	var head_r := height * 0.15
	var head := Vector2(0, -height + head_r)
	var top := head.y + head_r * 0.6 + r  # upper capsule centre, tucked under the head
	draw_circle(Vector2(0, -r), r, color)
	draw_circle(Vector2(0, top), r, color)
	draw_rect(Rect2(-r, top, r * 2.0, -r - top), color)
	draw_circle(head, head_r, color.lightened(0.25))
	draw_circle(head, head_r, outline, false, 2.0)
	# Eyes slide toward the facing side; hidden when facing away.
	if _facing.y > -0.7:
		var eye_c := head + Vector2(_facing.x * head_r * 0.45, 2.0)
		var spread := head_r * (0.4 - absf(_facing.x) * 0.15)
		for s in [-1.0, 1.0]:
			if absf(_facing.x) < 0.7 or signf(_facing.x) == s:
				draw_circle(eye_c + Vector2(s * spread, 0), 3.0, outline)
