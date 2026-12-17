class_name CombatSession
extends Node2D
## One survival run: wires the player into navigation, spawning (WaveDirector) and pickups, owns the run's
## progression (XP, level-ups, weapons, passives, ability upgrades) and applies its effects, tracks time,
## kills and damage, and runs the boss encounter (arrival: enemies flee, attacks clear, the arena darkens and
## the boss emerges; death: slow motion and a large explosion). Ends the run on death or victory (pauses the
## tree, shows the summary). Restart reloads the scene, so nothing run-specific survives it.
## Keep this node Y-sorted so spawned enemies sort with the level.

signal game_over

@export var player: CharacterBody2D
@export var arena_bounds := Rect2(160, 220, 1680, 720)  ## Walkable area used for navigation and spawning.
@export var auto_pick_upgrades := false  ## Resolve level-ups instantly with the first choice (tests).
@export_range(0.0, 1.0, 0.05) var elite_heal_chance := 0.5
@export var heal_drop := 25.0
@export var mend_heal := 40.0
@export var boss_darkness := Color(0.6, 0.55, 0.7)
@export_range(0.5, 5.0, 0.1, "suffix:s") var flee_time := 2.2
@export_range(0.5, 5.0, 0.1, "suffix:s") var boss_intro_time := 3.0

var elapsed := 0.0
var kills := 0
var elite_kills := 0
var running := true
var victory := false
var boss_defeated := false
var progression := Progression.new()
var stats := RunStats.new()
var weapons := {}  ## Weapon id -> weapon node on the player.
var boss: Enemy
var boss_intro_left := 0.0
var announcement := ""
var announcement_left := 0.0
var _pause_reasons := {}
var _base_max_health := 100.0
var _darkness := CanvasModulate.new()

@onready var flow: FlowField = $FlowField
@onready var spawner: EnemySpawner = $EnemySpawner
@onready var director: WaveDirector = $WaveDirector
@onready var xp_field: XpField = $XpField
@onready var hud: Node = $HUD/Hud
@onready var level_up: LevelUpScreen = $LevelUp/Screen
@onready var game_over_screen: GameOverScreen = $GameOver/Screen
@onready var health: Health = player.get_node(^"Health")
@onready var detonation: LanternDetonation = player.get_node(^"LanternDetonation")
@onready var memory: BurningMemory = player.get_node(^"BurningMemory")
@onready var ultimate: DawnAscension = player.get_node(^"DawnAscension")
@onready var radiance: Radiance = player.get_node(^"Radiance")


func _ready() -> void:
	add_to_group(&"combat_session")
	flow.bounds = arena_bounds
	flow.target = player
	spawner.target = player
	spawner.enemy_killed.connect(_on_enemy_killed)
	director.session = self
	director.spawner = spawner
	director.announced.connect(announce)
	director.boss_spawned.connect(_on_boss_spawned)
	xp_field.collector = player
	xp_field.collected.connect(_on_collected)
	health.died.connect(_on_player_died)
	hud.session = self
	hud.get_node(^"DashIndicator").dash = player.get_node(^"Dash")
	level_up.chosen.connect(_on_chosen)
	level_up.reroll_requested.connect(_on_reroll)
	game_over_screen.restart_requested.connect(restart)
	_darkness.color = Color.WHITE
	add_child(_darkness)
	_base_max_health = health.max_health
	weapons[&"magic_bolt"] = player.get_node(^"MagicBolt")
	stats.update(progression.ranks)
	_apply_effects()


func _physics_process(delta: float) -> void:
	if not running:
		return
	elapsed += delta
	if stats.regen_per_second > 0.0:
		health.heal(stats.regen_per_second * delta)


func _process(delta: float) -> void:
	announcement_left = maxf(announcement_left - delta, 0.0)
	boss_intro_left = maxf(boss_intro_left - delta, 0.0)
	if running and progression.pending > 0 and _pause_reasons.is_empty() and not boss_engaged() and not boss_defeated:
		if auto_pick_upgrades:
			while progression.pending > 0:
				apply_choice(progression.roll_choices()[0])
				progression.pending -= 1
		else:
			set_paused(&"level_up", true)
			level_up.open(progression.roll_choices(), progression)
			Sfx.play(get_tree(), &"chime")


## True once the boss has emerged and is fighting (level-up menus wait until the run ends).
func boss_engaged() -> bool:
	return is_instance_valid(boss) and not boss.is_spawning()


