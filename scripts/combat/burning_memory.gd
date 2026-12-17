class_name BurningMemory
extends Node2D
## E (reworked Lantern Recall): records the Lightkeeper's path over the last `record_time` seconds (a faint
## trail). On cast it ignites the whole path: an explosion around the player, immediate damage along the trail
## (each enemy once, however many segments overlap it), and burning ground that keeps damaging for
## `burn_time`. Applies or detonates Radiance. Enemies chasing you walk into the flames; dash through a crowd
## first for the best trail. The node is top-level so the trail stays in world space.

signal cast

@export var damage := 40.0  ## Immediate damage along the trail.
@export var burst_damage := 50.0  ## Explosion around the player.
@export var burst_radius := 150.0
@export_range(0.5, 30.0, 0.5, "suffix:s") var cooldown := 8.0
@export_range(0.5, 5.0, 0.1, "suffix:s") var record_time := 2.5
@export_range(0.01, 0.2, 0.01, "suffix:s") var sample_interval := 0.05
@export var trail_radius := 72.0  ## Ground-plane distance from the path that is hit.
@export_range(0.5, 10.0, 0.5, "suffix:s") var burn_time := 3.0
@export var burn_damage := 9.0  ## Per tick.
@export_range(0.1, 1.0, 0.05, "suffix:s") var burn_tick := 0.4
@export var energy_per_hit := 0.4
@export var energy_cap := 5.0
@export var boss_energy := 3.0
@export var trail_color := Color(1.0, 0.85, 0.45)

var stats: RunStats
var damage_dealt := 0.0
var casts := 0
var _points := PackedVector2Array()  ## Recorded path, oldest first.
var _times := PackedFloat32Array()
var _time := 0.0
var _sample_left := 0.0
var _cooldown := 0.0

@onready var _owner: Node2D = get_parent()
@onready var _radiance := get_parent().get_node_or_null(^"Radiance") as Radiance
@onready var _ultimate := get_parent().get_node_or_null(^"DawnAscension") as DawnAscension


func _ready() -> void:
	top_level = true
	global_position = Vector2.ZERO
	z_index = -1


func cooldown_left() -> float:
	return _cooldown


func is_ready() -> bool:
	return _cooldown <= 0.0


func reset_cooldown() -> void:
	_cooldown = 0.0


func _physics_process(delta: float) -> void:
	_time += delta
	_cooldown = maxf(_cooldown - delta, 0.0)
	_sample_left -= delta
	if _sample_left <= 0.0:
		_sample_left = sample_interval
		var p := _owner.global_position
		if _points.is_empty() or _points[_points.size() - 1].distance_squared_to(p) > 4.0:
			_points.append(p)
			_times.append(_time)
	while not _times.is_empty() and _time - _times[0] > record_time:
		_points.remove_at(0)
		_times.remove_at(0)


func _process(_delta: float) -> void:
	queue_redraw()


## Casts if ready. Returns true on success.
func try_cast() -> bool:
	if _cooldown > 0.0:
		return false
	_cooldown = cooldown
	casts += 1
	var area := stats.area_mult if stats else 1.0
	var power := stats.damage_mult if stats else 1.0
	var crit := stats.crit_chance if stats else 0.0
	var reach := trail_radius * area
	var burst_r := burst_radius * area
	var at := _owner.global_position
	var path := _points.duplicate()
	path.append(at)
	var energy := 0.0
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		var p := enemy.global_position
		var in_burst := Hit.ground_distance(at, p) <= burst_r + enemy.body_radius
		if not in_burst and BurnZone.path_distance(path, p) > reach + enemy.body_radius:
			continue
		Hit.deal(enemy.health, (burst_damage if in_burst else damage) * power, crit, self, Hit.ABILITY)
		energy += boss_energy if enemy.is_boss else energy_per_hit
		if _radiance:
			_radiance.hit(enemy, Radiance.E)
	if _ultimate:
		_ultimate.add_energy(minf(energy, energy_cap + boss_energy))
	var world := Hit.world(get_tree())
	var zone := BurnZone.new()
	zone.points = path
	zone.radius = reach
	zone.duration = burn_time + (stats.e_extra_duration if stats else 0.0)
	zone.tick = burn_tick
	zone.damage = burn_damage * power * (stats.e_burn_mult if stats else 1.0)
	zone.crit_chance = crit
	zone.source = self
	world.add_child(zone)
	zone.global_position = Vector2.ZERO
	BurstFx.spawn(world, at, {"color": Color(1.0, 0.5, 0.12), "core_color": Color(1.0, 0.9, 0.5), "radius": burst_r,
		"lifetime": 0.55, "rings": 2, "fill": 0.45, "sparks": 16, "embers": 14, "height": 30.0})
	for i in range(0, path.size(), 6):  # flashes along the ignited path
		BurstFx.spawn(world, path[i], {"color": Color(1.0, 0.6, 0.2), "radius": reach * 0.8, "lifetime": 0.35,
			"rings": 1, "fill": 0.3, "sparks": 3, "embers": 2})
	Feedback.shake(get_tree(), 0.35)
	Sfx.play(get_tree(), &"fire")
	_points.clear()
	_times.clear()
	cast.emit()
	return true


func _draw() -> void:
	var n := _points.size()
	if n < 2:
		return
	for i in n - 1:  # subtle recorded trail, brighter toward the player; brighter still when ready
		var a := (0.06 + 0.2 * float(i) / n) * (1.6 if _cooldown <= 0.0 else 1.0)
		draw_line(_points[i], _points[i + 1], Color(trail_color, a), 7.0)
