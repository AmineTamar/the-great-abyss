class_name Upgrades
## Shared, read-only upgrade definitions (P01, reworked in P01.1). Runtime state (ranks, owned weapons) lives in
## Progression; numbers here are experimental and meant to be edited directly. Fewer, stronger picks: weapon
## ranks change behaviour, passives are large steps, and ability upgrades reshape the Lightkeeper's kit.
## Weapon rank entries list the bonuses gained at ranks 2..5 (cumulative). Bonus keys a weapon may read:
##   damage (+fraction), speed (+fraction attack speed), count (+projectiles/shards), pierce, area (+fraction),
##   jumps, fork, repeat (chain), slow, shatter, freeze (nova), burn (ember), volley (blades), blast (bolt).

const MAX_WEAPONS := 5
const MAX_WEAPON_RANK := 5

const WEAPONS := {
	&"magic_bolt": {
		"name": "Magic Bolt", "symbol": "*", "color": Color(1.0, 0.84, 0.3), "tags": ["projectile", "pierce"],
		"scene": "", "desc": "Fast bolts in the attack direction.",
		"ranks": [{"count": 1, "damage": 0.25, "text": "+1 bolt, +25% damage"},
			{"pierce": 1, "blast": 1, "text": "+1 pierce; bolts burst on impact"},
			{"count": 1, "damage": 0.35, "text": "+1 bolt, +35% damage"},
			{"count": 2, "damage": 0.4, "text": "+2 bolts, +40% damage"}],
	},
	&"orbiting_shards": {
		"name": "Orbiting Shards", "symbol": "o", "color": Color(0.55, 0.9, 1.0), "tags": ["area", "projectile"],
		"scene": "res://scenes/weapons/orbiting_shards.tscn", "desc": "Crystals circle you and cut through enemies.",
		"ranks": [{"count": 2, "text": "+2 shards"}, {"damage": 0.5, "area": 0.25, "text": "+50% damage, wider orbit"},
			{"count": 2, "text": "+2 shards"}, {"count": 2, "damage": 0.5, "text": "+2 shards, +50% damage"}],
	},
	&"chain_lightning": {
		"name": "Chain Lightning", "symbol": "~", "color": Color(0.7, 0.75, 1.0), "tags": [],
		"scene": "res://scenes/weapons/chain_lightning.tscn", "desc": "Strikes a nearby enemy and jumps between foes.",
		"ranks": [{"jumps": 3, "text": "+3 jumps"}, {"damage": 0.5, "fork": 1, "text": "+50% damage; forks to a second target"},
			{"jumps": 3, "speed": 0.3, "text": "+3 jumps, 30% faster"}, {"repeat": 1, "damage": 0.5, "text": "strikes twice, +50% damage"}],
	},
	&"ember_burst": {
		"name": "Ember Burst", "symbol": "@", "color": Color(1.0, 0.5, 0.15), "tags": ["projectile", "area"],
		"scene": "res://scenes/weapons/ember_burst.tscn", "desc": "Fireballs that explode on impact.",
		"ranks": [{"burn": 1, "text": "explosions leave burning ground"}, {"area": 0.4, "damage": 0.3, "text": "+40% blast radius, +30% damage"},
			{"count": 1, "damage": 0.4, "text": "+1 fireball, +40% damage"}, {"burn": 1, "count": 1, "area": 0.2, "text": "longer, wider flames, +1 fireball"}],
	},
	&"frost_nova": {
		"name": "Frost Nova", "symbol": "#", "color": Color(0.55, 0.85, 1.0), "tags": ["area"],
		"scene": "res://scenes/weapons/frost_nova.tscn", "desc": "Periodic icy blast around you that slows enemies.",
		"ranks": [{"area": 0.3, "slow": 0.1, "text": "+30% radius, +10% slow"}, {"shatter": 1, "text": "chilled enemies shatter on death"},
			{"damage": 0.6, "speed": 0.25, "text": "+60% damage, faster pulses"}, {"freeze": 1, "area": 0.2, "text": "freezes enemies solid, +20% radius"}],
	},
	&"spirit_blades": {
		"name": "Spirit Blades", "symbol": "^", "color": Color(0.75, 1.0, 0.85), "tags": ["projectile", "pierce"],
		"scene": "res://scenes/weapons/spirit_blades.tscn", "desc": "A fan of piercing spectral blades in the attack direction.",
		"ranks": [{"count": 2, "text": "+2 blades"}, {"volley": 1, "text": "a delayed second volley"},
			{"pierce": 2, "damage": 0.4, "text": "+2 pierce, +40% damage"}, {"count": 2, "volley": 1, "damage": 0.3, "text": "+2 blades, a third volley"}],
	},
}

