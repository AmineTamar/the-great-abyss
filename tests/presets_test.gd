extends "res://tests/test_case.gd"
## M02.6: debug presets combine and restore the defaults in any order; F6 performance overlay toggles.
## Uses the real survival arena.

const ARENA := "res://scenes/environments/survival_arena.tscn"


func after_each() -> void:
	get_tree().paused = false
	get_tree().unload_current_scene()
	await ticks(2)


func test_presets_combine_and_restore_defaults() -> void:
	get_tree().change_scene_to_file(ARENA)
	await ticks(3)
	var session := get_tree().current_scene.get_node(^"CombatSession") as CombatSession
	var player := session.player
	var weapon: ProjectileWeapon = player.weapon
	var dash: Dash = player.dash
	var spawner := session.spawner
	weapon.damage = 0.0  # keep the test enemy alive
	var enemy := spawner.spawn_at(player.global_position + Vector2(400, 0), 0.0)
	var enemy_speed := enemy.speed
	_press(KEY_F4)
	await ticks(1)
	check_near(player.speed, 430.0, 0.001, "F4 player speed")
	check(dash.distance == 260.0 and dash.duration == 0.2, "F4 dash")
	check_near(weapon.projectile_speed, 1700.0, 0.001, "F4 bolt speed")
	check_near(enemy.speed, enemy_speed * 1.23, 0.01, "F4 rescales enemies in play")
	check_near(spawner.enemy_speed(), 175.0 * 1.23, 0.01, "F4 enemy base speed")
	for key in [KEY_F1, KEY_F2, KEY_F3]:
		_press(key)
	await ticks(1)
	check(weapon.projectile_count == 3 and is_equal_approx(weapon.attack_interval, 0.15), "F1 + F2 with F4")
	check(spawner.max_active == 250 and spawner.rate_multiplier == 3.0, "F3 with F4")
	_press(KEY_F4)  # off while the others stay on
	await ticks(1)
	check_near(player.speed, 350.0, 0.001, "F4 off restores walk speed")
	check(dash.distance == 230.0 and is_equal_approx(dash.duration, 0.18), "F4 off restores the dash")
	check_near(weapon.projectile_speed, 1400.0, 0.001, "F4 off restores bolt speed")
	check_near(enemy.speed, enemy_speed, 0.01, "F4 off restores enemy speed")
	check(weapon.projectile_count == 3 and is_equal_approx(weapon.attack_interval, 0.15), "F1 + F2 still on")
	for key in [KEY_F2, KEY_F1, KEY_F3]:
		_press(key)
	await ticks(1)
	check(weapon.projectile_count == 1 and weapon.spread_degrees == 12.0, "F1 off restores the single bolt")
	check(is_equal_approx(weapon.attack_interval, 0.35), "F2 off restores the attack interval")
	check(spawner.max_active == 100 and spawner.rate_multiplier == 1.0, "F3 off restores density")
	var overlay := session.get_node(^"HUD/Hud/PerfOverlay")
	check(not overlay.shown, "performance overlay off by default")
	_press(KEY_F6)
	await ticks(20)
	check(overlay.shown and not overlay._lines.is_empty(), "F6 shows the performance overlay")


func _press(key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	Input.parse_input_event(event)
	var release := event.duplicate() as InputEventKey
	release.pressed = false
	Input.parse_input_event(release)
