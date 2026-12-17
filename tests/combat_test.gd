extends "res://tests/test_case.gd"
## M02: health, contact damage, dash invulnerability, projectiles and targeting in an empty test world.

const PLAYER := preload("res://scenes/characters/lightkeeper.tscn")
const CRAWLER := preload("res://scenes/enemies/abyss_crawler.tscn")
const START := Vector2(500, 500)

var world: Node2D
var player: CharacterBody2D
var health: Health
var weapon: ProjectileWeapon


func before_each() -> void:
	world = Node2D.new()
	world.add_to_group(&"projectile_container")
	add_child(world)
	player = PLAYER.instantiate()
	player.position = START
	world.add_child(player)
	health = player.health
	weapon = player.weapon
	await ticks(2)


func after_each() -> void:
	for action: StringName in [&"move_right", &"aim_right"]:
		Input.action_release(action)
	world.free()


func test_accepted_defaults() -> void:
	check_near(weapon.attack_interval, 0.35, 0.0001, "attack interval")
	check_near(weapon.projectile_speed, 1400.0, 0.001, "projectile speed")
	check_near(weapon.attack_range, 600.0, 0.001, "attack range")
	check_near(weapon.damage, 10.0, 0.001, "bolt damage")
	var crawler := CRAWLER.instantiate() as Enemy
	check_near(crawler.speed, 175.0, 0.001, "crawler base speed")
	check_near(crawler.speed_variation, 0.05, 0.0001, "crawler speed variation")
	crawler.free()


func test_health_grace_immunity_and_single_death() -> void:
	var h := Health.new()
	h.max_health = 30.0
	h.invulnerability_time = 0.6
	world.add_child(h)
	var deaths := [0]
	h.died.connect(func() -> void: deaths[0] += 1)
	check(h.take_damage(10.0), "first hit lands")
	check(not h.take_damage(10.0), "second hit in the same tick is blocked")
	await ticks(35)  # 0.58 s
	check(not h.take_damage(10.0), "still invulnerable at 0.58 s")
	await ticks(2)  # 0.62 s
	check(h.take_damage(10.0), "hit lands after 0.6 s")
	h.immune = true
	await ticks(40)
	check(not h.take_damage(10.0), "external immunity blocks damage")
	h.immune = false
	check(h.take_damage(10.0) and h.is_dead() and h.current == 0.0, "lethal hit")
	check(not h.take_damage(10.0), "no damage after death")
	check(deaths[0] == 1, "died emitted once (%d)" % deaths[0])


func test_two_enemies_touching_on_same_tick_hit_once() -> void:
	_crawler(START + Vector2(10, 0), true)
	_crawler(START + Vector2(-10, 0), true)
	await ticks(1)
	check_near(health.current, 90.0, 0.001, "HP after simultaneous contact")
	await ticks(36)
	check_near(health.current, 80.0, 0.001, "HP after the grace period")


func test_dash_is_invulnerable_and_passes_through_enemies() -> void:
	_crawler(START + Vector2(40, 0), true)
	Input.action_press(&"move_right")
	player.request_dash()
	await ticks(1)
	while player.dash.is_active():
		await ticks(1)
	check_near(player.position.x - START.x, player.dash.distance, 1.0, "dash distance through an enemy")
	check_near(health.current, 100.0, 0.001, "no damage while dashing")
	check(not health.immune, "dash immunity ends with the dash")


func test_auto_fire_kills_enemy_once_and_holds_without_target() -> void:
	var enemy := _crawler(START + Vector2(200, 0))
	var fired := [0]
	var killed := [0]
	weapon.fired.connect(func(_d: Vector2) -> void: fired[0] += 1)
	enemy.killed.connect(func(_e: Enemy) -> void: killed[0] += 1)
	await ticks(15)  # first bolt lands; the second leaves after attack_interval
	check_near(enemy.health.current, 10.0, 0.001, "one bolt = 10 damage")
	await ticks(75)
	check(killed[0] == 1, "killed once (%d)" % killed[0])
	check(not is_instance_valid(enemy), "enemy removed")
	check(fired[0] == 2, "no firing without a target (%d shots)" % fired[0])


func test_projectile_without_pierce_hits_only_first_enemy() -> void:
	weapon.attack_interval = 10.0
	var near := _crawler(START + Vector2(150, 0))
	var far := _crawler(START + Vector2(190, 0))
	await ticks(40)
	check_near(near.health.current, 10.0, 0.001, "first enemy hit")
	check_near(far.health.current, 20.0, 0.001, "second enemy untouched")


func test_targeting_avoids_walls_and_manual_aim_fires_anyway() -> void:
	await _add_wall(Rect2(560, 440, 20, 120))
	var hidden := _crawler(Vector2(620, 500))
	var visible := _crawler(Vector2(500, 300))
	var fired := [0]
	weapon.fired.connect(func(_d: Vector2) -> void: fired[0] += 1)
	await ticks(7)  # searches run every retarget_interval (0.1 s)
	check(weapon.target == visible, "targets the enemy with a clear line")
	await ticks(12)  # first bolt only (the second would kill it)
	check_near(visible.health.current, 10.0, 0.001, "visible enemy hit")
	visible.free()
	var shots: int = fired[0]
	await ticks(60)
	check(fired[0] == shots, "holds fire when only an obstructed enemy is in range")
	Input.action_press(&"aim_right")
	await ticks(40)
	check(fired[0] > shots, "manual aim fires without a target")
	check_near(hidden.health.current, 20.0, 0.001, "wall stops the bolts")
	for node in world.get_children():
		check(not (node is Projectile and node.global_position.x > 560.0), "no bolt past the wall")


func _crawler(pos: Vector2, chase := false) -> Enemy:
	var enemy := CRAWLER.instantiate() as Enemy
	if chase:
		enemy.target = player
		enemy.target_health = health
	world.add_child(enemy)
	enemy.global_position = pos
	return enemy


func _add_wall(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	col.shape = shape
	col.position = rect.get_center()
	body.add_child(col)
	world.add_child(body)
	await ticks(2)
