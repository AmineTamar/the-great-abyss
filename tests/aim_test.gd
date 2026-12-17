extends "res://tests/test_case.gd"
## M02.5: aim modes, cooldown across mode switches, manual direction persistence, dash independence and
## sticky automatic targeting, in an empty test world.

const PLAYER := preload("res://scenes/characters/lightkeeper.tscn")
const CRAWLER := preload("res://scenes/enemies/abyss_crawler.tscn")
const START := Vector2(500, 500)

var world: Node2D
var player: CharacterBody2D
var weapon: ProjectileWeapon


func before_each() -> void:
	world = Node2D.new()
	world.add_to_group(&"projectile_container")
	add_child(world)
	player = PLAYER.instantiate()
	player.position = START
	world.add_child(player)
	weapon = player.weapon
	await ticks(2)


func after_each() -> void:
	for action: StringName in [&"move_right", &"aim_right", &"aim_up"]:
		Input.action_release(action)
	world.free()


func test_toggle_keeps_cooldown() -> void:
	check(player.aim_mode == 0, "AUTO is the default")
	_crawler(START + Vector2(200, 0))
	var shots: Array[int] = []
	var frame := [0]
	weapon.fired.connect(func(_d: Vector2) -> void: shots.append(frame[0]))
	for i in 70:
		if i == 15:
			_press_c()
		await ticks(1)
		frame[0] += 1
	check(player.aim_mode == 1, "C switches to MANUAL")
	check(shots.size() >= 2 and shots[1] - shots[0] == roundi(weapon.attack_interval * 60.0),
		"next shot keeps the attack cadence after switching (%s)" % [shots])
	_press_c()
	await ticks(1)
	check(player.aim_mode == 0, "C switches back to AUTO")


func test_manual_direction_persists_and_fires_without_target() -> void:
	_press_c()
	Input.action_press(&"aim_right")
	await ticks(2)
	Input.action_release(&"aim_right")
	var fired := [0]
	weapon.fired.connect(func(_d: Vector2) -> void: fired[0] += 1)
	await ticks(60)
	check_vec(weapon.aim_direction, Vector2.RIGHT, 0.001, "manual direction persists after releasing the stick")
	check(fired[0] >= 2, "fires continuously without a target (%d)" % fired[0])


func test_dash_does_not_change_attack_direction() -> void:
	_press_c()
	Input.action_press(&"aim_up")
	await ticks(2)
	Input.action_release(&"aim_up")
	Input.action_press(&"move_right")
	player.request_dash()
	await ticks(1)
	while player.dash.is_active():
		check_vec(weapon.aim_direction, Vector2.UP, 0.001, "aim stays up while dashing right")
		await ticks(1)


func test_sticky_target_and_replacement() -> void:
	weapon.damage = 0.0  # keep everyone alive
	var a := _crawler(START + Vector2(180, 0))
	await ticks(8)
	check(weapon.target == a, "acquires the only enemy")
	var b := _crawler(START + Vector2(0, 170))  # ~6% closer: not enough to switch
	await ticks(14)
	check(weapon.target == a, "keeps the current target against a slightly closer enemy")
	b.global_position = START + Vector2(0, 140)  # 22% closer: switch
	await ticks(14)
	check(weapon.target == b, "switches to a clearly closer enemy")
	b.health.take_damage(100.0)
	await ticks(1)
	check(weapon.target == a, "dead target replaced on the next tick")
	var c := _crawler(START + Vector2(-260, 0))
	var wall := StaticBody2D.new()
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(20, 80)
	col.shape = shape
	col.position = START + Vector2(90, 0)
	wall.add_child(col)
	world.add_child(wall)
	await ticks(14)
	check(weapon.target == c, "blocked target replaced by a visible one")


## A target killed by a bolt is freed at the end of the frame; the next tick must pick a new one
## (not wait for the throttled search).
func test_target_killed_by_bolt_is_replaced_next_tick() -> void:
	weapon.damage = 20.0  # one-shot
	var a := _crawler(START + Vector2(120, 0))
	var b := _crawler(START + Vector2(-200, 0))
	var n := 0
	while is_instance_valid(a) and n < 60:
		await ticks(1)
		n += 1
	check(not is_instance_valid(a), "first target killed")
	await ticks(1)
	check(weapon.target == b and weapon.has_aim, "replaced on the next tick")


## The indicator's per-frame direction is the direction the weapon actually fires.
func test_indicator_direction_matches_attacks() -> void:
	var a := _crawler(START + Vector2(150, 80))
	var shots: Array[Vector2] = []
	weapon.fired.connect(func(d: Vector2) -> void: shots.append(d))
	await ticks(7)  # next target search (retarget_interval)
	var to_a := (a.global_position - START).normalized()
	check_vec(weapon.current_direction(), to_a, 0.001, "AUTO points at the target")
	check(shots.size() >= 1 and shots[0].distance_to(to_a) < 0.001, "and the shot went there (%s)" % [shots])
	_press_c()
	Input.action_press(&"aim_up")
	await ticks(1)
	check_vec(weapon.current_direction(), Vector2.UP, 0.001, "MANUAL points along the stick")


func _press_c() -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_C
	key.pressed = true
	Input.parse_input_event(key)
	var release := key.duplicate() as InputEventKey
	release.pressed = false
	Input.parse_input_event(release)


func _crawler(pos: Vector2) -> Enemy:
	var enemy := CRAWLER.instantiate() as Enemy
	world.add_child(enemy)
	enemy.global_position = pos
	return enemy
