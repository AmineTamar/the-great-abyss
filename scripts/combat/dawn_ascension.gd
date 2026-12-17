class_name DawnAscension
extends Node2D
## R (ultimate): charged by energy from active combat (time near enemies or a boss), ability hits and Radiance
## combos; automatic weapons give none, so rapid multi-hit builds cannot overcharge it. On cast: a large
## explosion, then `duration` seconds of empowerment (attack speed, extra projectiles, periodic shockwaves that
## detonate Radiance marks) and a final explosion. The boost lives in RunStats.set_boost and is always reset
## when it ends (or the node leaves the tree). Movement and abilities stay fully available. Child of the player.

signal activated
signal ended

@export var max_energy := 100.0
@export var combat_gain := 0.7  ## Per second while an enemy is within `combat_range`.
@export var boss_gain := 1.2  ## Per second while a boss is engaged.
@export var combat_range := 600.0
@export var combo_energy := 2.0  ## Per Radiance chain, +0.5 per extra detonation.
@export var combo_energy_cap := 6.0
@export_range(1.0, 20.0, 0.5, "suffix:s") var duration := 6.0
@export var attack_speed_mult := 1.6
@export var extra_projectiles := 1
@export_range(0.3, 3.0, 0.1, "suffix:s") var pulse_interval := 1.2
@export var start_radius := 300.0
@export var start_damage := 90.0
@export var pulse_radius := 230.0
@export var pulse_damage := 30.0
@export var end_radius := 340.0
@export var end_damage := 140.0
@export var color := Color(1.0, 0.85, 0.45)

var stats: RunStats
var energy := 0.0
var damage_dealt := 0.0
var casts := 0
var active_left := 0.0
var _pulse_left := 0.0
var _scan_left := 0.0
var _in_combat := false
var _boss := false
var _drawn := false

@onready var _owner: Node2D = get_parent()
@onready var _radiance := get_parent().get_node_or_null(^"Radiance") as Radiance


func _ready() -> void:
	if _radiance:
		_radiance.combo.connect(_on_combo)


func _exit_tree() -> void:
	if is_active() and stats:
		stats.set_boost(1.0, 0)


func is_active() -> bool:
	return active_left > 0.0


func is_ready() -> bool:
	return energy >= max_energy and not is_active()


func total_duration() -> float:
	return duration + (stats.ult_extra_duration if stats else 0.0)


func add_energy(amount: float) -> void:
	if not is_active():
		energy = clampf(energy + amount, 0.0, max_energy)


func fill() -> void:
	energy = max_energy


func try_cast() -> bool:
	if not is_ready():
		return false
	energy = 0.0
	casts += 1
	active_left = total_duration()
	_pulse_left = pulse_interval
	if stats:
		stats.set_boost(attack_speed_mult, extra_projectiles)
	_blast(start_radius, start_damage, 0.7, 4)
	Feedback.hit_stop(get_tree(), 0.08)
	Sfx.play(get_tree(), &"rise", 2.0)
	_tint(Color(1.5, 1.35, 1.0))
	activated.emit()
	return true


## Ends the empowerment now (final explosion included).
func finish() -> void:
	if not is_active():
		return
	active_left = 0.0
	if stats:
		stats.set_boost(1.0, 0)
	_blast(end_radius, end_damage, 0.8, 4)
	Sfx.play(get_tree(), &"boom", 0.0, 1.2)
	_tint(Color.WHITE)
	ended.emit()


func _physics_process(delta: float) -> void:
	if is_active():
		active_left -= delta
		_pulse_left -= delta
		if _pulse_left <= 0.0 and active_left > 0.0:
			_pulse_left = pulse_interval
			_blast(pulse_radius, pulse_damage, 0.25, 2)
		if active_left <= 0.0:
			active_left = 0.001
			finish()
		return
	_scan_left -= delta
	if _scan_left <= 0.0:
		_scan_left = 0.25
		_scan()
	if _boss:
		add_energy(boss_gain * delta)
	elif _in_combat:
		add_energy(combat_gain * delta)


func _process(_delta: float) -> void:
	if is_active() or is_ready():
		queue_redraw()
		_drawn = true
	elif _drawn:  # one clearing redraw
		queue_redraw()
		_drawn = false


func _scan() -> void:
	var boss := get_tree().get_first_node_in_group(&"boss") as Enemy
	_boss = boss != null and not boss.health.is_dead()
	_in_combat = false
	var range_sq := combat_range * combat_range
	for node in get_tree().get_nodes_in_group(&"enemies"):
		if (node as Node2D).global_position.distance_squared_to(_owner.global_position) < range_sq:
			_in_combat = true
			return


func _on_combo(chain_length: int) -> void:
	var gain := minf(combo_energy + 0.5 * (chain_length - 1), combo_energy_cap)
	add_energy(gain * (stats.combo_energy_mult if stats else 1.0))


func _blast(radius: float, damage: float, shake: float, rings: int) -> void:
	var center := _owner.global_position
	var r := radius * (stats.area_mult if stats else 1.0)
	var dmg := damage * (stats.damage_mult if stats else 1.0)
	for enemy in Hit.enemies_in_radius(get_tree(), center, r):
		Hit.deal(enemy.health, dmg, stats.crit_chance if stats else 0.0, self, Hit.ULTIMATE)
		if _radiance:
			_radiance.hit(enemy, Radiance.PULSE)
	BurstFx.spawn(Hit.world(get_tree()), center, {"color": color, "core_color": Color(1, 1, 0.92), "radius": r,
		"lifetime": 0.6, "rings": rings, "fill": 0.35, "sparks": 26, "embers": 16, "height": 50.0})
	Feedback.shake(get_tree(), shake)


func _tint(c: Color) -> void:
	var visual := _owner.get_node_or_null(^"Visual") as CanvasItem
	if visual:
		visual.modulate = c


func _draw() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	if is_ready():  # subtle readiness glow at the feet
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, CameraTilt.GROUND))
		draw_arc(Vector2.ZERO, 44.0 + 4.0 * sin(t * 5.0), 0.0, TAU, 40, Color(color, 0.6), 3.0)
		draw_set_transform(Vector2.ZERO)
		return
	if not is_active():
		return
	var k := clampf(active_left / 0.6, 0.0, 1.0)  # fades out at the end
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, CameraTilt.GROUND))
	draw_circle(Vector2.ZERO, 70.0, Color(color, 0.18 * k))
	draw_arc(Vector2.ZERO, 70.0 + 8.0 * sin(t * 8.0), 0.0, TAU, 48, Color(color, 0.8 * k), 4.0)
	draw_set_transform(Vector2.ZERO)
	var halo := Vector2(0, -124)
	draw_circle(Vector2(0, -60), 64.0, Color(color, 0.12 * k))
	draw_arc(halo, 22.0, 0.0, TAU, 32, Color(1, 0.95, 0.7, 0.9 * k), 3.0)
	for i in 8:  # rotating light rays
		var a := t * 1.5 + TAU * i / 8.0
		var d := Vector2(cos(a), sin(a) * 0.6)
		draw_line(Vector2(0, -60) + d * 40.0, Vector2(0, -60) + d * (90.0 + 15.0 * sin(t * 6.0 + i)), Color(color, 0.35 * k), 3.0)
	for i in 6:  # rising sparks
		var phase := fmod(t * 0.8 + i / 6.0, 1.0)
		draw_circle(Vector2(sin(i * 2.4 + t) * 30.0, -20.0 - 120.0 * phase), 3.0 * (1.0 - phase) + 1.0, Color(1, 0.95, 0.7, (1.0 - phase) * k))
