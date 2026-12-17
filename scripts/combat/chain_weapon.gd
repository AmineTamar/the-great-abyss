class_name ChainWeapon
extends Node2D
## Chain Lightning: every `cooldown` strikes the nearest enemy within `attack_range`, then jumps to the
## nearest enemy not yet struck in this chain within `jump_range`, `jumps` times. Holds while no enemy is
## in range. Rank behaviours: forks (extra starting targets) and a repeat strike. Place at the owner's feet.

const LightningArc := preload("res://scripts/visuals/lightning_arc.gd")

@export var weapon_id := &"chain_lightning"
@export var damage := 16.0
@export_range(0.1, 10.0, 0.05, "suffix:s") var cooldown := 1.6
@export var attack_range := 380.0
@export_range(0, 20) var jumps := 2
@export var jump_range := 170.0
@export var color := Color(0.7, 0.75, 1.0)

var rank := 1
var stats: RunStats
var damage_dealt := 0.0
var _cooldown := 0.0
var _repeat_left := -1.0


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if _repeat_left >= 0.0:
		_repeat_left -= delta
		if _repeat_left < 0.0:
			_strike()
	if _cooldown > 0.0:
		return
	if _strike():
		_cooldown = cooldown / ((stats.attack_speed if stats else 1.0) * (1.0 + Upgrades.bonus(weapon_id, rank, "speed")))
		if Upgrades.bonus(weapon_id, rank, "repeat") > 0.0:
			_repeat_left = 0.3


## One strike: 1 + fork chains from the nearest enemies. Returns false when nothing is in range.
func _strike() -> bool:
	var struck: Array[Enemy] = []
	var starts := 1 + roundi(Upgrades.bonus(weapon_id, rank, "fork"))
	var dmg := damage * (1.0 + Upgrades.bonus(weapon_id, rank, "damage")) * (stats.damage_mult if stats else 1.0)
	var crit := stats.crit_chance if stats else 0.0
	var total_jumps := jumps + roundi(Upgrades.bonus(weapon_id, rank, "jumps"))
	var world := Hit.world(get_tree())
	for s in starts:
		var current := _nearest(global_position, attack_range, struck)
		if current == null:
			break
		struck.append(current)
		var points := PackedVector2Array([global_position + Vector2(0, -40)])
		for i in total_jumps + 1:
			points.append(current.global_position + Vector2(0, -20))
			Hit.deal(current.health, dmg, crit, self)
			BurstFx.spawn(world, current.global_position, {"color": color, "core_color": Color(1, 1, 1), "radius": 26.0,
				"lifetime": 0.18, "fill": 0.5, "sparks": 4, "height": 20.0})
			if i == total_jumps:
				break
			var next := _nearest(current.global_position, jump_range, struck)
			if next == null:
				break
			struck.append(next)
			current = next
		var arc := LightningArc.new()
		arc.points = points
		arc.color = color
		world.add_child(arc)
	if not struck.is_empty():
		Sfx.play(get_tree(), &"zap", -4.0)
	return not struck.is_empty()


func _nearest(from: Vector2, max_dist: float, exclude: Array[Enemy]) -> Enemy:
	var best: Enemy = null
	var best_d := max_dist * max_dist
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		var d := from.distance_squared_to(enemy.global_position)
		if d < best_d and not exclude.has(enemy) and not enemy.health.is_dead():
			best = enemy
			best_d = d
	return best
