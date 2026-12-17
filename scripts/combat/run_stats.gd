class_name RunStats
extends RefCounted
## Global modifiers of one run, derived from passive and ability-upgrade ranks (see Upgrades.PASSIVES), plus
## temporary boosts (Dawn Ascension) kept separate so they always restore exactly. Weapons and the player
## read these on use, so their own exported values stay the unmodified base. Every value is clamped to a
## safe range, so stacking can never produce negative cooldowns or runaway scaling.

var damage_mult := 1.0
var attack_speed := 1.0  ## Divides cooldowns (includes the temporary boost).
var extra_projectiles := 0  ## Includes the temporary boost.
var extra_pierce := 0
var move_mult := 1.0
var max_health_bonus := 0.0
var regen_per_second := 0.0
var pickup_mult := 1.0
var dash_cooldown_mult := 1.0
var area_mult := 1.0
var crit_chance := 0.0
var xp_mult := 1.0
# Ability upgrades.
var q_echo := false
var q_radius_mult := 1.0
var q_cooldown_cut := 0.0  ## Seconds.
var e_extra_duration := 0.0
var e_burn_mult := 1.0
var radiance_ranks := 0  ## Solar Flare: detonation radius +35% and damage +40% per rank.
var combo_energy_mult := 1.0
var ult_extra_duration := 0.0
var dash_charges := 1
# Temporary boost (Dawn Ascension).
var boost_attack_speed := 1.0
var boost_projectiles := 0

var _base_attack_speed := 1.0
var _base_projectiles := 0


func update(ranks: Dictionary) -> void:
	damage_mult = 1.0 + _v(ranks, &"power")
	_base_attack_speed = 1.0 + _v(ranks, &"rapid_fire")
	_base_projectiles = roundi(_v(ranks, &"multishot"))
	extra_pierce = roundi(_v(ranks, &"piercing"))
	move_mult = clampf(1.0 + _v(ranks, &"fleetfoot"), 1.0, 1.5)
	max_health_bonus = _v(ranks, &"vitality") + 5.0 * int(ranks.get(&"vigor", 0))
	regen_per_second = _v(ranks, &"regeneration")
	pickup_mult = 1.0 + _v(ranks, &"magnetism")
	dash_cooldown_mult = clampf(1.0 - _v(ranks, &"quickstep"), 0.5, 1.0)
	area_mult = clampf(1.0 + _v(ranks, &"expansion"), 1.0, 2.0)
	crit_chance = clampf(_v(ranks, &"critical"), 0.0, 0.75)
	xp_mult = 1.0 + _v(ranks, &"wisdom")
	q_echo = _r(ranks, &"q_echo") > 0
	q_radius_mult = 1.0 + 0.25 * _r(ranks, &"q_mastery")
	q_cooldown_cut = 1.0 * _r(ranks, &"q_mastery")
	e_extra_duration = 2.0 * _r(ranks, &"e_flames")
	e_burn_mult = 1.0 + 0.4 * _r(ranks, &"e_flames")
	radiance_ranks = _r(ranks, &"solar_flare")
	combo_energy_mult = 1.0 + 1.0 * _r(ranks, &"kindled_soul")
	ult_extra_duration = 1.5 * _r(ranks, &"kindled_soul")
	dash_charges = 1 + _r(ranks, &"twin_step")
	_apply_boost()


## Sets the temporary boost (1 / 0 = none). Upgrades picked meanwhile keep working and survive the reset.
func set_boost(attack_speed_mult: float, projectiles: int) -> void:
	boost_attack_speed = maxf(attack_speed_mult, 0.1)
	boost_projectiles = maxi(projectiles, 0)
	_apply_boost()


func _apply_boost() -> void:
	attack_speed = _base_attack_speed * boost_attack_speed
	extra_projectiles = _base_projectiles + boost_projectiles


func _r(ranks: Dictionary, id: StringName) -> int:
	return mini(int(ranks.get(id, 0)), int(Upgrades.PASSIVES[id]["max"]))


func _v(ranks: Dictionary, id: StringName) -> float:
	return float(Upgrades.PASSIVES[id]["value"]) * _r(ranks, id)
