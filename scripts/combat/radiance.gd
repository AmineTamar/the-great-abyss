class_name Radiance
extends Node
## Lightkeeper passive. Enemies hit by Q or E get a Radiance mark (4 s) from that ability; hitting a marked
## enemy with the other ability (or a Dawn Ascension pulse) consumes the mark and detonates it: an area
## explosion that also detonates other marked enemies it reaches, rippling outward. Marks are consumed when
## queued and detonations never apply marks, so every chain ends; `max_chain` is a hard safety cap.
## Child of the player; the abilities call hit().

signal combo(chain_length: int)  ## A chain started (for ultimate energy).

enum { Q, E, PULSE }

@export_range(0.5, 10.0, 0.5, "suffix:s") var mark_time := 4.0
@export var radius := 120.0
@export var damage := 40.0
@export_range(0.0, 0.3, 0.01, "suffix:s") var chain_delay := 0.08
@export var max_chain := 30
@export var color := Color(1.0, 0.45, 0.9)

var stats: RunStats
var damage_dealt := 0.0
var detonations := 0
var combos := 0
var _queue: Array[Dictionary] = []  ## {left, pos, chain}
var _chain_counts := {}
var _next_chain := 0


## Called by an ability for each enemy it hits (after its damage).
func hit(enemy: Enemy, ability: int) -> void:
	if not is_instance_valid(enemy):
		return
	if enemy.radiance_left > 0.0 and enemy.radiance_mark != ability:
		enemy.radiance_left = 0.0
		enemy.radiance_mark = -1
		_next_chain += 1
		combos += 1
		_chain_counts[_next_chain] = 0
		_detonate(enemy.global_position, _next_chain)
	elif ability != PULSE and not enemy.health.is_dead():
		enemy.radiance_left = mark_time
		enemy.radiance_mark = ability


func _physics_process(delta: float) -> void:
	if _queue.is_empty():
		if not _chain_counts.is_empty():  # chains finished: report their lengths
			for chain: int in _chain_counts:
				combo.emit(int(_chain_counts[chain]))
			_chain_counts.clear()
		return
	var i := 0
	while i < _queue.size():
		var item := _queue[i]
		item["left"] = float(item["left"]) - delta
		if float(item["left"]) <= 0.0:
			_queue.remove_at(i)
			_detonate(item["pos"], item["chain"])
		else:
			i += 1


func _detonate(pos: Vector2, chain: int) -> void:
	var count := int(_chain_counts.get(chain, 0))
	if count >= max_chain:
		return
	_chain_counts[chain] = count + 1
	detonations += 1
	var ranks := stats.radiance_ranks if stats else 0
	var area := (stats.area_mult if stats else 1.0) * (1.0 + 0.35 * ranks)
	var r := radius * area
	var dmg := damage * (stats.damage_mult if stats else 1.0) * (1.0 + 0.4 * ranks)
	for enemy in Hit.enemies_in_radius(get_tree(), pos, r):
		var marked := enemy.radiance_left > 0.0
		if marked:  # consume now: each enemy joins a chain at most once
			enemy.radiance_left = 0.0
			enemy.radiance_mark = -1
		Hit.deal(enemy.health, dmg, stats.crit_chance if stats else 0.0, self, Hit.RADIANCE)
		if marked:
			_queue.append({"left": chain_delay, "pos": enemy.global_position, "chain": chain})
	BurstFx.spawn(Hit.world(get_tree()), pos, {"color": color, "core_color": Color(1.0, 0.9, 0.6), "radius": r,
		"lifetime": 0.4, "rings": 2, "fill": 0.4, "sparks": 12, "embers": 6})
	Feedback.shake(get_tree(), 0.18)
	Sfx.play(get_tree(), &"pop", 0.0, 1.0 + 0.05 * minf(count, 8))
	if count == 0:
		Feedback.hit_stop(get_tree(), 0.035)
