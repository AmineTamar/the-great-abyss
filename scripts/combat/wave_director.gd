class_name WaveDirector
extends Node
## Five-minute survival sequence (P01). Drives the EnemySpawner from the `waves` table: spawn rate, crowd cap,
## enemy mix, periodic elites, directional groups and pressure rings (which leave an escape gap). Enemy health
## grows with time. At `boss_time` (after a warning) it starts the boss encounter and stops all regular
## spawning for the rest of the run.
## Every value is experimental; edit the table in the Inspector or here.

signal announced(text: String)
signal boss_spawned(boss: Enemy)

@export var scenes := {
	"crawler": preload("res://scenes/enemies/abyss_crawler.tscn"),
	"skitter": preload("res://scenes/enemies/skitter.tscn"),
	"brute": preload("res://scenes/enemies/brute.tscn"),
	"spitter": preload("res://scenes/enemies/spitter.tscn"),
	"charger": preload("res://scenes/enemies/charger.tscn"),
	"exploder": preload("res://scenes/enemies/exploder.tscn"),
}
@export var boss_scene: PackedScene = preload("res://scenes/enemies/hollow_warden.tscn")
@export var boss_time := 300.0
@export var boss_warning := 4.0
@export var emerge_distance := 340.0
@export_range(0.5, 5.0, 0.1, "suffix:s") var emerge_time := 2.6
@export var health_growth_per_minute := 0.35  ## Enemy health × (1 + this × minutes).
@export var density := 1.0  ## Debug multiplier on spawn rates.
## time (s), rate (enemies/s), cap (× spawner.max_active), mix (type weights), group/elite/ring (interval s, 0 = off).
@export var waves: Array[Dictionary] = [
	{"time": 0, "rate": 1.0, "cap": 1.0, "mix": {"crawler": 1.0}, "group": 0, "elite": 0, "ring": 0, "text": ""},
	{"time": 30, "rate": 1.5, "cap": 1.0, "mix": {"crawler": 3.0, "skitter": 2.0}, "group": 20, "elite": 0, "ring": 0, "text": "Skitters swarm in"},
	{"time": 60, "rate": 2.0, "cap": 1.0, "mix": {"crawler": 3.0, "skitter": 2.0, "brute": 0.6}, "group": 18, "elite": 0, "ring": 0, "text": "Brutes emerge"},
	{"time": 90, "rate": 2.4, "cap": 1.1, "mix": {"crawler": 3.0, "skitter": 2.0, "brute": 0.7}, "group": 16, "elite": 30, "ring": 0, "text": "An elite approaches"},
	{"time": 120, "rate": 2.8, "cap": 1.1, "mix": {"crawler": 3.0, "skitter": 2.0, "brute": 0.7, "spitter": 0.9}, "group": 14, "elite": 30, "ring": 0, "text": "Spitters take aim"},
	{"time": 150, "rate": 3.4, "cap": 1.25, "mix": {"crawler": 3.5, "skitter": 2.5, "brute": 0.9, "spitter": 1.0}, "group": 10, "elite": 25, "ring": 0, "text": "The horde thickens"},
	{"time": 180, "rate": 3.8, "cap": 1.3, "mix": {"crawler": 3.0, "skitter": 2.0, "brute": 0.9, "spitter": 1.0, "charger": 0.8, "exploder": 0.8}, "group": 10, "elite": 22, "ring": 0, "text": "Chargers and exploders"},
	{"time": 240, "rate": 4.6, "cap": 1.5, "mix": {"crawler": 3.0, "skitter": 2.5, "brute": 1.2, "spitter": 1.2, "charger": 1.0, "exploder": 1.0}, "group": 7, "elite": 14, "ring": 30, "text": "The abyss surges"},
]

var session: CombatSession
var spawner: EnemySpawner
var boss: Enemy
var wave_index := -1
var _pending := 0.0
var _elite_left := 0.0
var _group_left := 5.0
var _ring_left := 8.0
var _boss_stage := 0  ## 0 waiting, 1 warned, 2 spawned.


func current_wave() -> Dictionary:
	return waves[maxi(wave_index, 0)]


