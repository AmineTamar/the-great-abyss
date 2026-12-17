extends "res://tests/test_case.gd"
## M02: full combat session in the real test arena (restart, and a simulated run with stats).

const ARENA := "res://scenes/environments/test_arena.tscn"


func after_each() -> void:
	for action: StringName in [&"move_up", &"move_down", &"move_left", &"move_right"]:
		Input.action_release(action)
	get_tree().paused = false
	get_tree().unload_current_scene()
	await ticks(2)


func test_restart_resets_session() -> void:
	var session := await _load_arena()
	await ticks(240)
	check(session.spawner.active.size() > 0, "enemies spawned in 4 s")
	var health: Health = session.player.health
	while not health.is_dead():
		health.take_damage(1000.0)
		await ticks(1)
	await ticks(1)
	check(get_tree().paused, "tree paused on death")
	check(session.game_over_screen.visible, "game over shown")
	var t := session.elapsed
	await ticks(30)
	check(session.elapsed == t, "timer stopped")
	var old_arena := get_tree().current_scene
	session.restart()
	await ticks(3)
	var fresh := get_tree().current_scene.get_node(^"CombatSession") as CombatSession
	check(get_tree().current_scene != old_arena, "scene reloaded")
	check(not get_tree().paused, "unpaused")
	check(fresh.kills == 0 and fresh.elapsed < 0.2 and fresh.spawner.active.is_empty(), "fresh counters")
	check(fresh.player.health.current == 100.0, "full health")
	check(not fresh.game_over_screen.visible, "game over hidden")


## Kites in a square for 90 s, then stands still until death (max 150 s). Prints stats.
func test_combat_simulation() -> void:
	var session := await _load_arena()
	var player := session.player
	var space := player.get_world_2d().direct_space_state
	var route: Array[StringName] = [&"move_right", &"move_down", &"move_left", &"move_up"]
	var max_active := 0
	var stuck := 0
	var samples := {}
	var tick_ms: Array[float] = []
	var last := Time.get_ticks_usec()
	for tick in 150 * 60:
		if tick < 90 * 60 and tick % 120 == 0:
			for a in route:
				Input.action_release(a)
			Input.action_press(route[(tick / 120) % 4])
		elif tick == 90 * 60:
			for a in route:
				Input.action_release(a)
		await ticks(1)
		var now := Time.get_ticks_usec()
		tick_ms.append((now - last) / 1000.0)
		last = now
		if not session.running:
			break
		max_active = maxi(max_active, session.spawner.active.size())
		if tick % 120 == 0 and tick < 90 * 60:  # stuck: moved < 8 px in 2 s while far from the player
			var next := {}
			for e in session.spawner.active:
				if e.is_spawning():
					continue
				var id := e.get_instance_id()
				if samples.has(id) and e.global_position.distance_to(samples[id]) < 8.0 \
						and e.global_position.distance_to(player.global_position) > 80.0:
					stuck += 1
				next[id] = e.global_position
			samples = next
	var inside := 0
	var query := PhysicsShapeQueryParameters2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 6.0
	query.shape = circle
	query.collision_mask = 1
	for e in session.spawner.active:
		query.transform = Transform2D(0.0, e.global_position)
		if not space.intersect_shape(query, 1).is_empty():
			inside += 1
	tick_ms.sort()
	var avg := 0.0
	for ms in tick_ms:
		avg += ms
	avg /= tick_ms.size()
	var t0 := Time.get_ticks_usec()
	for i in 10:
		session.flow._rebuild(session.flow._target_cell)
	var rebuild_ms := (Time.get_ticks_usec() - t0) / 10000.0
	print("        sim: survived %.1f s, kills %d, max active %d, stuck samples %d, enemies inside walls %d" %
		[session.elapsed, session.kills, max_active, stuck, inside])
	print("        sim: tick avg %.2f ms, p99 %.2f ms, max %.2f ms; flow rebuild %.2f ms" %
		[avg, tick_ms[int(tick_ms.size() * 0.99)], tick_ms[-1], rebuild_ms])
	check(session.kills > 0, "enemies killed")
	check(not session.running, "idle player eventually dies")
	check(inside == 0, "no enemy inside geometry")


## Level-ups resolve instantly (first choice), so the unattended run never waits in the level-up menu.
func _load_arena() -> CombatSession:
	get_tree().change_scene_to_file(ARENA)
	await ticks(3)
	var session := get_tree().current_scene.get_node(^"CombatSession") as CombatSession
	session.auto_pick_upgrades = true
	return session
