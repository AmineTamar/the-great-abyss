extends CanvasLayer
## Development-only sandbox menu, toggled with F7 (pauses the run while open). Grants levels and upgrades,
## spawns elites or the boss, toggles invulnerability, heals, clears enemies, jumps to a wave, scales enemy
## density and restarts. Ability tools: fill ultimate, reset cooldowns, dense group, Radiance combo test, boss
## phase select and example builds. Everything acts on the current run only; restarting resets it.

const BUILDS := {
	"Projectile build": {&"magic_bolt": 4, &"spirit_blades": 4, &"multishot": 2, &"rapid_fire": 2, &"piercing": 1, &"power": 2},
	"Elemental build": {&"chain_lightning": 4, &"frost_nova": 4, &"ember_burst": 4, &"power": 2, &"expansion": 2, &"critical": 1},
	"Lantern build": {&"orbiting_shards": 3, &"q_echo": 1, &"q_mastery": 2, &"e_flames": 2, &"solar_flare": 2,
		&"kindled_soul": 2, &"twin_step": 1, &"expansion": 2},
}

@export var session: CombatSession
@export var toggle_key := KEY_F7

var _panel := PanelContainer.new()
var _upgrade := OptionButton.new()
var _wave := OptionButton.new()
var _density := HSlider.new()
var _density_label := Label.new()
var _god := CheckBox.new()
var _phase := OptionButton.new()
var _build := OptionButton.new()
var _status := Label.new()
var _ids: Array[StringName] = []
var _message := ""


func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not session.is_node_ready():
		await session.ready  # the session (our parent) wires its director after its children are ready
	_panel.position = Vector2(20, 120)
	_panel.custom_minimum_size = Vector2(560, 0)
	_panel.hide()
	add_child(_panel)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override(&"separation", 12)
	_panel.add_child(columns)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(270, 0)
	box.add_theme_constant_override(&"separation", 5)
	columns.add_child(box)
	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(270, 0)
	side.add_theme_constant_override(&"separation", 5)
	columns.add_child(side)
	var title := Label.new()
	title.text = "DEBUG SANDBOX  [F7]"
	box.add_child(title)
	var abilities := Label.new()
	abilities.text = "ABILITIES / BOSS"
	side.add_child(abilities)
	_button(side, "Fill ultimate energy", func() -> void: session.ultimate.fill())
	_button(side, "Reset ability cooldowns", _reset_cooldowns)
	_button(side, "Spawn dense group (40)", _dense_group)
	_button(side, "Radiance combo test", _radiance_test)
	_button(side, "Spawn boss (arrival)", func() -> void: session.director.start_boss())
	for text: String in ["Phase 1  (100%)", "Phase 2  (49%)", "Enrage  (19%)"]:
		_phase.add_item(text)
	side.add_child(_phase)
	_button(side, "Set boss phase", _set_phase)
	for build: String in BUILDS:
		_build.add_item(build)
	side.add_child(_build)
	_button(side, "Apply example build", _apply_build)
	_button(box, "Grant 1 level", func() -> void: session.grant_levels(1))
	_button(box, "Grant 5 levels", func() -> void: session.grant_levels(5))
	for id: StringName in Upgrades.WEAPONS:
		_ids.append(id)
		_upgrade.add_item("Weapon: " + Upgrades.display_name(id))
	for id: StringName in Upgrades.PASSIVES:
		_ids.append(id)
		_upgrade.add_item(("Ability: " if Upgrades.is_ability_upgrade(id) else "Passive: ") + Upgrades.display_name(id))
	box.add_child(_upgrade)
	_button(box, "Give / rank up selected", _give)
	_button(box, "Spawn elite", func() -> void: session.director.spawn_elite())
	_god.text = "Invulnerable"
	_god.toggled.connect(func(on: bool) -> void: session.health.god_mode = on)
	box.add_child(_god)
	_button(box, "Restore health", func() -> void: session.health.heal(session.health.max_health))
	_button(box, "Clear enemies", func() -> void: session.clear_enemies())
	for wave: Dictionary in session.director.waves:
		var t := int(wave["time"])
		_wave.add_item("%02d:%02d  %s" % [floori(t / 60.0), t % 60, wave.get("text", "")])
	var boss_t := int(session.director.boss_time)
	_wave.add_item("%02d:%02d  Boss" % [floori(boss_t / 60.0), boss_t % 60])
	box.add_child(_wave)
	_button(box, "Advance to selected wave", _advance)
	_density.min_value = 0.25
	_density.max_value = 4.0
	_density.step = 0.25
	_density.value = 1.0
	_density.value_changed.connect(_on_density)
	box.add_child(_density_label)
	box.add_child(_density)
	_button(box, "Restart run", func() -> void: session.restart())
	_status.add_theme_font_size_override(&"font_size", 12)
	box.add_child(_status)
	_on_density(1.0)