func announce(text: String, duration := 3.0) -> void:
	announcement = text
	announcement_left = duration


## Pauses the tree while any reason is active (level-up, debug menu, end of run).
func set_paused(reason: StringName, on: bool) -> void:
	if on:
		_pause_reasons[reason] = true
	else:
		_pause_reasons.erase(reason)
	get_tree().paused = not _pause_reasons.is_empty()


func is_paused_for(reason: StringName) -> bool:
	return _pause_reasons.has(reason)


## Applies an upgrade or reward pick and its effects. Returns false if the pick is not allowed.
func apply_choice(id: StringName) -> bool:
	if not progression.apply(id):
		return false
	stats.update(progression.ranks)
	_apply_effects()
	if id == &"vitality":
		health.heal(Upgrades.PASSIVES[id]["value"])
	elif id == &"mend":
		health.heal(mend_heal)
	return true


## Grants `count` levels at once (debug); each still needs its own choice.
func grant_levels(count: int) -> void:
	for i in count:
		progression.add_xp(progression.xp_required() - progression.xp)


func _on_chosen(id: StringName) -> void:
	apply_choice(id)
	progression.pending -= 1
	if progression.pending > 0 and running:
		level_up.open(progression.roll_choices(), progression)
	else:
		level_up.close()
		set_paused(&"level_up", false)


func _on_reroll() -> void:
	if progression.rerolls > 0:
		progression.rerolls -= 1
		level_up.open(progression.roll_choices(), progression)


## Pushes progression and stats into the player, its abilities and weapons, adding newly acquired weapons.
func _apply_effects() -> void:
	var bolt := weapons[&"magic_bolt"] as ProjectileWeapon
	for id in progression.weapons:
		if not weapons.has(id):
			var node := (load(Upgrades.WEAPONS[id]["scene"]) as PackedScene).instantiate()
			if node is ProjectileWeapon:
				(node as ProjectileWeapon).aim_source = bolt
			player.add_child(node)
			weapons[id] = node
		var weapon: Node = weapons[id]
		weapon.set(&"rank", progression.rank(id))
		weapon.set(&"stats", stats)
	player.set(&"speed_scale", stats.move_mult)
	var dash := player.get_node(^"Dash") as Dash
	dash.cooldown_scale = stats.dash_cooldown_mult
	dash.max_charges = stats.dash_charges
	for ability: Node in [detonation, memory, ultimate, radiance]:
		ability.set(&"stats", stats)
	xp_field.pickup_mult = stats.pickup_mult
	var max_health := _base_max_health + stats.max_health_bonus
	if not is_equal_approx(max_health, health.max_health):
		health.set_max_health(max_health)


func _on_collected(kind: int, value: float) -> void:
	if kind == XpField.Kind.HEAL:
		health.heal(value)
	elif running:
		progression.add_xp(value * stats.xp_mult)


func _on_enemy_killed(enemy: Enemy) -> void:
	if enemy == boss and running:
		_boss_death(enemy.global_position)
		return
	if enemy.self_destructed or not running:
		return
	kills += 1
	if enemy.elite:
		elite_kills += 1
		if randf() < elite_heal_chance:
			xp_field.drop(enemy.global_position + Vector2(24, 0), heal_drop, XpField.Kind.HEAL)
	xp_field.drop(enemy.global_position, enemy.xp_value)


## Boss arrival: everything else flees harmlessly and vanishes, hostile attacks clear, the arena darkens and
## the boss emerges (its spawn warning) while the player keeps control.
func _on_boss_spawned(b: Enemy) -> void:
	boss = b
	boss_intro_left = boss_intro_time
	for enemy in spawner.active.duplicate():
		if enemy != boss:
			enemy.flee(boss.global_position, flee_time)
	_clear_attacks()
	create_tween().tween_property(_darkness, ^"color", boss_darkness, 1.2)
	Sfx.play(get_tree(), &"roar", 2.0, 0.8)
	Feedback.shake(get_tree(), 0.5)


