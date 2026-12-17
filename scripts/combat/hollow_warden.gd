extends Enemy
## The Hollow Warden (first boss, placeholder). Emerges from the ground during its spawn warning, then fights
## one-on-one. Between attacks it walks toward the target; if left far behind it sinks and re-emerges nearby.
## Attacks (each with a wind-up and a recovery window):
##   CHARGE   telegraphed lane that tracks, locks, then a rush (phase 2: two, phase 3: three in a row).
##   WAVE     expanding shockwaves to dash through (more rings in later phases, gaps in the desperation attack).
##   BARRAGE  rings of shots, each with a gap to slip through (more volleys later).
##   TRAIL    delayed explosions dropped on the target's recent positions; keep moving.
##   SUMMON   phase 2+: a small group of minions (capped).
##   ECLIPSE  phase 3 desperation: rotating spiral arms of shots, then a gapped shockwave.
## Phase 2 below `phase_two_ratio`, phase 3 (enrage) below `phase_three_ratio`; each transition is an
## invulnerable transformation that ends with a shockwave.

signal phase_changed(phase: int)

enum State { WALK, WINDUP, ACTION, RECOVER, TRANSFORM, SINK, RISE }
enum Attack { CHARGE, WAVE, BARRAGE, TRAIL, SUMMON, ECLIPSE }

@export var walk_time := 1.6
@export_range(0.1, 1.0, 0.05) var phase_two_ratio := 0.5
@export_range(0.05, 1.0, 0.05) var phase_three_ratio := 0.2
@export var charge_speed := 760.0
@export var charge_time := 0.55
@export var charge_damage := 30.0
@export var shot_damage := 14.0
@export var shot_speed := 270.0
@export var wave_damage := 22.0
@export var trail_damage := 24.0
@export var summon_cap := 5
@export var summon_scenes: Array[PackedScene] = []
@export var far_distance := 650.0  ## Beyond this for a moment, it sinks and re-emerges near the target.
@export var eclipse_interval := 18.0

var spawner: EnemySpawner  ## For summons (set by the wave director).
var phase := 1
var state := State.WALK
var attack: int = Attack.CHARGE
var _left := 1.2
var _dir := Vector2.RIGHT
var _lane: DangerZone
var _last := -1
var _base_contact := 0.0
var _steps := 0  ## Remaining steps of a multi-step action.
var _charges_left := 0  ## Chained charges still to come.
var _step_left := 0.0
var _combo := -1  ## Follow-up attack after recovery.
var _pending_phase := 0
var _far_time := 0.0
var _eclipse_left := 0.0
var _spiral := 0.0
var _summons: Array[Enemy] = []
var _summon_ready := 0.0


func _ready() -> void:
	super()
	_base_contact = contact_damage
	health.health_changed.connect(_on_health_changed)


func _activate() -> void:
	super()
	add_to_group(&"boss")
	Feedback.shake(get_tree(), 0.6)
	Sfx.play(get_tree(), &"roar", 3.0)


## Phase timing factor: everything speeds up in later phases.
func _k() -> float:
	return [1.0, 1.0, 0.8, 0.65][phase]


func windup_progress() -> float:
	if state == State.TRANSFORM:
		return 1.0
	return 1.0 - clampf(_left / _windup_time(), 0.0, 1.0) if state == State.WINDUP else 0.0


func is_vulnerable() -> bool:
	return not health.immune


