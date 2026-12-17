extends Node2D
## Ground aim indicator for a ProjectileWeapon: a ring around the owner's feet and a wedge outside it
## pointing along the next attack direction (mint = AUTO, gold = MANUAL, dimmed when AUTO has no target),
## plus a ring under the automatic target and an optional marker above it.
## The ring's back half lies on the ground layer behind the feet; its front half and the wedge are drawn
## above bodies so enemies never hide them. The direction is read every frame (no tick lag). Visual only.

@export var weapon: ProjectileWeapon
@export var auto_color := Color(0.4, 1.0, 0.72)
@export var manual_color := Color(1.0, 0.82, 0.25)
@export_range(0.0, 1.0, 0.01) var no_target_alpha := 0.35
@export var outline_color := Color(0.03, 0.05, 0.07, 0.85)  ## Dark edge for contrast on any background.
@export var constant_screen_size := true  ## Sizes stay steady on screen when zooming out (never shrink when zooming in).
@export var reference_zoom := 0.766  ## Zoom at which sizes are given in screen pixels (the default camera zoom).

@export_group("Ring")
@export var ring_radius := 38.0
@export var ring_width := 3.5
@export_range(0.0, 1.0, 0.01) var ring_alpha := 0.9
@export var ring_outline_width := 1.5  ## Dark edge on each side of the ring.

@export_group("Arrow")
@export var arrow_gap := 5.0  ## Distance from the ring to the wedge base.
@export var arrow_length := 44.0
@export var arrow_width := 50.0
@export_range(0.0, 0.6, 0.01) var arrow_notch := 0.2  ## Back notch depth as a fraction of the length (0 = triangle).
@export var arrow_outline_width := 3.0

@export_group("Target")
@export var show_target := true  ## Ring under the automatic target.
@export var target_ring_radius := 26.0
@export var target_ring_width := 2.5
@export var show_target_marker := false  ## Triangle above the automatic target.
@export var target_marker_height := 70.0  ## Marker height above the target's feet.
@export var target_marker_size := 9.0

@export_group("Debug")
@export var show_debug_line := false  ## Dashed line along the aim direction.

var _overlay := Node2D.new()
var _time := 0.0


func _ready() -> void:
	z_index = -1  # ground layer: above the floor, below bodies
	_overlay.top_level = true
	_overlay.z_index = 40
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	_overlay.queue_redraw()


func _is_manual() -> bool:
	return weapon.manual_direction != Vector2.ZERO


func _color() -> Color:
	var c := manual_color if _is_manual() else auto_color
	if not weapon.has_aim:
		c.a *= no_target_alpha
	return c


func _px() -> float:  # world units per indicator pixel
	var cam := get_viewport().get_camera_2d()
	if constant_screen_size and cam:
		return 1.0 / minf(cam.zoom.x, reference_zoom)
	return 1.0 / reference_zoom


func _has_target() -> bool:
	return not _is_manual() and is_instance_valid(weapon.target)


## Ground-space arc of the ring at `at` on `canvas` (squashed by the camera tilt), over a dark edge.
func _ring_arc(canvas: CanvasItem, at: Vector2, from: float, to: float) -> void:
	var k := _px()
	var color := _color()
	canvas.draw_set_transform(at, 0.0, Vector2(1.0, CameraTilt.GROUND))
	canvas.draw_arc(Vector2.ZERO, ring_radius * k, from, to, 32, Color(outline_color, outline_color.a * color.a),
		(ring_width + ring_outline_width * 2.0) * k, true)
	canvas.draw_arc(Vector2.ZERO, ring_radius * k, from, to, 32, Color(color, color.a * ring_alpha), ring_width * k, true)
	canvas.draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	if weapon == null:
		return
	_ring_arc(self, Vector2.ZERO, PI, TAU)  # back half, behind the feet
	if show_target and _has_target():
		var at := weapon.target.global_position - global_position
		var pulse := 1.0 + 0.08 * sin(_time * 10.0)
		draw_set_transform(at, 0.0, Vector2(1.0, CameraTilt.GROUND))
		draw_arc(Vector2.ZERO, target_ring_radius * pulse, 0.0, TAU, 40, auto_color, target_ring_width * _px(), true)
		draw_set_transform(Vector2.ZERO)
	if show_debug_line:
		var origin := Vector2(0, -weapon.projectile_height)
		draw_dashed_line(origin, origin + weapon.current_direction() * weapon.attack_range, Color(_color(), 0.6),
			1.5 * _px(), 8.0 * _px())


func _draw_overlay() -> void:  # above bodies: front half of the ring, the wedge and the target marker
	if weapon == null:
		return
	var at := global_position
	_ring_arc(_overlay, at, 0.0, PI)
	var k := _px()
	var color := _color()
	var g := CameraTilt.GROUND
	var aim := weapon.current_direction()
	var dir := Vector2(aim.x, aim.y / g).normalized()  # screen direction -> ground plane
	var side := dir.orthogonal()
	var base := dir * (ring_radius + arrow_gap) * k
	var tip := base + dir * arrow_length * k
	var wedge := PackedVector2Array([tip, base + side * arrow_width * 0.5 * k, base + dir * arrow_length * arrow_notch * k,
		base - side * arrow_width * 0.5 * k])
	_overlay.draw_set_transform(at, 0.0, Vector2(1.0, g))
	_overlay.draw_colored_polygon(wedge, color)
	wedge.append(tip)
	_overlay.draw_polyline(wedge, Color(outline_color, outline_color.a * color.a), arrow_outline_width * k, true)
	_overlay.draw_set_transform(Vector2.ZERO)
	if show_target_marker and target_marker_height > 0.0 and _has_target():
		var bob := 3.0 * sin(_time * 6.0)
		var p := weapon.target.global_position + Vector2(0, -target_marker_height + bob)
		var s := target_marker_size * k
		var tri := PackedVector2Array([p, p + Vector2(-s, -s * 1.2), p + Vector2(s, -s * 1.2)])
		_overlay.draw_colored_polygon(tri, auto_color)
		tri.append(p)
		_overlay.draw_polyline(tri, outline_color, 2.0 * k, true)