func _button(parent: Node, text: String, action: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.pressed.connect(func() -> void:
		action.call()
		_refresh())
	parent.add_child(b)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.physical_keycode == toggle_key:
		get_viewport().set_input_as_handled()
		_panel.visible = not _panel.visible
		session.set_paused(&"debug", _panel.visible)
		_refresh()


func _give() -> void:
	var id := _ids[_upgrade.selected]
	if not session.apply_choice(id):
		_message = "%s: not available (maxed or no free slot)\n" % Upgrades.display_name(id)


func _advance() -> void:
	var waves := session.director.waves
	if _wave.selected < waves.size():
		session.director.jump_to(float(waves[_wave.selected]["time"]))
	else:
		session.director.jump_to(session.director.boss_time - session.director.boss_warning)


func _on_density(value: float) -> void:
	session.director.density = value
	_density_label.text = "Enemy density x%.2f" % value


func _refresh() -> void:
	var prog := session.progression
	var weapons := PackedStringArray()
	for id in prog.weapons:
		weapons.append("%s %d" % [Upgrades.display_name(id), prog.rank(id)])
	_status.text = _message + "Lv %d  pending %d\n%s" % [prog.level, prog.pending, ", ".join(weapons)]
	_message = ""


func _reset_cooldowns() -> void:
	session.detonation.reset_cooldown()
	session.memory.reset_cooldown()
	var dash := session.player.get_node(^"Dash") as Dash
	dash.charges = dash.max_charges


## 40 crawlers in a tight ring around a point ahead of the player.
func _dense_group() -> void:
	var center := session.player.global_position + Vector2(380, 0)
	session.spawner.spawn_group(session.director.scenes["crawler"], 40, center, 150.0)


## A tight cluster ahead of the player, already marked by Q: cast E into it to see a Radiance chain.
func _radiance_test() -> void:
	var center := session.player.global_position + Vector2(170, 0)  # inside Burning Memory's burst reach
	for i in 12:
		var enemy := session.spawner.spawn_at(center + Vector2.RIGHT.rotated(TAU * i / 12.0) * (30.0 + 25.0 * (i % 3)),
			0.0, session.director.scenes["crawler"])
		if enemy:
			enemy.radiance_left = session.radiance.mark_time * 2.0
			enemy.radiance_mark = Radiance.Q
	_message = "Marked group spawned: press E near it\n"


func _set_phase() -> void:
	if not is_instance_valid(session.boss):
		session.director.start_boss()
	var boss := session.boss
	if boss == null:
		return
	var ratio: float = [1.0, 0.49, 0.19][_phase.selected]
	boss.health.set_health(boss.health.max_health * ratio)


func _apply_build() -> void:
	var build: Dictionary = BUILDS[_build.get_item_text(_build.selected)]
	for id: StringName in build:
		while session.progression.rank(id) < int(build[id]):
			if not session.apply_choice(id):
				break
