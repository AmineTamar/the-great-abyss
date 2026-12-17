extends Node2D
## Short-lived damage number: pops in, rises and fades. `add()` merges further damage into it and pops it
## again. `live` counts instances (for caps and the performance overlay). Visual only; frees itself.

static var live := 0

const KIND_COLORS := {1: Color(1.0, 0.85, 0.3), 2: Color(1.0, 0.45, 0.9), 3: Color(1.0, 0.6, 0.25), 4: Color(1.0, 0.92, 0.5)}

var text := ""
var suffix := ""
var color := Color.WHITE
var font_size := 22
var lifetime := 0.6
var rise := 40.0
var pop_scale := 1.6  ## Start scale; settles to 1 over the first 0.12 s.

var _age := 0.0
var _value := 0.0


## A styled number: size grows with the amount; critical hits are larger and orange with "!", and ability,
## Radiance (with "*"), burn and ultimate damage get their own colours (see Hit kinds).
static func spawn(parent: Node, at: Vector2, amount: float, kind: int, crit: bool, base_size: int) -> Node2D:
	var ft: Node2D = load("res://scripts/visuals/floating_text.gd").new()
	var size := base_size + clampi(int(log(maxf(amount, 1.0)) / log(2.0)) * 2 - 6, 0, 14)
	ft.set(&"color", Color(1.0, 0.55, 0.1) if crit else KIND_COLORS.get(kind, Color(1.0, 0.97, 0.85)))
	if crit:
		size += 10
		ft.set(&"pop_scale", 2.1)
		ft.set(&"suffix", "!")
	elif kind == 2:
		size += 6
		ft.set(&"pop_scale", 1.9)
		ft.set(&"suffix", "*")
	elif kind == 1 or kind == 4:
		size += 4
	ft.set(&"font_size", size)
	ft.call(&"add", amount)
	parent.add_child(ft)
	ft.global_position = at
	return ft


func _enter_tree() -> void:
	live += 1


func _exit_tree() -> void:
	live -= 1


func _ready() -> void:
	z_index = 50
	position += Vector2(randf_range(-10.0, 10.0), randf_range(-6.0, 0.0))


func age() -> float:
	return _age


## Adds damage to the shown number and restarts the pop.
func add(amount: float) -> void:
	_value += amount
	text = str(roundi(_value)) + suffix
	_age = minf(_age, 0.04)
	queue_redraw()


func _process(delta: float) -> void:
	_age += delta
	if _age >= lifetime:
		queue_free()
		return
	position.y -= rise / lifetime * delta * (1.0 - _age / lifetime) * 2.0
	scale = Vector2.ONE * lerpf(pop_scale, 1.0, minf(_age / 0.12, 1.0))
	modulate.a = 1.0 - pow(_age / lifetime, 3.0)


func _draw() -> void:
	var font := ThemeDB.fallback_font
	var w := 120.0
	draw_string_outline(font, Vector2(-w / 2.0, 0), text, HORIZONTAL_ALIGNMENT_CENTER, w, font_size, 5, Color(0, 0, 0, 0.85))
	draw_string(font, Vector2(-w / 2.0, 0), text, HORIZONTAL_ALIGNMENT_CENTER, w, font_size, color)
