class_name CrowdGrid
extends RefCounted
## Uniform spatial hash for cheap soft separation between many agents. Rebuild once per tick: it snapshots
## positions, so every agent separates from the same state regardless of update order. Queries visit only
## the cells within the radius (no all-pairs comparisons); any radius works with any `cell_size`.

var cell_size := 40.0
var crowding := 0.0  ## From the last separation() call: weight of neighbours ahead (blocking the way).
var _cells := {}  # Vector2i -> Array of indices into _agents/_pos
var _agents: Array[Node2D] = []
var _pos := PackedVector2Array()


func rebuild(agents: Array) -> void:
	_cells.clear()
	_agents.assign(agents)
	_pos.resize(agents.size())
	for i in agents.size():
		var p: Vector2 = agents[i].global_position
		_pos[i] = p
		var c := Vector2i(floori(p.x / cell_size), floori(p.y / cell_size))
		var bucket = _cells.get(c)
		if bucket == null:
			_cells[c] = [i]
		else:
			bucket.append(i)


## Push away from agents closer than `radius`. Per neighbour, with t = 1 - distance / radius, the weight is
## t + overlap_push × t³: gentle near the edge, much stronger when bodies overlap deeply. Neighbours lying
## ahead along `heading` (unit vector, optional) also add to `crowding`, scaled by how directly ahead they are.
func separation(agent: Node2D, radius: float, overlap_push := 0.0, heading := Vector2.ZERO) -> Vector2:
	var p := agent.global_position
	var span := ceili(radius / cell_size)
	var cx := floori(p.x / cell_size)
	var cy := floori(p.y / cell_size)
	var radius_sq := radius * radius
	var push := Vector2.ZERO
	crowding = 0.0
	for y in range(cy - span, cy + span + 1):
		for x in range(cx - span, cx + span + 1):
			var bucket = _cells.get(Vector2i(x, y))
			if bucket == null:
				continue
			for j: int in bucket:
				var other := _agents[j]
				if other == agent:
					continue
				var d := p - _pos[j]
				var dist_sq := d.length_squared()
				if dist_sq >= radius_sq:
					continue
				var dist := sqrt(dist_sq)
				if dist < 0.01:  # exactly stacked: split in opposite directions by identity
					var flip := 1.0 if agent.get_instance_id() < other.get_instance_id() else -1.0
					d = Vector2.RIGHT.rotated(float((agent.get_instance_id() ^ other.get_instance_id()) % 628) * 0.01) * flip
					dist = 1.0
				var t := 1.0 - dist / radius
				var weight := t + overlap_push * t * t * t
				push += d / dist * weight
				crowding += weight * maxf(-d.dot(heading) / dist, 0.0)
	return push
