class_name NovaWeapon
extends Node2D
## Frost Nova: every `cooldown`, if an enemy is within `radius`, damages every enemy in the ground circle
## and slows them by `slow` for `slow_time`. Rank bonuses: radius, slow, damage, faster pulses; shatter (chilled
## enemies explode on death) and freeze (a brief near-total stop).

@export var weapon_id := &"frost_nova"
@export var damage := 12.0
@export_range(0.2, 10.0, 0.05, "suffix:s") var cooldown := 3.0
@export var radius := 150.0
@export_range(0.0, 0.9, 0.01) var slow := 0.35
@export_range(0.0, 0.9, 0.01) var max_slow := 0.7
@export_range(0.1, 5.0, 0.05, "suffix:s") var slow_time := 1.8
@export var color := Color(0.55, 0.85, 1.0)
@export var shatter_radius := 80.0
@export_range(0.0, 2.0, 0.05) var shatter_damage := 0.8  ## × nova damage.
@export_range(0.1, 2.0, 0.05, "suffix:s") var freeze_time := 0.9

var rank := 1
var stats: RunStats
var damage_dealt := 0.0
var _cooldown := 0.0


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if _cooldown > 0.0:
		return
	var r := radius * (1.0 + Upgrades.bonus(weapon_id, rank, "area")) * (stats.area_mult if stats else 1.0)
	var targets := Hit.enemies_in_radius(get_tree(), global_position, r)
	if targets.is_empty():
		return
	_cooldown = cooldown / ((stats.attack_speed if stats else 1.0) * (1.0 + Upgrades.bonus(weapon_id, rank, "speed")))
	var dmg := damage * (1.0 + Upgrades.bonus(weapon_id, rank, "damage")) * (stats.damage_mult if stats else 1.0)
	var amount := minf(slow + Upgrades.bonus(weapon_id, rank, "slow"), max_slow)
	var shatter := Upgrades.bonus(weapon_id, rank, "shatter") > 0.0
	var freeze := Upgrades.bonus(weapon_id, rank, "freeze") > 0.0
	for enemy in targets:
		if freeze:
			enemy.apply_slow(0.92, freeze_time)
		enemy.apply_slow(amount, slow_time)
		if shatter:
			enemy.shatter_left = slow_time
			enemy.shatter_source = self
		Hit.deal(enemy.health, dmg, stats.crit_chance if stats else 0.0, self)
	BurstFx.spawn(Hit.world(get_tree()), global_position, {"color": color, "core_color": Color(0.9, 0.97, 1.0),
		"radius": r, "lifetime": 0.45, "rings": 2, "fill": 0.25, "sparks": 8, "spikes": 18, "height": 10.0})
	Sfx.play(get_tree(), &"shock", -8.0, 1.8)


## Frost shatter at `at` (called deferred when a chilled enemy dies).
func shatter(at: Vector2) -> void:
	if not is_inside_tree():
		return
	var dmg := damage * shatter_damage * (1.0 + Upgrades.bonus(weapon_id, rank, "damage")) * (stats.damage_mult if stats else 1.0)
	Hit.area(get_tree(), at, shatter_radius * (stats.area_mult if stats else 1.0), dmg, stats.crit_chance if stats else 0.0, self)
	BurstFx.spawn(Hit.world(get_tree()), at, {"color": color, "core_color": Color(1, 1, 1), "radius": shatter_radius,
		"lifetime": 0.3, "fill": 0.3, "sparks": 6, "spikes": 8})
