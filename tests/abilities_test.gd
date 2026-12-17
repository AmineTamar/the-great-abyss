extends "res://tests/test_case.gd"
## P01.1: Radiance chains stay bounded, the ultimate restores every modifier, and the boss encounter runs from
## arrival through death to victory and a clean restart.

const ARENA := "res://scenes/environments/survival_arena.tscn"


func after_each() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().unload_current_scene()
	await ticks(2)


func _load() -> CombatSession:
	get_tree().change_scene_to_file(ARENA)
	await ticks(3)
	var session := get_tree().current_scene.get_node(^"CombatSession") as CombatSession
	session.director.set_physics_process(false)  # no regular spawns
	session.spawner.stop()
	session.auto_pick_upgrades = true
	session.health.god_mode = true
	return session


func test_radiance_chain_is_bounded() -> void:
	var session := await _load()
	var radiance := session.radiance
	var crawler: PackedScene = session.director.scenes["crawler"]
	var enemies: Array[Enemy] = []
	var center := session.player.global_position + Vector2(300, 0)
	for i in 30:  # a dense, all-marked cluster: every detonation reaches several other marks
		var e := session.spawner.spawn_at(center + Vector2(randf_range(-60, 60), randf_range(-40, 40)), 0.0, crawler)
		e.health.max_health = 1.0e6
		e.health.current = 1.0e6
		enemies.append(e)
	await ticks(2)
	for e in enemies:
		radiance.hit(e, Radiance.Q)
	radiance.hit(enemies[0], Radiance.E)  # opposite ability: starts the chain
	await ticks(180)
	check(radiance.detonations > 1, "the chain spread (%d detonations)" % radiance.detonations)
	check(radiance.detonations <= enemies.size(), "each mark detonates at most once (%d)" % radiance.detonations)
	check(radiance.combos == 1, "one combo reported")
	var marked := enemies.filter(func(e: Enemy) -> bool: return e.radiance_left > 0.0).size()
	check(marked + radiance.detonations == enemies.size(), "detonations never leave new marks")
	var after := radiance.detonations
	await ticks(120)
	check(radiance.detonations == after, "the chain has ended")


func test_ultimate_restores_modifiers() -> void:
	var session := await _load()
	for id: StringName in [&"rapid_fire", &"multishot"]:
		session.apply_choice(id)
	var bolt := session.player.get_node(^"MagicBolt") as ProjectileWeapon
	var speed := session.stats.attack_speed
	var projectiles := session.stats.extra_projectiles
	var interval := bolt.effective_interval()
	session.ultimate.fill()
	check(session.ultimate.try_cast(), "ultimate casts when full")
	await ticks(2)
	check(session.stats.attack_speed > speed and session.stats.extra_projectiles > projectiles, "empowered while active")
	session.apply_choice(&"rapid_fire")  # an upgrade picked during the ultimate is kept afterwards
	var upgraded := 1.0 + 2.0 * float(Upgrades.PASSIVES[&"rapid_fire"]["value"])
	await ticks(roundi(session.ultimate.total_duration() * 60.0) + 10)
	check(not session.ultimate.is_active(), "ultimate ended")
	check_near(session.stats.attack_speed, upgraded, 0.001, "attack speed restored (with the new upgrade)")
	check(session.stats.extra_projectiles == projectiles, "projectiles restored")
	check(bolt.effective_interval() < interval, "bolt keeps the new upgrade only")
	check(bolt.attack_interval == 0.35, "base export untouched")
	check(session.ultimate.energy == 0.0, "energy spent")


func test_boss_arrival_death_and_restart() -> void:
	var session := await _load()
	var crawler: PackedScene = session.director.scenes["crawler"]
	for i in 6:
		session.spawner.spawn_at(session.player.global_position + Vector2(500, -200 + i * 70), 0.0, crawler)
	await ticks(2)
	var kills := session.kills
	session.director.start_boss()
	var boss := session.boss
	check(is_instance_valid(boss) and boss.is_spawning(), "boss emerging")
	check(session.spawner.active.filter(func(e: Enemy) -> bool: return e != boss and not e.fleeing).is_empty(), "everything else flees")
	session.grant_levels(1)
	await ticks(60 * 4)
	check(session.spawner.active.size() == 1, "fleeing enemies removed")
	check(session.kills == kills and session.xp_field.count() == 0, "no rewards from fleeing enemies")
	check(session.boss_engaged(), "boss engaged after emerging")
	check(session.progression.pending == 0 and not session.level_up.visible, "pending level-up resolved before the fight")
	session.grant_levels(1)
	await ticks(5)
	check(not session.level_up.visible and session.progression.pending == 1, "no level-up menu during the fight")
	boss.health.set_health(boss.health.max_health * 0.49)
	await ticks(60 * 3)
	check(int(boss.get(&"phase")) == 2, "phase 2 at 50%")
	boss.health.set_health(boss.health.max_health * 0.19)
	await ticks(60 * 3)
	check(int(boss.get(&"phase")) == 3, "enrage below 20%")
	boss.health.kill()
	await ticks(1)
	check(session.boss_defeated and Engine.time_scale < 1.0, "death slow motion")
	check(get_tree().get_nodes_in_group(&"enemy_shots").is_empty(), "boss attacks cleared")
	await get_tree().create_timer(3.5, true, false, true).timeout
	check(session.victory and not session.running, "victory")
	check(Engine.time_scale == 1.0, "normal speed restored")
	session.restart()
	await ticks(3)
	var fresh := get_tree().current_scene.get_node(^"CombatSession") as CombatSession
	check(not is_instance_valid(fresh.boss) and fresh.running and fresh.progression.level == 1, "fresh run")
	check(Engine.time_scale == 1.0 and not get_tree().paused, "time and pause reset")
