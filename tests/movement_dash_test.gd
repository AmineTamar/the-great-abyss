extends "res://tests/test_case.gd"
## M01: Lightkeeper movement and directional dash, in an empty test world (no arena dependency).

const PLAYER := preload("res://scenes/characters/lightkeeper.tscn")
const START := Vector2(500, 500)
const ACTIONS: Array[StringName] = [&"move_up", &"move_down", &"move_left", &"move_right", &"dash"]

var world: Node2D
var player: CharacterBody2D
var dash: Dash
var starts := 0
var last_blocked := false


func before_each() -> void:
	world = Node2D.new()
	add_child(world)
	player = PLAYER.instantiate()
	player.position = START
	world.add_child(player)
	dash = player.dash
	starts = 0
	dash.started.connect(func(_dir: Vector2) -> void: starts += 1)
	dash.ended.connect(func(blocked: bool) -> void: last_blocked = blocked)
	await ticks(2)


func after_each() -> void:
	for action in ACTIONS:
		Input.action_release(action)
	world.free()


# --- Accepted defaults (M02.6) ---------------------------------------------------------------------

func test_accepted_defaults() -> void:
	check_near(player.speed, 350.0, 0.001, "walk speed")
	check_near(dash.distance, 230.0, 0.001, "dash distance")
	check_near(dash.duration, 0.18, 0.0001, "dash duration")
	check_near(dash.cooldown, 1.8, 0.0001, "dash cooldown")


# --- Walking -------------------------------------------------------------------------------------

func test_walk_speed_horizontal() -> void:
	Input.action_press(&"move_right")
	var p0 := player.position
	await ticks(1)
	check_vec(player.velocity, Vector2(player.speed, 0), 0.001, "velocity on first tick (instant start)")
	await ticks(59)
	check_vec(player.position - p0, Vector2(player.speed, 0), 0.01, "1 s walking right")
	Input.action_release(&"move_right")
	await ticks(1)
	check(player.velocity == Vector2.ZERO, "instant stop on release")


func test_walk_speed_vertical() -> void:
	Input.action_press(&"move_down")
	var p0 := player.position
	await ticks(60)
	check_vec(player.position - p0, Vector2(0, player.speed), 0.01, "1 s walking down")


func test_walk_diagonal_normalized() -> void:
	Input.action_press(&"move_right")
	Input.action_press(&"move_down")
	var p0 := player.position
	await ticks(60)
	var d := player.position - p0
	check_near(d.length(), player.speed, 0.01, "diagonal distance in 1 s")
	check_near(d.x, d.y, 0.01, "diagonal is 45°")


func test_analog_stick_dead_zone() -> void:
	Input.action_press(&"move_right", 0.2)  # inside the 0.22 dead zone
	await ticks(1)
	check(player.velocity == Vector2.ZERO, "stick inside dead zone does not move")
	Input.action_press(&"move_right", 0.5)
	await ticks(1)
	check_near(player.velocity.x, player.speed * inverse_lerp(0.22, 1.0, 0.5), 0.01, "half stick, rescaled past dead zone")


# --- Dash distance and direction -----------------------------------------------------------------

func test_dash_distance_horizontal_and_diagonal_60_and_120_ticks() -> void:
	for rate: int in [60, 120]:
		for dir: Vector2 in [Vector2.RIGHT, Vector2(1, 1).normalized(), Vector2.UP]:
			await _set_tick_rate(rate)
			_hold(dir)
			var p0 := player.position
			player.request_dash()
			var dash_ticks: int = await _until_dash_ends()
			var label := "%d Hz dash %s" % [rate, dir]
			check_vec(player.position - p0, dir * dash.distance, 1.0, label)
			check(dash_ticks == ceili(dash.duration * rate - 0.001), "%s took %d ticks" % [label, dash_ticks])
			_release_moves()
			await ticks(roundi(dash.cooldown * rate) + 1)


func test_dash_default_direction_is_down() -> void:
	var p0 := player.position
	player.request_dash()
	await _until_dash_ends()
	check_vec(player.position - p0, Vector2(0, dash.distance), 1.0, "idle dash before any movement")


func test_stationary_dash_uses_last_direction() -> void:
	Input.action_press(&"move_left")
	await ticks(10)
	Input.action_release(&"move_left")
	await ticks(5)
	var p0 := player.position
	player.request_dash()
	await _until_dash_ends()
	check_vec(player.position - p0, Vector2(-dash.distance, 0), 1.0, "idle dash after walking left")


func test_direction_locked_during_dash() -> void:
	Input.action_press(&"move_right")
	var p0 := player.position
	player.request_dash()
	await ticks(3)
	Input.action_release(&"move_right")
	Input.action_press(&"move_up")
	while dash.is_active():
		check(player.facing == Vector2.RIGHT, "facing stays on the dash direction")
		await ticks(1)
	check_vec(player.position - p0, Vector2(dash.distance, 0), 1.0, "input change mid-dash ignored")


