class_name OrbitWeapon
extends Node2D
## Orbiting Shards: crystals circle the owner on the ground and damage enemies they touch, each enemy at
## most once per `hit_interval`. Rank bonuses add shards and damage; Multishot adds shards, Expansion
## widens the orbit, attack speed spins it faster. Place at the owner's feet. Draws its own shards.

@export var weapon_id := &"orbiting_shards"
@export var damage := 8.0
@export_range(1, 12) var shard_count := 2
@export var orbit_radius := 85.0  ## Ground-plane radius.
@export var shard_radius := 14.0  ## Hit radius of each shard.
@export var rotation_speed := 3.2  ## Radians per second.
@export_range(0.05, 2.0, 0.05, "suffix:s") var hit_interval := 0.5  ## Per enemy.
@export var color := Color(0.55, 0.9, 1.0)
@export var height := 24.0

var rank := 1
var stats: RunStats
var damage_dealt := 0.0
var _angle := 0.0
var _time := 0.0
var _next_hit := {}  ## Enemy instance id -> time it can be hit again.


func _physics_process(delta: float) -> void:
	_time += delta
	var speed := rotation_speed * (stats.attack_speed if stats else 1.0)
	_angle = wrapf(_angle + speed * delta, 0.0, TAU)
	var area := _area()
	var radius := orbit_radius * area
	var reach := shard_radius * area
	var dmg := damage * (1.0 + Upgrades.bonus(weapon_id, rank, "damage")) * (stats.damage_mult if stats else 1.0)
	var crit := stats.crit_chance if stats else 0.0
	var count := _count()
	var center := global_position
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		var d := Hit.ground_distance(center, enemy.global_position)
		if absf(d - radius) > reach + enemy.body_radius:  # nowhere near the orbit ring
			continue
		var id := enemy.get_instance_id()
		if _time < float(_next_hit.get(id, 0.0)):
			continue
		for i in count:
			if Hit.ground_distance(_shard_position(i, count, radius), enemy.global_position) <= reach + enemy.body_radius:
				_next_hit[id] = _time + hit_interval
				Hit.deal(enemy.health, dmg, crit, self)
				break
	if _next_hit.size() > 400:  # forget stale entries
		for id: int in _next_hit.keys():
			if float(_next_hit[id]) < _time:
				_next_hit.erase(id)
	queue_redraw()


func _area() -> float:
	return (1.0 + Upgrades.bonus(weapon_id, rank, "area")) * (stats.area_mult if stats else 1.0)


func _count() -> int:
	return shard_count + roundi(Upgrades.bonus(weapon_id, rank, "count")) + (stats.extra_projectiles if stats else 0)


## Shard `i` position in world space (ground ellipse around the owner).
func _shard_position(i: int, count: int, radius: float) -> Vector2:
	var a := _angle + TAU * i / count
	return global_position + Vector2(cos(a), sin(a) * CameraTilt.GROUND) * radius


func _draw() -> void:
	var count := _count()
	var radius := orbit_radius * _area()
	var s := shard_radius * 0.75
	for i in count:
		var p := _shard_position(i, count, radius) - global_position
		draw_set_transform(p, 0.0, Vector2(1.0, CameraTilt.GROUND))
		draw_circle(Vector2.ZERO, s * 0.8, Color(0, 0, 0, 0.3))
		draw_set_transform(Vector2.ZERO)
		for k in range(5, 0, -1):  # motion trail: fading echoes behind each shard
			var a := _angle + TAU * i / count - k * 0.11
			var e := Vector2(cos(a), sin(a) * CameraTilt.GROUND) * radius + Vector2(0, -height)
			draw_circle(e, s * (1.0 - k * 0.12), Color(color, 0.32 - k * 0.055))
		var top := p + Vector2(0, -height)
		draw_circle(top, s * 2.0, Color(color, 0.18))
		draw_circle(top, s * 1.3, Color(1, 1, 1, 0.15))
		var pts := PackedVector2Array([top + Vector2(0, -s * 1.3), top + Vector2(s * 0.7, 0), top + Vector2(0, s * 1.3), top + Vector2(-s * 0.7, 0)])
		draw_colored_polygon(pts, color)
		pts.append(pts[0])
		draw_polyline(pts, Color(0.1, 0.25, 0.35), 1.5)