func _physics_process(delta: float) -> void:
	if session == null or not session.running or spawner == null or not spawner.flow.is_ready():
		return
	var t := session.elapsed
	var index := 0
	for i in waves.size():
		if t >= float(waves[i]["time"]):
			index = i
	if index != wave_index:
		wave_index = index
		var text: String = waves[index].get("text", "")
		if not text.is_empty():
			announced.emit(text)
	var wave := current_wave()
	spawner.health_scale = 1.0 + health_growth_per_minute * t / 60.0
	_update_boss(t)
	if _boss_stage >= 2:
		return  # boss encounter: no regular spawning
	var rate := float(wave["rate"]) * density * spawner.rate_multiplier
	var cap := int(spawner.max_active * float(wave["cap"]))
	_pending += rate * delta
	while _pending >= 1.0:
		_pending -= 1.0
		if spawner.active.size() < cap:
			spawner.spawn_one(_pick(wave))
	if float(wave["elite"]) > 0.0:
		_elite_left -= delta
		if _elite_left <= 0.0:
			_elite_left = float(wave["elite"])
			spawn_elite()
	if float(wave["group"]) > 0.0:
		_group_left -= delta
		if _group_left <= 0.0 and spawner.active.size() < cap:
			_group_left = float(wave["group"])
			_spawn_group(wave, t)
	if float(wave["ring"]) > 0.0:
		_ring_left -= delta
		if _ring_left <= 0.0:
			_ring_left = float(wave["ring"])
			_spawn_ring(wave)


func _update_boss(t: float) -> void:
	if _boss_stage == 0 and t >= boss_time - boss_warning:
		_boss_stage = 1
		announced.emit("The abyss falls silent...")
	if _boss_stage == 1 and t >= boss_time:
		start_boss()


## Starts the boss encounter now (also used by the debug menu): regular spawning stops for good and the boss
## emerges near the target, toward the arena centre (the session runs the arrival sequence).
func start_boss() -> void:
	if is_instance_valid(boss) or _boss_stage >= 2:
		return
	var origin := spawner.target.global_position
	var center := spawner.flow.bounds.get_center()
	var base := (center - origin).angle() if center.distance_to(origin) > 1.0 else randf() * TAU
	var pos := Vector2.INF
	for i in 16:
		var p := origin + Vector2.RIGHT.rotated(base + floori(i / 2.0) * 0.4 * (1 if i % 2 == 0 else -1)) * emerge_distance
		if spawner.flow.is_reachable(p):
			pos = p
			break
	if pos == Vector2.INF:
		pos = origin + Vector2(0, -emerge_distance)
	_boss_stage = 2
	var scale := spawner.health_scale
	spawner.health_scale = 1.0
	boss = spawner.spawn_at(pos, emerge_time, boss_scene)
	spawner.health_scale = scale
	boss.set(&"spawner", spawner)
	boss_spawned.emit(boss)


func spawn_elite() -> Enemy:
	var mix: Dictionary = current_wave()["mix"].duplicate()
	mix.erase("skitter")
	mix.erase("exploder")
	return spawner.spawn_one(_pick({"mix": mix}), true)


## Debug: jump the run clock to `time` (announces the wave there; the boss follows its own schedule).
func jump_to(time: float) -> void:
	session.elapsed = time
	wave_index = -1
	if time < boss_time - boss_warning and _boss_stage < 2:
		_boss_stage = 0


func _pick(wave: Dictionary) -> PackedScene:
	var mix: Dictionary = wave["mix"]
	var total := 0.0
	for key: String in mix:
		total += float(mix[key])
	var r := randf() * total
	for key: String in mix:
		r -= float(mix[key])
		if r <= 0.0:
			return scenes[key]
	return scenes["crawler"]


## A cluster of one type from a random direction.
func _spawn_group(wave: Dictionary, t: float) -> void:
	var p := spawner.offscreen_point(Vector2.RIGHT.rotated(randf() * TAU))
	if p == Vector2.INF:
		return
	var mix: Dictionary = wave["mix"].duplicate()
	mix.erase("brute")
	spawner.spawn_group(_pick({"mix": mix}), 5 + int(t / 40.0), p)


## A ring of fast enemies around the target with a gap to escape through.
func _spawn_ring(_wave: Dictionary) -> void:
	var origin := spawner.target.global_position
	var r := spawner.ring_distance() + 40.0
	var gap := deg_to_rad(80.0)
	var start := randf() * TAU
	var count := 18
	for i in count:
		var p := origin + Vector2.RIGHT.rotated(start + gap / 2.0 + (TAU - gap) * i / (count - 1)) * r
		if spawner.flow.is_reachable(p):
			spawner.spawn_at(p, 0.0, scenes["skitter" if i % 2 == 0 else "crawler"])
	announced.emit("Surrounded! Find the gap")