## value = effect per rank (see RunStats). needs = weapon tag required for the passive to do anything.
## group "ability" upgrades change the Lightkeeper's Q / E / R kit, Radiance or dash.
const PASSIVES := {
	&"power": {"name": "Power", "symbol": "P", "max": 4, "value": 0.25, "text": "+25% damage", "needs": ""},
	&"rapid_fire": {"name": "Rapid Fire", "symbol": "R", "max": 4, "value": 0.2, "text": "+20% attack speed", "needs": ""},
	&"multishot": {"name": "Multishot", "symbol": "M", "max": 2, "value": 1.0, "text": "+1 projectile on every projectile weapon", "needs": "projectile"},
	&"piercing": {"name": "Piercing", "symbol": "I", "max": 2, "value": 2.0, "text": "+2 projectile penetration", "needs": "pierce"},
	&"fleetfoot": {"name": "Fleetfoot", "symbol": "F", "max": 3, "value": 0.12, "text": "+12% movement speed", "needs": ""},
	&"vitality": {"name": "Vitality", "symbol": "V", "max": 3, "value": 40.0, "text": "+40 max HP, restore 40 HP", "needs": ""},
	&"regeneration": {"name": "Regeneration", "symbol": "+", "max": 3, "value": 0.5, "text": "+1 HP every 2 s", "needs": ""},
	&"magnetism": {"name": "Magnetism", "symbol": "U", "max": 3, "value": 0.6, "text": "+60% XP pickup radius", "needs": ""},
	&"quickstep": {"name": "Quickstep", "symbol": "Q", "max": 3, "value": 0.15, "text": "-15% dash cooldown", "needs": ""},
	&"expansion": {"name": "Expansion", "symbol": "E", "max": 3, "value": 0.25, "text": "+25% area of effect (weapons and abilities)", "needs": ""},
	&"critical": {"name": "Critical Focus", "symbol": "C", "max": 4, "value": 0.15, "text": "+15% critical chance (x2 damage)", "needs": ""},
	&"wisdom": {"name": "Wisdom", "symbol": "W", "max": 3, "value": 0.2, "text": "+20% XP gained", "needs": ""},
	&"q_echo": {"name": "Echoing Lantern", "symbol": "Q", "max": 1, "value": 1.0, "text": "Lantern Detonation (Q) emits a second shockwave", "needs": "", "group": "ability"},
	&"q_mastery": {"name": "Radiant Core", "symbol": "Q", "max": 2, "value": 1.0, "text": "Q: +25% radius, -1 s cooldown", "needs": "", "group": "ability"},
	&"e_flames": {"name": "Lingering Flames", "symbol": "E", "max": 2, "value": 1.0, "text": "Burning Memory (E): flames last +2 s, +40% burn damage", "needs": "", "group": "ability"},
	&"solar_flare": {"name": "Solar Flare", "symbol": "*", "max": 2, "value": 1.0, "text": "Radiance detonations: +35% radius, +40% damage", "needs": "", "group": "ability"},
	&"kindled_soul": {"name": "Kindled Soul", "symbol": "R", "max": 2, "value": 1.0, "text": "Combos give double ultimate energy; Dawn Ascension +1.5 s", "needs": "", "group": "ability"},
	&"twin_step": {"name": "Twin Step", "symbol": "D", "max": 1, "value": 1.0, "text": "+1 dash charge", "needs": "", "group": "ability"},
}

## Offered only when nothing else is available (always valid, never maxed).
const FALLBACKS := {
	&"mend": {"name": "Mend", "symbol": "+", "text": "Restore 40 HP"},
	&"fortune": {"name": "Fortune", "symbol": "$", "text": "+1 reroll"},
	&"vigor": {"name": "Vigor", "symbol": "V", "text": "+5 max HP"},
}


static func is_ability_upgrade(id: StringName) -> bool:
	return PASSIVES.has(id) and PASSIVES[id].get("group", "") == "ability"


static func is_weapon(id: StringName) -> bool:
	return WEAPONS.has(id)


static func display_name(id: StringName) -> String:
	for table: Dictionary in [WEAPONS, PASSIVES, FALLBACKS]:
		if table.has(id):
			return table[id]["name"]
	return String(id)


static func symbol(id: StringName) -> String:
	for table: Dictionary in [WEAPONS, PASSIVES, FALLBACKS]:
		if table.has(id):
			return table[id]["symbol"]
	return "?"


static func color(id: StringName) -> Color:
	if WEAPONS.has(id):
		return WEAPONS[id]["color"]
	if is_ability_upgrade(id):
		return Color(1.0, 0.78, 0.35)
	if PASSIVES.has(id):
		return Color(0.85, 0.75, 1.0)
	return Color(0.6, 1.0, 0.6)


static func max_rank(id: StringName) -> int:
	if WEAPONS.has(id):
		return MAX_WEAPON_RANK
	if PASSIVES.has(id):
		return PASSIVES[id]["max"]
	return 1 << 20  # fallbacks never max out


## Sum of weapon rank bonuses `key` for ranks 2..rank.
static func bonus(id: StringName, rank: int, key: String) -> float:
	if not WEAPONS.has(id):
		return 0.0
	var total := 0.0
	var ranks: Array = WEAPONS[id]["ranks"]
	for i in mini(rank - 1, ranks.size()):
		total += float(ranks[i].get(key, 0.0))
	return total


## Effect text of the next rank (rank + 1), for upgrade cards.
static func next_text(id: StringName, rank: int) -> String:
	if WEAPONS.has(id):
		if rank <= 0:
			return WEAPONS[id]["desc"]
		var ranks: Array = WEAPONS[id]["ranks"]
		return ranks[mini(rank - 1, ranks.size() - 1)]["text"]
	if PASSIVES.has(id):
		return PASSIVES[id]["text"]
	if FALLBACKS.has(id):
		return FALLBACKS[id]["text"]
	return ""
