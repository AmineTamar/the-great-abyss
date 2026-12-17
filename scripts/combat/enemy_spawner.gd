class_name EnemySpawner
extends Node
## Spawns enemies around a target at an escalating rate, up to `max_active`. Positions come from the
## FlowField (walkable and connected to the target) at least `min_spawn_distance` away. Off-screen spots
## are preferred; when none is found, the farthest visible spot is used with a spawn warning.
## Also owns the CrowdGrid used for enemy separation. With `auto_spawn` off (a WaveDirector drives it), it only
## spawns on request: any enemy scene, optional elites, groups and rings.

signal enemy_killed(enemy: Enemy)

const HealthBar := preload("res://scripts/visuals/overhead_health_bar.gd")

@export var enemy_scene: PackedScene
@export var container: Node2D  ## Parent for spawned enemies (should be Y-sorted).
@export var flow: FlowField
@export var rate_steps := PackedVector2Array([
	Vector2(0, 0.75), Vector2(30, 1.25), Vector2(60, 2.0), Vector2(90, 3.0), Vector2(120, 4.0)])  ## (from second, enemies per second)
@export var max_active := 100
@export var min_spawn_distance := 320.0
@export var offscreen_margin := 40.0  ## Extra distance beyond the camera view that counts as visible.
@export_range(0.0, 3.0, 0.05, "suffix:s") var spawn_warning := 0.8  ## Telegraph for visible spawns.
@export var placement_attempts := 16
@export var max_spawn_distance := 1300.0  ## Off-screen spawns farther than this are skipped (keeps pressure close).
@export var rate_multiplier := 1.0  ## Scales every rate step (debug/density).
@export var enemy_speed_scale := 1.0  ## Applied to each enemy's speed at spawn.
@export var auto_spawn := true  ## Use the built-in rate steps (off when a WaveDirector spawns).

var health_scale := 1.0  ## Multiplies spawned enemies' health (set by the director).

var target: Node2D
var running := true
var elapsed := 0.0
var active: Array[Enemy] = []
var crowd := CrowdGrid.new()
var _enemy_base_speed := -1.0
var _pending := 0.0


func _physics_process(delta: float) -> void:
	crowd.rebuild(active)
	if not running or not auto_spawn or target == null or not flow.is_ready():
		return
	elapsed += delta
	_pending += current_rate() * rate_multiplier * delta
	while _pending >= 1.0:
		_pending -= 1.0
		if active.size() < max_active:
			spawn_one()


func current_rate() -> float:
	var rate := 0.0
	for step in rate_steps:
		if elapsed >= step.x:
			rate = step.y
	return rate


func stop() -> void:
	running = false


## Base speed of newly spawned enemies (scene value × `enemy_speed_scale`, before per-enemy variation).
func enemy_speed() -> float:
	if _enemy_base_speed < 0.0:
		var probe := enemy_scene.instantiate() as Enemy
		_enemy_base_speed = probe.speed
		probe.free()
	return _enemy_base_speed * enemy_speed_scale


## Changes `enemy_speed_scale` and rescales enemies already in play to match.
func set_enemy_speed_scale(scale: float) -> void:
	for enemy in active:
		enemy.speed *= scale / enemy_speed_scale
	enemy_speed_scale = scale


## Places one enemy. Returns it, or null when no valid position was found this time.
## Alternates samples on a ring just outside the camera view with random reachable points; the first
## off-screen point within `max_spawn_distance` wins, otherwise the farthest visible one gets a warning.
func spawn_one(scene: PackedScene = null, elite := false) -> Enemy:
	var view := _view_rect().grow(offscreen_margin)
	var origin := target.global_position
	var ring_min := maxf(min_spawn_distance, view.size.length() / 2.0)
	var fallback := Vector2.INF
	var fallback_dist := 0.0
	for i in placement_attempts:
		var p: Vector2
		if i % 2 == 0:
			p = origin + Vector2.RIGHT.rotated(randf() * TAU) * randf_range(ring_min, maxf(ring_min, max_spawn_distance))
			if not flow.is_reachable(p):
				continue
		else:
			p = flow.random_reachable_point()
			if p == Vector2.INF:
				continue
		var d := p.distance_to(origin)
		if d < min_spawn_distance:
			continue
		if not view.has_point(p):
			if d <= max_spawn_distance:
				return spawn_at(p, 0.0, scene, elite)
			continue
		if d > fallback_dist:
			fallback = p
			fallback_dist = d
	return spawn_at(fallback, spawn_warning, scene, elite) if fallback != Vector2.INF else null


## Distance from the target at which spawns are out of view.
func ring_distance() -> float:
	return maxf(min_spawn_distance, _view_rect().grow(offscreen_margin).size.length() / 2.0)


## A reachable point just outside the view, roughly in direction `dir` from the target, or Vector2.INF.
func offscreen_point(dir: Vector2) -> Vector2:
	var view := _view_rect().grow(offscreen_margin)
	var origin := target.global_position
	var ring_min := maxf(min_spawn_distance, view.size.length() / 2.0)
	for i in placement_attempts:
		var p := origin + dir.rotated(randf_range(-0.5, 0.5)).normalized() * (ring_min + randf_range(20.0, 160.0))
		if flow.is_reachable(p) and not view.has_point(p):
			return p
	return Vector2.INF


## Spawns up to `count` enemies clustered around `center` (reachable spots only). Returns how many.
func spawn_group(scene: PackedScene, count: int, center: Vector2, spread := 70.0) -> int:
	var made := 0
	for i in count * 2:
		if made >= count:
			break
		var p := center + Vector2.RIGHT.rotated(randf() * TAU) * randf_range(0.0, spread)
		if flow.is_reachable(p):
			spawn_at(p, 0.0, scene)
			made += 1
	return made


func spawn_at(pos: Vector2, warning: float, scene: PackedScene = null, elite := false) -> Enemy:
	var enemy := (scene if scene else enemy_scene).instantiate() as Enemy
	enemy.speed *= enemy_speed_scale
	(enemy.get_node(^"Health") as Health).max_health *= health_scale
	if elite:
		enemy.make_elite()
		var bar := HealthBar.new()
		bar.health = enemy.get_node(^"Health") as Health
		bar.offset_y = -float(enemy.get_node(^"Visual").get(&"height")) * 1.3 - 16.0
		bar.size = Vector2(54, 7)
		bar.fill_color = Color(1.0, 0.75, 0.2)
		enemy.add_child(bar)
	enemy.spawn_warning_left = warning
	enemy.target = target
	enemy.target_health = target.get_node_or_null(^"Health") as Health
	enemy.flow = flow
	enemy.crowd = crowd
	enemy.killed.connect(_on_enemy_killed)
	container.add_child(enemy)
	enemy.global_position = pos
	active.append(enemy)
	return enemy


func _on_enemy_killed(enemy: Enemy) -> void:
	active.erase(enemy)
	enemy_killed.emit(enemy)


func _view_rect() -> Rect2:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return Rect2()
	var size := get_viewport().get_visible_rect().size / cam.zoom
	return Rect2(cam.get_screen_center_position() - size / 2.0, size)
