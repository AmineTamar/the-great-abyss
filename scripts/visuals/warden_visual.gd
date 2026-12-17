extends Node2D
## Hollow Warden placeholder: a tall hooded silhouette with horns and a hollow glowing core. Rises out of a dark
## pool while emerging; the core brightens during wind-ups; phase 2 turns crimson with shoulder spikes and
## glowing cracks; phase 3 adds a pulsing aura. Shows Radiance marks, hit flashes and damage numbers.
## Redrawn every frame (single boss). Visual only; reads its parent.

const FloatingText := preload("res://scripts/visuals/floating_text.gd")
const DeathBurst := preload("res://scripts/visuals/death_burst.gd")

@export var body_color := Color(0.16, 0.2, 0.28)
@export var core_color := Color(0.5, 0.95, 1.0)
@export var enraged_color := Color(1.0, 0.25, 0.2)
@export var height := 190.0
@export var width := 120.0

var _flash := 0.0
var _number: Node2D
var _time := 0.0

@onready var boss: Enemy = get_parent()


func _ready() -> void:
	var health := boss.get_node(^"Health") as Health
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)


func _process(delta: float) -> void:
	_time += delta
	_flash = maxf(_flash - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	var w := width / 2.0
	var h := height
	var phase := int(boss.get(&"phase"))
	var windup := float(boss.call(&"windup_progress"))
	var glow := enraged_color if phase >= 2 else core_color
	var rise := 1.0
	if boss.is_spawning():  # emergence: a dark pool, then the silhouette rises out of it
		rise = clampf(1.0 - boss.spawn_warning_left / 2.2, 0.0, 1.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, CameraTilt.GROUND))
		draw_circle(Vector2.ZERO, w * 1.6 * minf(_time * 2.0, 1.0), Color(0.05, 0.0, 0.08, 0.8))
		draw_arc(Vector2.ZERO, w * 1.6, 0.0, TAU, 40, Color(glow, 0.5 + 0.5 * sin(_time * 12.0)), 3.0)
		draw_set_transform(Vector2.ZERO)
		if rise <= 0.0:
			return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, CameraTilt.GROUND))
	draw_circle(Vector2.ZERO, w * 1.1, Color(0, 0, 0, 0.4))
	if phase == 3:
		var pulse := 0.5 + 0.5 * sin(_time * 7.0)
		draw_circle(Vector2.ZERO, w * (1.6 + 0.3 * pulse), Color(enraged_color, 0.12 + 0.1 * pulse))
		draw_arc(Vector2.ZERO, w * (1.6 + 0.3 * pulse), 0.0, TAU, 40, Color(enraged_color, 0.6), 3.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, rise))
	var base := body_color.lerp(Color(0.25, 0.05, 0.08), 0.6) if phase >= 2 else body_color
	var body := base.lerp(Color.WHITE, 0.7) if _flash > 0.0 else base
	var robe := PackedVector2Array([Vector2(-w, 0), Vector2(-w * 0.75, -h * 0.55), Vector2(-w * 0.45, -h * 0.85),
		Vector2(0, -h), Vector2(w * 0.45, -h * 0.85), Vector2(w * 0.75, -h * 0.55), Vector2(w, 0),
		Vector2(w * 0.5, -h * 0.08), Vector2(0, 0), Vector2(-w * 0.5, -h * 0.08)])
	draw_colored_polygon(robe, body)
	robe.append(robe[0])
	draw_polyline(robe, glow.darkened(0.3), 3.0)
	for s: float in [-1.0, 1.0]:  # horns (longer once transformed)
		var reach := 1.12 if phase == 1 else 1.3
		draw_colored_polygon(PackedVector2Array([Vector2(s * w * 0.35, -h * 0.88), Vector2(s * w * 0.95, -h * reach),
			Vector2(s * w * 0.55, -h * 0.8)]), body.lightened(0.15))
		if phase >= 2:  # shoulder spikes and glowing cracks
			draw_colored_polygon(PackedVector2Array([Vector2(s * w * 0.6, -h * 0.6), Vector2(s * w * 1.25, -h * 0.78),
				Vector2(s * w * 0.8, -h * 0.5)]), body.lightened(0.1))
			draw_polyline(PackedVector2Array([Vector2(s * w * 0.2, -h * 0.3), Vector2(s * w * 0.45, -h * 0.42),
				Vector2(s * w * 0.35, -h * 0.6)]), Color(glow, 0.8), 2.5)
	var core := Vector2(0, -h * 0.55)
	var r := w * 0.32
	var flare := windup + (0.3 + 0.3 * sin(_time * 10.0) if phase == 3 else 0.0)
	draw_circle(core, r * (1.4 + flare * 0.8), Color(glow, 0.15 + 0.35 * clampf(flare, 0.0, 1.0)))
	draw_circle(core, r, Color(0.02, 0.02, 0.04))
	draw_arc(core, r, 0.0, TAU, 32, glow, 3.0 + flare * 4.0)
	draw_circle(core + Vector2(0, -r * 0.1), r * 0.25 * (1.0 + flare), Color(glow, 0.9))
	for s: float in [-1.0, 1.0]:  # eyes under the hood
		draw_circle(Vector2(s * w * 0.14, -h * 0.82), 5.0 + (2.0 if phase == 3 else 0.0), glow)
	draw_set_transform(Vector2.ZERO)
	if boss.radiance_left > 0.0:  # Radiance mark above the head
		var c := Color(1.0, 0.85, 0.3) if boss.radiance_mark == 0 else Color(1.0, 0.5, 0.15)
		var m := Vector2(0, -h * 1.3 - 10.0)
		var s := 12.0 + 2.0 * sin(_time * 10.0)
		draw_colored_polygon(PackedVector2Array([m + Vector2(0, -s), m + Vector2(s * 0.7, 0), m + Vector2(0, s), m + Vector2(-s * 0.7, 0)]), c)


func _on_damaged(amount: float) -> void:
	_flash = 0.08
	var health := boss.get_node(^"Health") as Health
	var at := boss.global_position + Vector2(randf_range(-40, 40), -height - 20.0)
	if health.last_hit_critical or (health.last_hit_kind != Hit.NORMAL and health.last_hit_kind != Hit.BURN):
		FloatingText.spawn(boss.get_parent(), at, amount, health.last_hit_kind, health.last_hit_critical, 24)
		return
	if is_instance_valid(_number) and _number.call(&"age") < 0.3:
		_number.call(&"add", amount)
		return
	_number = FloatingText.spawn(boss.get_parent(), at, amount, Hit.NORMAL, false, 22)


func _on_died() -> void:
	var burst := DeathBurst.new()
	burst.color = core_color
	burst.shards = 30
	burst.lifetime = 0.9
	burst.spread = 160.0
	boss.get_parent().add_child(burst)
	burst.global_position = boss.global_position
