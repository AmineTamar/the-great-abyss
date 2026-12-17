extends Node2D
## Enemy placeholder (crawler and variants): ground shadow, outlined body shape, eyes toward movement, hit
## flash, spawn warning, damage numbers (critical hits shown separately) and a death burst. Elites get a gold
## outline and are larger; slowed enemies are tinted icy blue; a Radiance mark shows as a diamond above the
## head (gold = from Q, orange = from E). Visual only; reads its Enemy parent.
## Redraws only when something visible changes (eye direction in 16 steps, flash, spawn warning) and draws
## as a single cached mesh, so a large crowd costs little per frame.

const FloatingText := preload("res://scripts/visuals/floating_text.gd")
const DeathBurst := preload("res://scripts/visuals/death_burst.gd")
const EYE_STEPS := 16

static var _meshes := {}  ## Shared triangle meshes by look, eye step and flash state.

enum Look { DOME, DIAMOND, BLOCK, TRIANGLE, STAR }

@export var shape := Look.DOME
@export var body_color := Color(0.82, 0.16, 0.2)
@export var width := 40.0
@export var height := 44.0  ## ≈ 0.4 × the Lightkeeper's height.

@export_group("Hit feedback")
@export var flash_color := Color.WHITE
@export_range(0.0, 0.5, 0.01, "suffix:s") var flash_time := 0.1
@export_range(0.0, 1.0, 0.01) var hit_punch := 0.3  ## Extra scale right after a hit.
@export var show_damage_numbers := true
@export var number_color := Color(1.0, 0.97, 0.85)
@export var number_size := 22
@export_range(0.0, 1.0, 0.01, "suffix:s") var number_merge_time := 0.3  ## Hits within this time add to one number.
@export var max_damage_numbers := 40  ## Shared cap on damage numbers on screen.
@export var elite_color := Color(1.0, 0.8, 0.2)
@export_range(1.0, 2.0, 0.05) var elite_scale := 1.3
@export var slow_color := Color(0.55, 0.85, 1.0)

@export_group("Death")
@export var death_shards := 10
@export_range(0.1, 2.0, 0.05, "suffix:s") var death_lifetime := 0.45

var _flash := 0.0
var _time := 0.0
var _eye := -1  ## Drawn eye direction step, or -1 when looking away (eyes hidden).
var _number: FloatingText  ## Latest damage number, merged into while young.
var _slowed := false
var _mark := -1

@onready var enemy: Enemy = get_parent()


func _ready() -> void:
	var health := enemy.get_node(^"Health") as Health
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	if enemy.elite:
		width *= elite_scale
		height *= elite_scale
	_eye = _eye_step()
	set_process(enemy.is_spawning())


func _physics_process(_delta: float) -> void:  # movement changes on ticks only
	var step := _eye_step()
	var slowed := enemy.slow > 0.0
	if step != _eye or slowed != _slowed or enemy.radiance_mark != _mark:
		_eye = step
		_slowed = slowed
		_mark = enemy.radiance_mark
		queue_redraw()


func _process(delta: float) -> void:  # only while flashing or spawning
	_time += delta
	queue_redraw()
	if enemy.is_spawning():
		return
	_flash = maxf(_flash - delta, 0.0)
	var punch := hit_punch * (_flash / flash_time) if flash_time > 0.0 else 0.0
	scale = Vector2(1.0 + punch, 1.0 + punch * 0.6)  # squash-and-pop around the feet
	if _flash <= 0.0:
		set_process(false)


func _eye_step() -> int:
	var dir := enemy.move_dir
	if dir.y <= -0.6:
		return -1
	return posmod(roundi(dir.angle() / TAU * EYE_STEPS), EYE_STEPS)


func _draw() -> void:
	if enemy.is_spawning():  # pulsing, shrinking ring where it will appear
		var pulse := 0.5 + 0.5 * sin(_time * 18.0)
		var r := 12.0 + enemy.spawn_warning_left * 24.0
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, CameraTilt.GROUND))
		draw_circle(Vector2.ZERO, r, Color(body_color, 0.15 + 0.15 * pulse))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 28, Color(1.0, 0.3, 0.25, 0.6 + 0.4 * pulse), 2.5)
		draw_set_transform(Vector2.ZERO)
		return
	var mesh := _mesh()
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), mesh[0], mesh[1], mesh[2])