func test_movement_resumes_immediately_after_dash() -> void:
	Input.action_press(&"move_right")
	player.request_dash()
	await _until_dash_ends()
	Input.action_release(&"move_right")
	Input.action_press(&"move_up")
	var p1 := player.position
	await ticks(1)
	check_vec(player.velocity, Vector2(0, -player.speed), 0.001, "full walk speed on the first tick after the dash")
	check_vec(player.position - p1, Vector2(0, -player.speed / 60.0), 0.001, "walk displacement on that tick")
	check(player.facing == Vector2.UP, "facing follows movement again")


# --- Cooldown and input edges --------------------------------------------------------------------

func test_cooldown_enforced_from_activation() -> void:
	player.request_dash()
	await ticks(102)  # 1.7 s after activation
	player.request_dash()
	await ticks(1)
	check(starts == 1, "dash rejected at 1.7 s (starts = %d)" % starts)
	await ticks(5)  # 1.8 s after activation
	player.request_dash()
	await ticks(1)
	check(starts == 2, "dash accepted at 1.8 s (starts = %d)" % starts)


func test_holding_dash_does_not_repeat() -> void:
	Input.parse_input_event(_space(false))
	for i in 150:  # 2.5 s of key repeat, longer than the cooldown
		await ticks(1)
		Input.parse_input_event(_space(true))
	check(starts == 1, "one dash while held (starts = %d)" % starts)
	var release := _space(false)
	release.pressed = false
	Input.parse_input_event(release)
	await ticks(1)
	Input.parse_input_event(_space(false))
	await ticks(2)
	check(starts == 2, "a new press after release dashes again (starts = %d)" % starts)


func test_input_bindings_stick_and_south_button() -> void:
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_LEFT_X
	stick.axis_value = -1.0
	Input.parse_input_event(stick)
	await ticks(2)
	check_vec(player.move_input, Vector2.LEFT, 0.001, "left stick full left")
	stick.axis_value = 0.0
	Input.parse_input_event(stick)
	var button := InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_A
	button.pressed = true
	Input.parse_input_event(button)
	await ticks(2)
	check(starts == 1, "south button dashes")
	button.pressed = false
	Input.parse_input_event(button)


# --- Collision -----------------------------------------------------------------------------------

func test_dash_stops_at_wall_and_consumes_cooldown() -> void:
	await _add_wall(Rect2(550, 400, 40, 200))  # feet edge starts 43 px from the wall
	Input.action_press(&"move_right")
	player.request_dash()
	var dash_ticks: int = await _until_dash_ends()
	check(last_blocked, "dash reports blocked")
	var expected := ceili(43.0 / (dash.distance / dash.duration / 60.0))  # first tick whose step reaches the wall
	check(dash_ticks == expected, "stopped on the colliding tick (%d ticks, expected %d)" % [dash_ticks, expected])
	check(player.position.x <= 543.0 and player.position.x > 542.0, "rests against the wall (x = %.3f)" % player.position.x)
	check(dash.cooldown_left() > 1.6, "blocked dash still on cooldown")


func test_fast_dash_does_not_tunnel_thin_wall() -> void:
	var body := StaticBody2D.new()
	var col := CollisionShape2D.new()
	var seg := SegmentShape2D.new()
	seg.a = Vector2(530, 400)
	seg.b = Vector2(530, 600)
	col.shape = seg
	body.add_child(col)
	world.add_child(body)
	await ticks(2)
	dash.distance = 400.0  # ~37 px per tick, far more than the 14 px feet
	Input.action_press(&"move_right")
	player.request_dash()
	await _until_dash_ends()
	check(player.position.x < 530.0 - 6.0, "stayed in front of a zero-thickness wall (x = %.3f)" % player.position.x)


func test_dash_along_wall_is_not_blocked() -> void:
	await _add_wall(Rect2(300, 520, 600, 40))
	Input.action_press(&"move_down")
	await ticks(10)  # now resting on the wall
	Input.action_release(&"move_down")
	Input.action_press(&"move_right")
	var p0 := player.position
	player.request_dash()
	await _until_dash_ends()
	check(not last_blocked, "grazing a wall does not stop the dash")
	check_vec(player.position - p0, Vector2(dash.distance, 0), 1.0, "full dash along the wall")


# --- Helpers -------------------------------------------------------------------------------------

## Waits for the requested dash to finish. Returns the number of ticks it was active.
func _until_dash_ends() -> int:
	await ticks(1)
	var n := 1
	while dash.is_active() and n < 600:
		await ticks(1)
		n += 1
	return n


func _set_tick_rate(rate: int) -> void:
	Engine.physics_ticks_per_second = rate
	await ticks(2)
	check_near(get_physics_process_delta_time(), 1.0 / rate, 1e-9, "physics delta at %d Hz" % rate)


func _hold(dir: Vector2) -> void:
	if dir.x > 0.0: Input.action_press(&"move_right")
	if dir.x < 0.0: Input.action_press(&"move_left")
	if dir.y > 0.0: Input.action_press(&"move_down")
	if dir.y < 0.0: Input.action_press(&"move_up")


func _release_moves() -> void:
	for action in ACTIONS:
		Input.action_release(action)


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


func _space(echo: bool) -> InputEventKey:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_SPACE
	key.pressed = true
	key.echo = echo
	return key
