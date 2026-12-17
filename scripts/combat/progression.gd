class_name Progression
extends RefCounted
## Run progression state (P01): XP, level, pending level-ups, rerolls, owned weapons and upgrade ranks.
## Pure logic; the CombatSession applies the effects. Excess XP carries over, and several level-ups can
## be pending at once (each is resolved with its own choice).

var level := 1
var xp := 0.0  ## Toward the next level.
var total_xp := 0.0
var pending := 0  ## Level-ups waiting for a choice.
var rerolls := 2
var weapons: Array[StringName] = [&"magic_bolt"]  ## Owned, in acquisition order.
var ranks := {&"magic_bolt": 1}  ## Weapon and passive ranks (also counts fallback picks).

var xp_base := 9.0  ## XP for level 1 -> 2 (≈ 15–20 s when collecting; ~1 XP per early kill).
var xp_linear := 10.0  ## Added per level.
var xp_quadratic := 3.6  ## Added per level squared (≈ 30–40 s between later picks, ≈ 9 picks by 5:00).
var weapon_bias_until := 3  ## While fewer weapons are owned, every choice set includes a new weapon.


## XP needed to go from `lv` to lv + 1.
func xp_required(lv := -1) -> float:
	var k := (level if lv < 0 else lv) - 1
	return xp_base + xp_linear * k + xp_quadratic * k * k


## Adds XP, levels up as often as it covers. Returns the number of levels gained.
func add_xp(amount: float) -> int:
	if amount <= 0.0:
		return 0
	xp += amount
	total_xp += amount
	var gained := 0
	while xp >= xp_required():
		xp -= xp_required()
		level += 1
		pending += 1
		gained += 1
	return gained


func rank(id: StringName) -> int:
	return int(ranks.get(id, 0))


## True if `id` could be picked now: not maxed, a free slot for a new weapon, and a passive that has
## something to affect.
func can_offer(id: StringName) -> bool:
	if Upgrades.is_weapon(id):
		if rank(id) == 0:
			return weapons.size() < Upgrades.MAX_WEAPONS
		return rank(id) < Upgrades.MAX_WEAPON_RANK
	if Upgrades.PASSIVES.has(id):
		if rank(id) >= Upgrades.max_rank(id):
			return false
		var needs: String = Upgrades.PASSIVES[id]["needs"]
		return needs.is_empty() or _owns_tag(needs)
	return Upgrades.FALLBACKS.has(id)


## Up to `count` distinct choices. New weapons are favoured early (one is guaranteed while fewer than
## `weapon_bias_until` are owned); fallbacks fill in when the pool runs dry.
func roll_choices(count := 3) -> Array[StringName]:
	var new_weapons: Array[StringName] = []
	var pool: Array[StringName] = []
	var weights: Array[float] = []
	for id: StringName in Upgrades.WEAPONS:
		if can_offer(id):
			if rank(id) == 0:
				new_weapons.append(id)
			pool.append(id)
			weights.append(1.3 if rank(id) == 0 else 1.0)
	for id: StringName in Upgrades.PASSIVES:
		if can_offer(id):
			pool.append(id)
			weights.append(0.9 if Upgrades.is_ability_upgrade(id) else 0.8)
	var picks: Array[StringName] = []
	if weapons.size() < weapon_bias_until and not new_weapons.is_empty():
		picks.append(new_weapons.pick_random())
		var i := pool.find(picks[0])
		pool.remove_at(i)
		weights.remove_at(i)
	while picks.size() < count and not pool.is_empty():
		var total := 0.0
		for w in weights:
			total += w
		var r := randf() * total
		var i := 0
		while i < weights.size() - 1 and r >= weights[i]:
			r -= weights[i]
			i += 1
		picks.append(pool[i])
		pool.remove_at(i)
		weights.remove_at(i)
	for id: StringName in Upgrades.FALLBACKS:
		if picks.size() >= count:
			break
		picks.append(id)
	return picks


## Records a pick. Returns false if it was not allowed.
func apply(id: StringName) -> bool:
	if not can_offer(id):
		return false
	if Upgrades.is_weapon(id) and rank(id) == 0:
		weapons.append(id)
	ranks[id] = rank(id) + 1
	if id == &"fortune":
		rerolls += 1
	return true


func _owns_tag(tag: String) -> bool:
	for w in weapons:
		if (Upgrades.WEAPONS[w]["tags"] as Array).has(tag):
			return true
	return false
