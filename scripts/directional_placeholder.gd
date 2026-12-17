extends Node2D
## Placeholder character visual: shadow, capsule body, head with eyes, and a ground arrow
## (optional) showing the parent's `facing`. Damage flash, blink during hit grace, translucent while dashing,
## red damage numbers. Origin = feet. Visual only; Health and Dash siblings are optional.

const FloatingText := preload("res://scripts/visuals/floating_text.gd")

@export var height := 116.0  ## Total height in world px (≈12.4% of viewport at zoom 0.766).
@export var body_color := Color(0.25, 0.62, 0.95)
@export var arrow_color := Color(1.0, 0.8, 0.25)
@export var flash_color := Color(1.0, 0.35, 0.3)
@export var show_facing_arrow := false  ## Movement arrow; off by default (the aim indicator shows attack direction).
@export_range(0.0, 1.0, 0.01) var dash_alpha := 0.7

@export_group("Shadow")
@export var shadow_radius := 24.0
@export_range(0.0, 1.0, 0.01) var shadow_opacity := 0.5

var _facing := Vector2.DOWN
var _flash := 0.0
var _health: Health
var _dash: Dash


func _ready() -> void:
	_health = get_parent().get_node_or_null(^"Health") as Health
	_dash = get_parent().get_node_or_null(^"Dash") as Dash
	if _health:
		_health.damaged.connect(_on_damaged)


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


func _on_damaged(amount: float) -> void:
	_flash = 0.15
	queue_redraw()
	var label := FloatingText.new()
	label.add(amount)
	label.color = flash_color
	get_parent().get_parent().add_child(label)
	label.global_position = global_position + Vector2(0, -height - 10.0)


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
