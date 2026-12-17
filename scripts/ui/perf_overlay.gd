extends Control
## Detailed performance overlay toggled with F6 (debug; off by default). Frame and physics timings, object
## counts and the current core gameplay values. Text refreshes four times per second.

const FloatingText := preload("res://scripts/visuals/floating_text.gd")
const DeathBurst := preload("res://scripts/visuals/death_burst.gd")
const ImpactFlash := preload("res://scripts/visuals/impact_flash.gd")

@export var session: CombatSession
@export var shown := false
@export var toggle_key := KEY_F6
@export_range(0.05, 2.0, 0.05, "suffix:s") var refresh_interval := 0.25

var _lines := PackedStringArray()
var _frames := 0
var _frame_sum := 0.0
var _frame_worst := 0.0
var _since := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_process(shown)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.physical_keycode == toggle_key:
		shown = not shown
		set_process(shown)
		_frames = 0
		_frame_sum = 0.0
		_frame_worst = 0.0
		_lines.clear()
		queue_redraw()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_frames += 1
	_frame_sum += delta
	_frame_worst = maxf(_frame_worst, delta)
	_since += delta
	if _since < refresh_interval or session == null:
		return
	_since = 0.0
	_lines = _collect()
	_frames = 0
	_frame_sum = 0.0
	_frame_worst = 0.0
	queue_redraw()


func _collect() -> PackedStringArray:
	var player := session.player
	var weapon: ProjectileWeapon = player.get(&"weapon")
	var spawner := session.spawner
	var vfx := FloatingText.live + DeathBurst.live + ImpactFlash.live
	return PackedStringArray([
		"FPS %d   frame %.2f ms avg, %.2f ms worst" % [Engine.get_frames_per_second(),
			_frame_sum / maxi(_frames, 1) * 1000.0, _frame_worst * 1000.0],
		"physics %.2f ms/tick   draw calls %d   nodes %d" % [
			Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.OBJECT_NODE_COUNT)],
		"enemies %d   projectiles %d   effects %d (numbers %d)" % [spawner.active.size(), Projectile.live, vfx,
			FloatingText.live],
		"player speed %d px/s (now %d)   enemy speed %d px/s ±%d%%" % [player.get(&"speed"), player.velocity.length(),
			spawner.enemy_speed(), _enemy_variation(spawner) * 100.0],
		"attack every %.2f s   bolt %d px/s   range %d   count %d" % [weapon.attack_interval, weapon.projectile_speed,
			weapon.attack_range, weapon.projectile_count],
	])


func _enemy_variation(spawner: EnemySpawner) -> float:
	return spawner.active[0].speed_variation if not spawner.active.is_empty() else 0.0


func _draw() -> void:
	if not shown or _lines.is_empty():
		return
	var font := ThemeDB.fallback_font
	var line_h := 18.0
	var box := Rect2(20, 78, 470, _lines.size() * line_h + 10.0)
	draw_rect(box, Color(0, 0, 0, 0.65))
	for i in _lines.size():
		draw_string(font, box.position + Vector2(8, 17 + i * line_h), _lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 13,
			Color(0.85, 1.0, 0.9))