## Boss death: attacks and summons vanish, a chain of explosions in slow motion, then the victory summary.
func _boss_death(at: Vector2) -> void:
	boss_defeated = true
	health.god_mode = true
	spawner.stop()
	for enemy in spawner.active.duplicate():
		if enemy != boss:
			enemy.vanish()
	_clear_attacks()
	Feedback.slow(get_tree(), 0.25, 1.8)
	Feedback.shake(get_tree(), 1.0)
	Sfx.play(get_tree(), &"boom", 4.0, 0.7)
	for i in 5:
		get_tree().create_timer(0.25 * i, true, false, true).timeout.connect(_death_blast.bind(at, i))
	get_tree().create_timer(2.6, true, false, true).timeout.connect(end_run.bind(true))
	create_tween().tween_property(_darkness, ^"color", Color.WHITE, 2.0)


func _death_blast(at: Vector2, i: int) -> void:
	if not is_inside_tree():
		return
	var offset := Vector2.ZERO if i == 0 else Vector2.RIGHT.rotated(randf() * TAU) * randf_range(60.0, 160.0)
	BurstFx.spawn(Hit.world(get_tree()), at + offset, {"color": Color(0.5, 0.95, 1.0) if i % 2 == 0 else Color(1.0, 0.85, 0.4),
		"core_color": Color(1, 1, 1), "radius": 260.0 if i == 0 else 140.0, "lifetime": 0.8, "rings": 3,
		"fill": 0.45, "sparks": 30, "embers": 20, "height": 80.0})
	Feedback.shake(get_tree(), 0.4)
	if i > 0:
		Sfx.play(get_tree(), &"pop", 0.0, 0.6 + 0.1 * i)


func _clear_attacks() -> void:
	for group: StringName in [&"enemy_shots", &"danger_zones"]:
		for node in get_tree().get_nodes_in_group(group):
			node.queue_free()


func _on_player_died() -> void:
	end_run(false)


func end_run(won: bool) -> void:
	if not running:
		return
	running = false
	victory = won
	announcement_left = 0.0
	boss_intro_left = 0.0
	spawner.stop()
	ultimate.finish()
	level_up.close()
	set_paused(&"end", true)
	game_over_screen.open("VICTORY" if won else "YOU FELL", summary())
	game_over.emit()


## Total damage dealt by each source, by display name.
func damage_by_source() -> Dictionary:
	var result := {}
	for id in progression.weapons:
		result[Upgrades.display_name(id)] = float(weapons[id].get(&"damage_dealt"))
	result["Lantern Detonation (Q)"] = detonation.damage_dealt
	result["Burning Memory (E)"] = memory.damage_dealt
	result["Radiance"] = radiance.damage_dealt
	result["Dawn Ascension (R)"] = ultimate.damage_dealt
	return result


func summary() -> String:
	var t := int(elapsed)
	var damage := damage_by_source()
	var total := 0.0
	for v: float in damage.values():
		total += v
	var lines := PackedStringArray([
		"Survived %02d:%02d     Level %d" % [floori(t / 60.0), t % 60, progression.level],
		"Enemies defeated %d     Elites %d     Boss %s" % [kills, elite_kills, "defeated" if boss_defeated else "not defeated"],
		"Total damage %d" % roundi(total), "", "WEAPONS"])
	for id in progression.weapons:
		lines.append("%s  rank %d  -  %d" % [Upgrades.display_name(id), progression.rank(id), roundi(damage[Upgrades.display_name(id)])])
	lines.append("")
	lines.append("ABILITIES")
	lines.append("Lantern Detonation (Q)  -  %d   (%d casts)" % [roundi(detonation.damage_dealt), detonation.casts])
	lines.append("Burning Memory (E)  -  %d   (%d casts)" % [roundi(memory.damage_dealt), memory.casts])
	lines.append("Radiance  -  %d   (%d combos, %d detonations)" % [roundi(radiance.damage_dealt), radiance.combos, radiance.detonations])
	lines.append("Dawn Ascension (R)  -  %d   (%d casts)" % [roundi(ultimate.damage_dealt), ultimate.casts])
	var passives := PackedStringArray()
	for id: StringName in Upgrades.PASSIVES:
		if progression.rank(id) > 0:
			passives.append("%s %d" % [Upgrades.display_name(id), progression.rank(id)])
	lines.append("")
	lines.append("UPGRADES")
	lines.append(", ".join(passives) if not passives.is_empty() else "none")
	return "\n".join(lines)


## Kills every regular enemy without rewards and removes enemy attacks (debug).
func clear_enemies() -> void:
	for enemy in spawner.active.duplicate():
		if enemy != boss:
			enemy.self_destruct()
	_clear_attacks()


func restart() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().reload_current_scene()
