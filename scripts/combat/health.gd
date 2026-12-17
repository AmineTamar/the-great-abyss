class_name Health
extends Node
## Hit points with post-hit invulnerability and an external immunity flag (e.g. dash).
## Uses simulation time, so grace pauses with the tree. `died` fires once.

signal damaged(amount: float)
signal health_changed(current: float, maximum: float)
signal died

@export var max_health := 100.0
@export_range(0.0, 5.0, 0.05, "suffix:s") var invulnerability_time := 0.0  ## Grace after a landed hit.

var current := 0.0
var immune := false  ## Set by other systems (e.g. dash); blocks all damage while true.
var god_mode := false  ## Debug invulnerability, independent of `immune`.
var last_hit_critical := false  ## True while `damaged` is emitted for a critical hit (for visuals).
var last_hit_kind := 0  ## Hit kind (see Hit) while `damaged` is emitted.
var _grace_left := 0.0
var _dead := false


func _ready() -> void:
	current = max_health
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	_grace_left -= delta
	if _grace_left <= 0.0:
		_grace_left = 0.0
		set_physics_process(false)


func is_dead() -> bool:
	return _dead


func is_invulnerable() -> bool:
	return immune or god_mode or _grace_left > 0.0


## Applies damage unless dead or invulnerable. Returns true if it landed.
func take_damage(amount: float) -> bool:
	if _dead or amount <= 0.0 or is_invulnerable():
		return false
	current = maxf(current - amount, 0.0)
	if invulnerability_time > 0.0:
		_grace_left = invulnerability_time
		set_physics_process(true)
	damaged.emit(amount)
	health_changed.emit(current, max_health)
	if current <= 0.0:
		_dead = true
		died.emit()
	return true


## Restores up to `amount` (never above the maximum, never when dead).
func heal(amount: float) -> void:
	if _dead or amount <= 0.0 or current >= max_health:
		return
	current = minf(current + amount, max_health)
	health_changed.emit(current, max_health)


## Changes the maximum, keeping current health within it.
func set_max_health(value: float) -> void:
	max_health = maxf(value, 1.0)
	current = minf(current, max_health)
	health_changed.emit(current, max_health)


## Sets current health directly (debug), never killing.
func set_health(value: float) -> void:
	if _dead:
		return
	current = clampf(value, 1.0, max_health)
	health_changed.emit(current, max_health)


## Dies immediately, ignoring invulnerability (self-destruct, debug clear).
func kill() -> void:
	if _dead:
		return
	current = 0.0
	_dead = true
	health_changed.emit(current, max_health)
	died.emit()
