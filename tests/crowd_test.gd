extends "res://tests/test_case.gd"
## M02.6: crowd separation (spatial hash vs all pairs), spacing around a target, speed cap and per-enemy
## speed variation, in an empty test world.

const CRAWLER := preload("res://scenes/enemies/abyss_crawler.tscn")

var world: Node2D
var anchor: Node2D  ## Stationary pursuit target.


func before_each() -> void:
	seed(20261216)
	world = Node2D.new()
	add_child(world)
	anchor = Node2D.new()
	anchor.position = Vector2(1000, 1000)
	world.add_child(anchor)
	await ticks(1)


func after_each() -> void:
	world.free()


func test_grid_separation_matches_all_pairs() -> void:
	var grid := CrowdGrid.new()
	grid.cell_size = 20.0  # smaller than the radius: queries must still reach every neighbour
	var agents: Array[Node2D] = []
	for i in 150:
		var a := Node2D.new()
		a.position = Vector2(randf_range(0, 300), randf_range(0, 300))
		world.add_child(a)
		agents.append(a)
	grid.rebuild(agents)
	var worst := 0.0
	for a in agents:
		var expected := Vector2.ZERO
		for b in agents:
			var d := a.position - b.position
			var dist := d.length()
			if b != a and dist < 34.0:
				var t := 1.0 - dist / 34.0
				expected += d / dist * (t + 3.0 * t * t * t)
		worst = maxf(worst, grid.separation(a, 34.0, 3.0).distance_to(expected))
	check(worst < 1e-3, "grid result equals the all-pairs result (max error %f)" % worst)


## 80 crawlers converge on a stationary target from two sides. They must ring it with visible spacing
## instead of stacking, never exceed their own speed, and settle without vibrating.
func test_crowd_spreads_without_overspeed_or_stacking() -> void:
	var crowd := CrowdGrid.new()
	var enemies: Array[Enemy] = []
	for i in 80:
		var e := CRAWLER.instantiate() as Enemy
		e.target = anchor
		e.crowd = crowd
		world.add_child(e)
		e.global_position = anchor.position + Vector2(350.0 * (1 if i % 2 else -1) + randf_range(-60, 60), randf_range(-60, 60))
		enemies.append(e)
	var overspeed := 0
	var prev := enemies.map(func(e: Enemy) -> Vector2: return e.global_position)
	var jitter := 0.0
	var prev_vel := enemies.map(func(e: Enemy) -> Vector2: return e.velocity)
	for tick in 300:
		crowd.rebuild(enemies)  # as the spawner does, before enemies move
		await ticks(1)
		for i in enemies.size():
			var e := enemies[i]
			if e.global_position.distance_to(prev[i]) > e.speed / 60.0 + 0.001:
				overspeed += 1
			prev[i] = e.global_position
			if tick >= 240:  # settled: velocity change per tick
				jitter += (e.velocity - prev_vel[i]).length() / e.speed
			prev_vel[i] = e.velocity
	var nn := 0.0
	var stacked := 0
	var on_target := 0
	for e in enemies:
		var best := INF
		for o in enemies:
			if o != e:
				best = minf(best, e.global_position.distance_to(o.global_position))
		nn += best
		stacked += 1 if best < 12.0 else 0
		on_target += 1 if e.global_position.distance_to(anchor.position) < 10.0 else 0
	nn /= enemies.size()
	jitter /= enemies.size() * 60.0
	print("        crowd: mean nearest neighbour %.1f px, stacked (<12 px) %d, on target %d, jitter %.4f, overspeed %d" %
		[nn, stacked, on_target, jitter, overspeed])
	check(overspeed == 0, "no enemy moves faster than its speed (%d ticks)" % overspeed)
	check(nn >= 20.0, "visible spacing in the crowd (mean nearest neighbour %.1f px)" % nn)
	check(stacked <= 2, "almost no stacked pairs (%d)" % stacked)
	check(on_target == 0, "no enemy piles onto the target's position (%d)" % on_target)
	check(jitter < 0.01, "settled crowd does not vibrate (mean velocity change %.4f × speed per tick)" % jitter)


func test_speed_variation_is_rolled_once_per_enemy() -> void:
	var speeds: Array[float] = []
	for i in 60:
		var e := CRAWLER.instantiate() as Enemy
		world.add_child(e)
		speeds.append(e.speed)
	await ticks(5)
	var lo: float = speeds.min()
	var hi: float = speeds.max()
	check(lo >= 175.0 * 0.95 - 0.001 and hi <= 175.0 * 1.05 + 0.001, "speeds within ±5%% (%.1f..%.1f)" % [lo, hi])
	check(hi - lo > 5.0, "speeds differ between enemies (%.1f..%.1f)" % [lo, hi])
	var e0 := world.get_child(1) as Enemy
	check_near(e0.speed, speeds[0], 0.0001, "speed stays fixed after spawning")