func _act(delta: float, to_target: Vector2, dist: float) -> void:
	_left -= delta
	_eclipse_left -= delta
	_summon_ready -= delta
	match state:
		State.WALK:
			_steer(_pursue(to_target, dist, 170.0, 80.0), delta)
			_far_time = _far_time + delta if dist > far_distance else 0.0
			if _far_time > 1.2:
				_sink()
			elif _pending_phase > phase:
				_transform()
			elif _left <= 0.0:
				_begin(Attack.ECLIPSE if phase == 3 and _eclipse_left <= 0.0 else _pick())
		State.WINDUP:
			velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-10.0 * delta))
			if attack == Attack.CHARGE:
				if _left > 0.3 * _k() and dist > 1.0:
					_dir = to_target / dist
				if is_instance_valid(_lane):
					_lane.direction = _dir
					_lane.global_position = global_position
			if _left <= 0.0:
				_execute()
		State.ACTION:
			_action(delta)
		State.RECOVER:
			velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-8.0 * delta))
			if _left <= 0.0:
				if _pending_phase > phase:
					_transform()
				elif _combo >= 0:
					var next := _combo
					_combo = -1
					_begin(next)
				else:
					state = State.WALK
					_left = walk_time * _k()
		State.TRANSFORM:
			velocity = Vector2.ZERO
			if _left <= 0.0:
				health.immune = false
				contact_damage = _base_contact
				_wave(0.0, 0.0, 380.0)
				state = State.WALK
				_left = 0.8
				if phase == 3:
					_eclipse_left = 0.0  # the desperation attack follows immediately
		State.SINK:
			velocity = Vector2.ZERO
			modulate.a = clampf(_left / 0.5, 0.0, 1.0)
			if _left <= 0.0:
				_reappear()
		State.RISE:
			velocity = Vector2.ZERO
			modulate.a = 1.0 - clampf(_left / 0.7, 0.0, 1.0)
			if _left <= 0.0:
				modulate.a = 1.0
				health.immune = false
				contact_damage = _base_contact
				state = State.WALK
				_left = 0.6


func _pick() -> int:
	var options: Array[int] = [Attack.CHARGE, Attack.WAVE, Attack.BARRAGE, Attack.TRAIL]
	if phase >= 2 and _summon_ready <= 0.0 and _alive_summons() < 2:
		options.append(Attack.SUMMON)
	options.erase(_last)
	return options.pick_random()


func _windup_time() -> float:
	var base: float = [1.0, 0.9, 0.85, 0.6, 0.8, 1.6][attack]
	return base * (_k() if attack != Attack.ECLIPSE else 1.0)


func _begin(a: int, chained := false) -> void:
	attack = a
	_last = a
	state = State.WINDUP
	_left = _windup_time()
	if a == Attack.CHARGE and not chained:
		_charges_left = phase - 1  # extra charges in later phases
	if a == Attack.CHARGE:
		_dir = (target.global_position - global_position).normalized() if target else Vector2.RIGHT
		_lane = DangerZone.new()
		_lane.shape = DangerZone.Shape.LANE
		_lane.radius = 58.0
		_lane.length = charge_speed * charge_time
		_lane.delay = _left
		_lane.source = self
		_world().add_child(_lane)
		_lane.global_position = global_position
	elif a == Attack.ECLIPSE:
		_eclipse_left = eclipse_interval
		var session := get_tree().get_first_node_in_group(&"combat_session")
		if session:
			session.call(&"announce", "ABYSSAL ECLIPSE", 2.0)
		Sfx.play(get_tree(), &"roar", 0.0, 1.3)
	elif a == Attack.WAVE or a == Attack.BARRAGE:
		Sfx.play(get_tree(), &"rise", -6.0, 0.6)


func _execute() -> void:
	state = State.ACTION
	match attack:
		Attack.CHARGE:
			_left = charge_time
			contact_damage = charge_damage
			Sfx.play(get_tree(), &"shock", -4.0, 0.7)
		Attack.WAVE:
			_steps = phase
			_step_left = 0.0
		Attack.BARRAGE:
			_steps = 1 + phase
			_step_left = 0.0
		Attack.TRAIL:
			_steps = 4 + 2 * phase
			_step_left = 0.0
		Attack.SUMMON:
			_summon()
			_recover(0.9)
		Attack.ECLIPSE:
			_left = 4.0
			_step_left = 0.0


