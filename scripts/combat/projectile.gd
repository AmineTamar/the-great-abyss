class_name Projectile
extends Node2D
## Straight projectile on the ground plane. Ray-casts its path every tick (no tunneling), damages each
## target at most once, and stops at world geometry, after `pierce` extra hits or at its range.
## With `explosion_radius` > 0 it instead bursts at the first target, wall or the end of its range, damaging
## every enemy in the area. Targets are bodies with a "Health" child. Drawn `height` px above its shadow
## as a comet bolt (style 0), a spectral blade (1) or a fireball (2). `blast` adds a small burst on each enemy hit;
## `burn` leaves burning ground where an explosive bursts.

const ImpactFlash := preload("res://scripts/visuals/impact_flash.gd")

static var live := 0  ## Instances alive (performance overlay).

var direction := Vector2.RIGHT
var speed := 500.0
var max_range := 500.0
var damage := 10.0
var pierce := 0
var crit_chance := 0.0
var source: Object  ## Credited with the damage dealt (a weapon), optional.
var explosion_radius := 0.0
var blast := false
var burn := 0
var hit_mask := 1 | 4
var color := Color(1.0, 0.84, 0.3)
var style := 0
var height := 30.0
var radius := 6.0
var glow_radius := 12.0
var trail_length := 26.0
var impact_effect := true

var _travelled := 0.0
var _hits: Array[RID] = []


func _physics_process(delta: float) -> void:
	var step := minf(speed * delta, max_range - _travelled)
	var from := global_position
	var to := from + direction * step
	var space := get_world_2d().direct_space_state
	while true:
		var query := PhysicsRayQueryParameters2D.create(from, to, hit_mask, _hits)
		query.hit_from_inside = true
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			break
		var health := (hit.collider as Node).get_node_or_null(^"Health") as Health
		if health == null or explosion_radius > 0.0:  # world geometry, or an explosive's first target
			_stop(hit.position)
			return
		_hits.append(hit.rid)
		Hit.deal(health, damage, crit_chance, source)
		if blast:
			Hit.area(get_tree(), hit.position, 48.0, damage * 0.4, crit_chance, source)
			BurstFx.spawn(get_parent(), hit.position, {"color": color, "radius": 48.0, "lifetime": 0.22, "fill": 0.3,
				"sparks": 5, "height": height})
		if _hits.size() > pierce:
			_stop(hit.position)
			return
	global_position = to
	_travelled += step
	if _travelled < trail_length + step or style == 2:  # trail grows from the muzzle; embers flicker
		queue_redraw()
	if _travelled >= max_range - 0.001:
		if explosion_radius > 0.0:
			_stop(global_position)
		else:
			queue_free()


func _stop(at: Vector2) -> void:
	global_position = at
	set_physics_process(false)
	if explosion_radius > 0.0:
		Hit.area(get_tree(), at, explosion_radius, damage, crit_chance, source)
		BurstFx.spawn(get_parent(), at, {"color": color, "core_color": Color(1.0, 0.9, 0.5), "radius": explosion_radius,
			"lifetime": 0.4, "rings": 2, "fill": 0.45, "sparks": 10, "embers": 8, "height": height})
		if burn > 0:
			var zone := BurnZone.new()
			zone.points = PackedVector2Array([at])
			zone.radius = explosion_radius * (0.8 + 0.25 * (burn - 1))
			zone.duration = 2.0 + 1.5 * (burn - 1)
			zone.damage = damage * 0.22
			zone.crit_chance = crit_chance
			zone.source = source
			get_parent().add_child(zone)
			zone.global_position = Vector2.ZERO
		Sfx.play(get_tree(), &"pop", -6.0, 0.8)
	elif impact_effect:
		var flash := ImpactFlash.new()
		flash.color = color
		flash.height = height
		flash.size = radius * 2.6
		get_parent().add_child(flash)
		flash.global_position = at
	queue_free()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, CameraTilt.GROUND))
	draw_circle(Vector2.ZERO, radius, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	var top := Vector2(0, -height)
	var trail := minf(trail_length, _travelled)
	var tail := top - direction * trail
	if style == 1:  # spectral blade: a wide crescent across the flight direction, with two fading echoes
		var side := direction.orthogonal()
		for k in [2, 1, 0]:
			var c: Vector2 = top - direction * k * radius * 1.4
			var a := 0.25 if k > 0 else 1.0
			var outer := PackedVector2Array()
			for i in 9:
				var ang := lerpf(-1.1, 1.1, i / 8.0)
				outer.append(c + (direction * cos(ang) * 0.8 + side * sin(ang) * 1.6) * radius * 1.6)
			for i in range(8, -1, -1):
				var ang := lerpf(-1.1, 1.1, i / 8.0)
				outer.append(c + (direction * (cos(ang) * 0.8 - 0.45) + side * sin(ang) * 1.3) * radius * 1.6)
			draw_colored_polygon(outer, Color(color, 0.75 * a))
			if k == 0:
				draw_polyline(outer, Color(1, 1, 1, 0.8), 1.5)
		return
	if style == 2:  # fireball: flickering core with a trail of flames
		var flicker := 1.0 + 0.15 * sin(_travelled * 0.08)
		for k in 5:
			var p := top - direction * trail * (k + 1) / 5.0
			draw_circle(p, radius * (1.0 - k * 0.17), Color(1.0, 0.35 + 0.1 * k, 0.05, 0.5 - k * 0.09))
		draw_circle(top, glow_radius * flicker, Color(color, 0.3))
		draw_circle(top, radius + 2.0, Color(0.35, 0.1, 0.0, 0.9))
		draw_circle(top, radius, color)
		draw_circle(top, radius * 0.5, Color(1, 0.95, 0.6))
		return
	for k in 4:  # comet tail: shrinking glow beads
		var p := top - direction * trail * (k + 1) / 4.0
		draw_circle(p, radius * (0.9 - k * 0.18), Color(color, 0.45 - k * 0.1))
	draw_line(top, tail, Color(color, 0.35), radius * 1.6)
	draw_line(top, top - direction * trail * 0.5, Color(color, 0.7), radius)
	draw_circle(top, glow_radius, Color(color, 0.25))
	draw_circle(top, radius + 1.5, Color(0.35, 0.2, 0.0, 0.8))
	draw_circle(top, radius, color)
	draw_circle(top, radius * 0.45, Color(1, 1, 0.92))


func _enter_tree() -> void:
	live += 1


func _exit_tree() -> void:
	live -= 1
