class_name LanternDetonation
extends Node2D
## Q: an expanding golden shockwave around the Lightkeeper. Damages everything within `radius`, staggers and
## knocks back ordinary enemies (elites resist, bosses only take damage), and applies or detonates Radiance.
## With Echoing Lantern a weaker second wave follows. Child of the player.

signal cast

@export var damage := 60.0
@export_range(0.5, 30.0, 0.5, "suffix:s") var cooldown := 6.0
@export var radius := 220.0
@export_range(0.0, 2.0, 0.05, "suffix:s") var stagger_time := 0.7
@export var knockback := 480.0
@export_range(0.05, 1.0, 0.05, "suffix:s") var echo_delay := 0.35
@export_range(0.1, 1.0, 0.05) var echo_damage := 0.6
@export var energy_per_hit := 0.4
@export var energy_cap := 5.0  ## Per wave.
@export var boss_energy := 3.0
@export var color := Color(1.0, 0.8, 0.3)

var stats: RunStats
var damage_dealt := 0.0
var casts := 0
var _cooldown := 0.0
var _echo_left := -1.0

@onready var _radiance := get_parent().get_node_or_null(^"Radiance") as Radiance
@onready var _ultimate := get_parent().get_node_or_null(^"DawnAscension") as DawnAscension


func cooldown_left() -> float:
	return _cooldown


func effective_cooldown() -> float:
	return maxf(cooldown - (stats.q_cooldown_cut if stats else 0.0), 1.0)


func reset_cooldown() -> void:
	_cooldown = 0.0


func try_cast() -> bool:
	if _cooldown > 0.0:
		return false
	_cooldown = effective_cooldown()
	casts += 1
	_wave(1.0)
	if stats and stats.q_echo:
		_echo_left = echo_delay
	cast.emit()
	return true


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if _echo_left >= 0.0:
		_echo_left -= delta
		if _echo_left < 0.0:
			_wave(echo_damage)


func _wave(power: float) -> void:
	var center := get_parent().global_position as Vector2
	var r := radius * (stats.area_mult if stats else 1.0) * (stats.q_radius_mult if stats else 1.0)
	var dmg := damage * power * (stats.damage_mult if stats else 1.0)
	var crit := stats.crit_chance if stats else 0.0
	var energy := 0.0
	var hits := Hit.enemies_in_radius(get_tree(), center, r)
	for enemy in hits:
		Hit.deal(enemy.health, dmg, crit, self, Hit.ABILITY)
		var away := enemy.global_position - center
		enemy.stagger(stagger_time * power, away.normalized() * knockback * power if away.length_squared() > 1.0 else Vector2.ZERO)
		energy += boss_energy if enemy.is_boss else energy_per_hit
		if _radiance:
			_radiance.hit(enemy, Radiance.Q)
	if _ultimate:
		_ultimate.add_energy(minf(energy, energy_cap + boss_energy))
	var world := Hit.world(get_tree())
	BurstFx.spawn(world, center, {"color": color, "core_color": Color(1.0, 0.97, 0.8), "radius": r, "lifetime": 0.5,
		"rings": 3, "fill": 0.3 * power, "sparks": 22, "embers": 10, "height": 40.0})
	Feedback.shake(get_tree(), 0.45 * power)
	Sfx.play(get_tree(), &"shock", 0.0, 1.0 if power >= 1.0 else 1.25)
	if hits.size() >= 4:
		Feedback.hit_stop(get_tree(), 0.05)