## Multi-step attacks run here, one step every `_step_left`.
func _action(delta: float) -> void:
	if attack == Attack.CHARGE:
		velocity = _dir * charge_speed
		if _left <= 0.0 or get_slide_collision_count() > 0:
			contact_damage = _base_contact
			if _charges_left > 0:  # chained charge: short re-aim
				_charges_left -= 1
				_begin(Attack.CHARGE, true)
				_left = 0.55
				_lane.delay = _left
			else:
				_recover(1.2)
		return
	velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-10.0 * delta))
	_step_left -= delta
	if attack == Attack.ECLIPSE:
		_spiral += 1.1 * delta
		if _step_left <= 0.0:
			_step_left = 0.15
			for arm in 3:
				_shot(Vector2.RIGHT.rotated(_spiral + TAU * arm / 3.0), 230.0)
		if _left <= 0.0:
			_wave(randf() * TAU, 1.2, 420.0)
			_recover(2.4)  # long exposed recovery after the desperation attack
		return
	if _step_left > 0.0:
		return
	match attack:
		Attack.WAVE:
			_wave(0.0, 0.0, 360.0 + 40.0 * phase)
			_step_left = 0.75 * _k()
		Attack.BARRAGE:
			var count := 18 + 4 * phase
			var gap := randf() * TAU
			for i in count:
				var a := gap + TAU * (i + 0.5) / count
				if absf(angle_difference(a, gap)) > 0.45:  # leave a gap ≈ 50° wide
					_shot(Vector2.RIGHT.rotated(a), shot_speed)
			_step_left = 0.55 * _k()
		Attack.TRAIL:
			if target:
				var zone := DangerZone.new()
				zone.radius = 85.0
				zone.delay = 1.0
				zone.damage = trail_damage
				zone.target = target
				zone.target_health = target_health
				_world().add_child(zone)
				zone.global_position = target.global_position
			_step_left = 0.3 * _k()
	_steps -= 1
	if _steps <= 0:
		if phase >= 2 and attack != Attack.TRAIL and randf() < 0.5:
			_combo = Attack.TRAIL if attack == Attack.BARRAGE else Attack.BARRAGE
		_recover(1.0)


func _recover(time: float) -> void:
	state = State.RECOVER
	_left = time * _k()


func _transform() -> void:
	phase = _pending_phase
	state = State.TRANSFORM
	_left = 1.6
	health.immune = true
	contact_damage = 0.0
	if is_instance_valid(_lane):
		_lane.queue_free()
	phase_changed.emit(phase)
	Feedback.shake(get_tree(), 0.8)
	Sfx.play(get_tree(), &"roar", 3.0, 0.85 if phase == 2 else 0.7)
	var session := get_tree().get_first_node_in_group(&"combat_session")
	if session:
		session.call(&"announce", "THE WARDEN TRANSFORMS" if phase == 2 else "THE WARDEN ENRAGES", 2.0)


func _sink() -> void:
	state = State.SINK
	_left = 0.5
	_far_time = 0.0
	health.immune = true
	contact_damage = 0.0


func _reappear() -> void:
	if target:
		for i in 12:
			var p := target.global_position + Vector2.RIGHT.rotated(randf() * TAU) * 380.0
			if flow == null or flow.is_reachable(p):
				global_position = p
				break
	state = State.RISE
	_left = 0.7
	Sfx.play(get_tree(), &"roar", -4.0, 1.2)


func _shot(dir: Vector2, speed_px: float) -> void:
	var shot := EnemyShot.new()
	shot.direction = dir
	shot.speed = speed_px
	shot.damage = shot_damage
	shot.max_range = 950.0
	shot.target = target
	shot.target_health = target_health
	_world().add_child(shot)
	shot.global_position = global_position


func _wave(gap_angle: float, gap_width: float, wave_speed: float) -> void:
	var wave := HostileWave.new()
	wave.speed = wave_speed
	wave.damage = wave_damage
	wave.gap_angle = gap_angle
	wave.gap_width = gap_width
	wave.target = target
	wave.target_health = target_health
	_world().add_child(wave)
	wave.global_position = global_position
	Feedback.shake(get_tree(), 0.25)
	Sfx.play(get_tree(), &"shock", -2.0, 0.6)


func _alive_summons() -> int:
	for i in range(_summons.size() - 1, -1, -1):  # freed summons cannot pass through a typed lambda
		if not is_instance_valid(_summons[i]) or _summons[i].health.is_dead():
			_summons.remove_at(i)
	return _summons.size()


func _summon() -> void:
	_summon_ready = 14.0
	if spawner == null or summon_scenes.is_empty():
		return
	var count := mini(3 + phase, summon_cap - _alive_summons())
	for i in count:
		var p := global_position + Vector2.RIGHT.rotated(TAU * i / count) * 120.0
		if flow and not flow.is_reachable(p):
			continue
		_summons.append(spawner.spawn_at(p, 0.7, summon_scenes.pick_random()))


func _on_health_changed(current: float, maximum: float) -> void:
	if current <= 0.0:
		return
	if current <= maximum * phase_three_ratio:
		_pending_phase = 3
	elif current <= maximum * phase_two_ratio:
		_pending_phase = maxi(_pending_phase, 2)
