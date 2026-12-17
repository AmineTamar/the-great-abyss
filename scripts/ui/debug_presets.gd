extends CanvasLayer
## Temporary combat-testing presets toggled with F1–F4, listed on screen. Debug only.
##   F1 multishot · F2 rapid fire · F3 high enemy density · F4 Test7 pace (≈ Test7-equivalent speeds for
##   player, dash, enemies and bolts). Each preset remembers the values it replaced and restores them when
##   switched off, so presets combine freely and never overwrite each other's settings.

@export var player: CharacterBody2D
@export var session: CombatSession

@export_group("Multishot (F1)")
@export var multishot_count := 3
@export var multishot_spread := 14.0

@export_group("Rapid fire (F2)")
@export var rapid_fire_interval := 0.15

@export_group("High density (F3)")
@export var density_rate_multiplier := 3.0
@export var density_max_active := 250

@export_group("Test7 pace (F4)")
@export var pace_player_speed := 430.0
@export var pace_dash_distance := 260.0
@export var pace_dash_duration := 0.2
@export var pace_enemy_speed_scale := 1.23  ## × the crawler's 175 px/s ≈ 215 px/s.
@export var pace_projectile_speed := 1700.0

const NAMES := ["F1 Multishot", "F2 Rapid fire", "F3 High density", "F4 Test7 pace"]
const KEYS := [KEY_F1, KEY_F2, KEY_F3, KEY_F4]

var _on := [false, false, false, false]
var _saved: Array[Array] = [[], [], [], []]  ## Per preset: the values it replaced.
var _label := Label.new()


func _ready() -> void:
	_label.position = Vector2(20, 52)
	_label.add_theme_font_size_override(&"font_size", 13)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_constant_override(&"outline_size", 4)
	add_child(_label)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var i := KEYS.find(key.physical_keycode)
	if i < 0:
		return
	toggle(i)
	get_viewport().set_input_as_handled()


func is_on(i: int) -> bool:
	return _on[i]


func toggle(i: int) -> void:
	_on[i] = not _on[i]
	var settings := _settings(i)
	if _on[i]:
		_saved[i] = settings.map(func(s: Array) -> Variant: return s[0].get(s[1]))
		for s in settings:
			_set_value(s[0], s[1], s[2])
	else:
		for j in settings.size():
			_set_value(settings[j][0], settings[j][1], _saved[i][j])
	_refresh()


## [object, property, preset value] triples for preset `i`.
func _settings(i: int) -> Array:
	var weapon: ProjectileWeapon = player.weapon
	var dash: Dash = player.dash
	var spawner := session.spawner
	match i:
		0: return [[weapon, &"projectile_count", multishot_count], [weapon, &"spread_degrees", multishot_spread]]
		1: return [[weapon, &"attack_interval", rapid_fire_interval]]
		2: return [[spawner, &"rate_multiplier", density_rate_multiplier], [spawner, &"max_active", density_max_active]]
		_: return [[player, &"speed", pace_player_speed], [dash, &"distance", pace_dash_distance],
			[dash, &"duration", pace_dash_duration], [spawner, &"enemy_speed_scale", pace_enemy_speed_scale],
			[weapon, &"projectile_speed", pace_projectile_speed]]


func _set_value(object: Object, property: StringName, value: Variant) -> void:
	if object is EnemySpawner and property == &"enemy_speed_scale":
		(object as EnemySpawner).set_enemy_speed_scale(value)  # also rescales enemies already in play
	else:
		object.set(property, value)


func _refresh() -> void:
	var parts := PackedStringArray()
	for i in NAMES.size():
		parts.append("%s %s" % [NAMES[i], "ON" if _on[i] else "off"])
	parts.append("F6 Performance")
	parts.append("F7 Sandbox")
	_label.text = "   ".join(parts)
