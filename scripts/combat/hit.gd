class_name Hit
## Damage helpers shared by player weapons and abilities. `kind` tags the hit for damage-number colours.
## Area effects use ground-plane distance (vertical screen offsets divided by CameraTilt.GROUND), so their
## areas match the flattened circles drawn on the floor.

enum { NORMAL, ABILITY, RADIANCE, BURN, ULTIMATE }


## Applies `amount` (doubled on a critical roll), flags critical hits for visuals and credits the damage
## actually removed to `source.damage_dealt`. Returns true if the hit landed.
static func deal(health: Health, amount: float, crit_chance := 0.0, source: Object = null, kind := NORMAL) -> bool:
	var crit := crit_chance > 0.0 and randf() < crit_chance
	if crit:
		amount *= 2.0
	var before := health.current
	health.last_hit_critical = crit
	health.last_hit_kind = kind
	var landed := health.take_damage(amount)
	health.last_hit_critical = false
	health.last_hit_kind = NORMAL
	if landed and source != null and is_instance_valid(source):
		source.set(&"damage_dealt", float(source.get(&"damage_dealt")) + before - health.current)
	return landed


## Where effects should be added: the projectile container, else the scene root.
static func world(tree: SceneTree) -> Node:
	var c := tree.get_first_node_in_group(&"projectile_container")
	return c if c else tree.current_scene


static func ground_distance(a: Vector2, b: Vector2) -> float:
	var d := b - a
	return Vector2(d.x, d.y / CameraTilt.GROUND).length()


## Active enemies whose feet lie within the ground circle of `radius` around `center`.
static func enemies_in_radius(tree: SceneTree, center: Vector2, radius: float) -> Array[Enemy]:
	var found: Array[Enemy] = []
	for node in tree.get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy and ground_distance(center, enemy.global_position) <= radius + enemy.body_radius:
			found.append(enemy)
	return found


## Damages every enemy within `radius`. Returns the enemies hit.
static func area(tree: SceneTree, center: Vector2, radius: float, amount: float, crit_chance := 0.0,
		source: Object = null, kind := NORMAL) -> Array[Enemy]:
	var hit: Array[Enemy] = []
	for enemy in enemies_in_radius(tree, center, radius):
		if Hit.deal(enemy.health, amount, crit_chance, source, kind):
			hit.append(enemy)
	return hit