## The whole crawler (shadow, outlined dome, eyes) as one vertex-coloured triangle list: a single draw
## command per crawler. Shared between crawlers with the same look, eye step and flash state.
func _mesh() -> Array:
	var key := [_eye, _flash > 0.0, body_color, flash_color, width, height, shape, enemy.elite, _slowed, _mark]
	if _meshes.has(key):
		return _meshes[key]
	var mesh := [PackedInt32Array(), PackedVector2Array(), PackedColorArray()]
	var w := width / 2.0
	var dome_ry := height * 0.55
	var center := Vector2(0, -height * 0.45)
	_ellipse(mesh, Vector2.ZERO, Vector2(w + 2.0, (w + 2.0) * CameraTilt.GROUND), Color(0, 0, 0, 0.35), 20)
	var color := body_color.lerp(slow_color, 0.5) if _slowed else body_color
	if enemy.elite:
		_body(mesh, center, Vector2(w + 5.0, dome_ry + 5.0), elite_color)
	_body(mesh, center, Vector2(w + 1.0, dome_ry + 1.0), body_color.darkened(0.6))
	_body(mesh, center, Vector2(w - 1.0, dome_ry - 1.0), color.lerp(flash_color, 0.85) if _flash > 0.0 else color)
	if _eye >= 0:  # eyes slide toward the movement side; hidden when heading away
		var dir := Vector2.RIGHT.rotated(_eye * TAU / EYE_STEPS)
		var eye_c := Vector2(dir.x * w * 0.45, -height * 0.55)
		for s: float in [-1.0, 1.0]:
			var p := eye_c + Vector2(s * w * 0.3, 0)
			_ellipse(mesh, p, Vector2(4.5, 4.5), Color(1, 0.95, 0.8), 12)
			_ellipse(mesh, p + dir * 1.5, Vector2(2.2, 2.2), Color(0.1, 0.02, 0.02), 8)
	if _mark >= 0:  # Radiance mark: glowing diamond above the head
		var m := Vector2(0, -height - 16.0)
		var mc := Color(1.0, 0.85, 0.3) if _mark == 0 else Color(1.0, 0.5, 0.15)
		_fan(mesh, m, PackedVector2Array([m + Vector2(0, -11), m + Vector2(8, 0), m + Vector2(0, 11), m + Vector2(-8, 0)]), Color(mc, 0.35))
		_fan(mesh, m, PackedVector2Array([m + Vector2(0, -7), m + Vector2(5, 0), m + Vector2(0, 7), m + Vector2(-5, 0)]), mc)
	_meshes[key] = mesh
	return mesh


## Body outline for the current shape with half-extents `r`, as a triangle fan around `center`.
func _body(mesh: Array, center: Vector2, r: Vector2, color: Color) -> void:
	var outline := PackedVector2Array()
	match shape:
		Look.DIAMOND:
			outline = [Vector2(0, -r.y), Vector2(r.x, 0), Vector2(0, r.y), Vector2(-r.x, 0)]
		Look.BLOCK:
			var c := 0.3 * minf(r.x, r.y)
			outline = [Vector2(-r.x + c, -r.y), Vector2(r.x - c, -r.y), Vector2(r.x, -r.y + c), Vector2(r.x, r.y - c),
				Vector2(r.x - c, r.y), Vector2(-r.x + c, r.y), Vector2(-r.x, r.y - c), Vector2(-r.x, -r.y + c)]
		Look.TRIANGLE:
			outline = [Vector2(0, -r.y), Vector2(r.x, r.y * 0.8), Vector2(-r.x, r.y * 0.8)]
		Look.STAR:
			for i in 16:
				var k := 1.0 if i % 2 == 0 else 0.72
				outline.append(Vector2.RIGHT.rotated(TAU * i / 16.0) * r * k)
		_:
			_ellipse(mesh, center, r, color, 28)
			return
	for i in outline.size():
		outline[i] += center
	_fan(mesh, center, outline, color)


static func _ellipse(mesh: Array, center: Vector2, radii: Vector2, color: Color, segments: int) -> void:
	var outline := PackedVector2Array()
	for i in segments:
		outline.append(center + Vector2.RIGHT.rotated(TAU * i / segments) * radii)
	_fan(mesh, center, outline, color)


static func _fan(mesh: Array, center: Vector2, outline: PackedVector2Array, color: Color) -> void:
	var segments := outline.size()
	var points: PackedVector2Array = mesh[1]
	var first := points.size()
	points.append(center)
	points.append_array(outline)
	var colors: PackedColorArray = mesh[2]
	for i in segments + 1:
		colors.append(color)
	var indices: PackedInt32Array = mesh[0]
	for i in segments:
		indices.append_array([first, first + 1 + i, first + 1 + (i + 1) % segments])
	mesh[0] = indices
	mesh[1] = points
	mesh[2] = colors


func _on_damaged(amount: float) -> void:
	_flash = flash_time
	set_process(true)
	if not show_damage_numbers:
		return
	var h := enemy.health as Health
	if h.last_hit_critical or (h.last_hit_kind != Hit.NORMAL and h.last_hit_kind != Hit.BURN):  # own, styled number
		if FloatingText.live < max_damage_numbers + 10:
			FloatingText.spawn(enemy.get_parent(), enemy.global_position + Vector2(randf_range(-8, 8), -height - 22.0),
				amount, h.last_hit_kind, h.last_hit_critical, number_size)
		return
	if is_instance_valid(_number) and _number.age() < number_merge_time:
		_number.add(amount)
		return
	if FloatingText.live >= max_damage_numbers:
		return
	_number = FloatingText.new()
	_number.color = number_color
	_number.font_size = number_size
	_number.add(amount)
	enemy.get_parent().add_child(_number)
	_number.global_position = enemy.global_position + Vector2(0, -height - 8.0)


func _on_died() -> void:
	if enemy.quiet_death:
		return
	var burst := DeathBurst.new()
	burst.color = body_color
	burst.shards = death_shards * (2 if enemy.elite else 1)
	burst.spread = 46.0 * (1.7 if enemy.elite else 1.0)
	burst.lifetime = death_lifetime
	enemy.get_parent().add_child(burst)
	burst.global_position = enemy.global_position
