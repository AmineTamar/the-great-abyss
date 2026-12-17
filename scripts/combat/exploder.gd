extends Enemy
## Exploder: pursues, and within `trigger_range` stops and arms a warning circle; after `fuse` it explodes,
## damaging the target if still inside, and dies without a reward. Killing it first cancels the blast.

@export var trigger_range := 85.0
@export_range(0.3, 3.0, 0.05, "suffix:s") var fuse := 1.0
@export var blast_radius := 105.0
@export var blast_damage := 26.0

var _armed := false


func _act(delta: float, to_target: Vector2, dist: float) -> void:
	if _armed:
		_steer(Vector2.ZERO, delta)
		modulate = Color(1.6, 1.3, 1.0) if fmod(Time.get_ticks_msec() / 90.0, 2.0) < 1.0 else Color.WHITE
		return
	_steer(_pursue(to_target, dist, hold_distance, hold_distance), delta)
	if dist <= trigger_range:
		_armed = true
		var zone := DangerZone.new()
		zone.radius = blast_radius * (1.2 if elite else 1.0)
		zone.delay = fuse
		zone.damage = blast_damage * (elite_damage_mult if elite else 1.0)
		zone.target = target
		zone.target_health = target_health
		zone.source = self
		zone.detonated.connect(self_destruct)
		_world().add_child(zone)
		zone.global_position = global_position
