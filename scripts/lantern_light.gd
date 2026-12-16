extends Sprite2D
## Lantern glow (this sprite) and its warm ground light. Visual only; place it as a child of the
## character sprite at the lantern so it mirrors and animates with the art.

@export var light_color := Color(1.0, 0.68, 0.32)
@export_range(0.0, 2.0) var intensity := 0.45
@export var radius := 16.0  ## Glow radius in world pixels.
@export var ground_light: Sprite2D
@export_range(0.0, 2.0) var ground_intensity := 0.3
@export var ground_radius := 22.0  ## Ground light half-width in world pixels.
@export_range(0.0, 1.0) var ground_squash := 0.4  ## Ellipse height / width.
@export_range(0.0, 0.5) var flicker_amount := 0.12
@export var flicker_speed := 1.0

var _t := randf() * 100.0


func _process(delta: float) -> void:
	_t += delta * flicker_speed
	var f := 1.0 + flicker_amount * (0.55 * sin(_t * 6.1) + 0.3 * sin(_t * 11.7 + 1.3) + 0.15 * sin(_t * 23.3 + 2.9))
	var k := 1.0 / absf((get_parent() as Node2D).global_scale.y)  # world px -> parent-local units
	var size := float(texture.get_width())
	var pulse := 1.0 + 0.4 * (f - 1.0)
	modulate = Color(light_color, intensity * f)
	scale = Vector2.ONE * (2.0 * radius / size) * k * pulse
	if ground_light:
		ground_light.modulate = Color(light_color, ground_intensity * f)
		ground_light.scale = Vector2(1.0, ground_squash) * (2.0 * ground_radius / size) * k * pulse
