class_name Dash
extends Node
## Directional dash for a CharacterBody2D: covers `distance` over `duration` in a locked direction,
## ends at the first collision. `max_charges` charges (1 by default); a used charge starts the cooldown on
## activation, and charges recharge one at a time.
## The owner decides when to start it and calls physics_update() once per physics tick.

signal started(direction: Vector2)
signal ended(blocked: bool)

const EPSILON := 1e-5  ## Absorbs float drift when summing fixed physics steps.

@export_range(0.0, 400.0, 1.0, "or_greater", "suffix:px") var distance := 230.0
@export_range(0.01, 1.0, 0.01, "or_greater", "suffix:s") var duration := 0.18
@export_range(0.0, 10.0, 0.05, "or_greater", "suffix:s") var cooldown := 1.8

var direction := Vector2.DOWN  ## Locked while active.
var cooldown_scale := 1.0  ## Run modifier (Quickstep); the cooldown used is cooldown × this.
var max_charges := 1  ## Run modifier (Twin Step).
var charges := 1
var _time_left := 0.0
var _cooldown_left := 0.0


func is_active() -> bool:
	return _time_left > 0.0


func is_ready() -> bool:
	return not is_active() and charges > 0


func effective_cooldown() -> float:
	return cooldown * cooldown_scale


func cooldown_left() -> float:
	return _cooldown_left if _cooldown_left > EPSILON else 0.0


## Starts the dash if ready. Returns false while active or cooling down.
func try_start(dir: Vector2) -> bool:
	if not is_ready() or dir == Vector2.ZERO:
		return false
	direction = dir.normalized()
	_time_left = duration
	charges -= 1
	if _cooldown_left <= EPSILON:
		_cooldown_left = effective_cooldown()
	started.emit(direction)
	return true


## Advances the cooldown and, while active, moves the body. The last step is clamped to the
## remaining duration, so the distance does not depend on the physics tick rate.
func physics_update(body: CharacterBody2D, delta: float) -> void:
	if is_active():
		var step := minf(delta, _time_left)
		_time_left -= step
		body.velocity = direction * (distance / duration)
		if body.move_and_collide(body.velocity * step):
			_finish(true)  # blocked: remaining distance is dropped
		elif _time_left <= EPSILON:
			_finish(false)
	if charges < max_charges:
		_cooldown_left = maxf(_cooldown_left - delta, 0.0)
		if _cooldown_left <= EPSILON:
			charges += 1
			_cooldown_left = effective_cooldown() if charges < max_charges else 0.0
	else:
		charges = max_charges
		_cooldown_left = 0.0


func _finish(blocked: bool) -> void:
	_time_left = 0.0
	ended.emit(blocked)
