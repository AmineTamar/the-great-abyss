extends "res://tests/test_case.gd"
## P01: XP and level-up maths, upgrade offers (slots, ranks, fallbacks), stat stacking and caps, and a
## clean restart of all run progression in the real survival arena.

const ARENA := "res://scenes/environments/survival_arena.tscn"


func after_each() -> void:
	get_tree().paused = false
	if get_tree().current_scene:
		get_tree().unload_current_scene()
	await ticks(2)


func test_xp_carries_over_and_queues_level_ups() -> void:
	var p := Progression.new()
	check(p.xp_required(2) > p.xp_required(1) and p.xp_required(10) > p.xp_required(9), "requirements grow")
	var three := p.xp_required(1) + p.xp_required(2) + p.xp_required(3)
	check(p.add_xp(three + 1.5) == 3, "three levels from one large gain")
	check(p.level == 4 and p.pending == 3, "level 4 with three pending choices")
	check_near(p.xp, 1.5, 0.001, "excess XP kept")
	check(p.add_xp(0.0) == 0 and p.add_xp(-5.0) == 0, "no gain from zero or negative XP")


func test_offers_respect_slots_ranks_and_stats_stay_capped() -> void:
	var p := Progression.new()
	for i in 20:
		var choices := p.roll_choices()
		check(choices.size() == 3, "three choices")
		var unique := {}
		for id in choices:
			unique[id] = true
		check(unique.size() == choices.size(), "no duplicate choices")
		check(choices.any(func(id: StringName) -> bool: return Upgrades.is_weapon(id) and p.rank(id) == 0), "early sets offer a new weapon")
	for id: StringName in [&"orbiting_shards", &"chain_lightning", &"ember_burst", &"frost_nova"]:
		check(p.apply(id), "acquire " + id)
	check(p.weapons.size() == 5, "five weapon slots filled")
	check(not p.can_offer(&"spirit_blades") and not p.apply(&"spirit_blades"), "no sixth weapon")
	for i in 30:
		check(not p.roll_choices().has(&"spirit_blades"), "full slots: no new weapons offered")
	for i in 4:
		p.apply(&"magic_bolt")
	check(p.rank(&"magic_bolt") == 5 and not p.can_offer(&"magic_bolt"), "weapon maxes at rank 5")
	for id: StringName in Upgrades.WEAPONS:  # exhaust the whole pool
		while p.can_offer(id):
			p.apply(id)
	for id: StringName in Upgrades.PASSIVES:
		while p.can_offer(id):
			p.apply(id)
	var fallback := p.roll_choices()
	check(fallback.size() == 3 and fallback.all(func(id: StringName) -> bool: return Upgrades.FALLBACKS.has(id)), "exhausted pool offers fallbacks")
	var rerolls := p.rerolls
	p.apply(&"fortune")
	check(p.rerolls == rerolls + 1, "fortune adds a reroll")
	var stats := RunStats.new()
	var value := func(id: StringName) -> float: return float(Upgrades.PASSIVES[id]["value"])
	stats.update({&"power": 2, &"rapid_fire": 1, &"multishot": 2})
	check_near(stats.damage_mult, 1.0 + 2.0 * value.call(&"power"), 0.001, "power stacks additively")
	check_near(stats.attack_speed, 1.0 + value.call(&"rapid_fire"), 0.001, "rapid fire")
	check(stats.extra_projectiles == 2 * int(value.call(&"multishot")), "multishot")
	stats.update({&"quickstep": 99, &"critical": 99, &"fleetfoot": 99})
	check(stats.dash_cooldown_mult >= 0.5 and stats.crit_chance <= 0.75 and stats.move_mult <= 1.5, "over-ranked values stay capped")


func test_upgrades_apply_and_restart_resets_run() -> void:
	get_tree().change_scene_to_file(ARENA)
	await ticks(3)
	var session := get_tree().current_scene.get_node(^"CombatSession") as CombatSession
	var player := session.player
	var bolt: ProjectileWeapon = player.weapon
	session.grant_levels(2)
	await ticks(2)
	check(get_tree().paused and session.level_up.visible, "level-up pauses and shows choices")
	session.level_up.chosen.emit(&"spirit_blades")
	check(session.progression.pending == 1 and session.level_up.visible, "second pending level-up follows")
	session.level_up.chosen.emit(&"rapid_fire")
	check(not get_tree().paused and not session.level_up.visible, "resumes after the last choice")
	for id: StringName in [&"fleetfoot", &"vitality", &"quickstep", &"magic_bolt"]:
		check(session.apply_choice(id), "apply " + id)
	check(player.has_node(^"SpiritBlades"), "new weapon added to the player")
	var value := func(id: StringName) -> float: return float(Upgrades.PASSIVES[id]["value"])
	check_near(player.get(&"speed_scale"), 1.0 + value.call(&"fleetfoot"), 0.001, "fleetfoot speeds up the player")
	check_near(session.health.max_health, 100.0 + value.call(&"vitality"), 0.001, "vitality raises max health")
	check_near(player.dash.effective_cooldown(), 1.8 * (1.0 - value.call(&"quickstep")), 0.001, "quickstep shortens the dash cooldown")
	check_near(bolt.effective_interval(), 0.35 / (1.0 + value.call(&"rapid_fire")), 0.001, "rapid fire speeds up the bolt")
	check(bolt.attack_interval == 0.35 and player.speed == 350.0, "base values untouched")
	session.restart()
	await ticks(3)
	var fresh := get_tree().current_scene.get_node(^"CombatSession") as CombatSession
	var p := fresh.player
	check(fresh.progression.level == 1 and fresh.progression.pending == 0 and fresh.progression.rerolls == 2, "fresh progression")
	check(fresh.progression.weapons.size() == 1 and fresh.progression.weapons[0] == &"magic_bolt" and not p.has_node(^"SpiritBlades"), "only Magic Bolt")
	check(p.get(&"speed_scale") == 1.0 and p.dash.effective_cooldown() == 1.8, "movement and dash reset")
	check(fresh.health.max_health == 100.0 and fresh.health.current == 100.0, "health reset")
	check(is_equal_approx(p.weapon.effective_interval(), 0.35) and fresh.stats.damage_mult == 1.0, "weapon stats reset")
	check(fresh.kills == 0 and fresh.elapsed < 0.2 and fresh.xp_field.count() == 0, "fresh counters and pickups")
