extends Node2D
## Perspective comparison experiment.
## Logical world: x/y = ground plane, z = height (up). Rendered as an orthographic
## camera pitched ANGLES[i] degrees below horizontal: screen = (x, y*sin - z*cos).
## Physics runs on the logical ground plane (hidden layer), so map, speed and
## collisions are identical in every perspective.

const ANGLES := [35.0, 45.0, 60.0]
const SPEED := 260.0
const W := 2400.0
const SOUTH := 3200.0
const ABYSS_Z := -2100.0
const ZOOM_DEFAULT := 0.75
const FOG := Color(0.05, 0.07, 0.12)
const RIVER := Vector2(380, 470)          # river x0, x1
const POOL := Vector3(425, 1620, 115)     # x, y, radius
const TREE_TEX := preload("res://prototypes/perspective_test/assets/tree_01.png")
const ROCK_TEX := preload("res://prototypes/perspective_test/assets/rock_01.png")
const GRASS_TEX := preload("res://prototypes/perspective_test/assets/grass_01.png")
const TREE_ANCHOR := Vector2(560, 1110)   # trunk base centre in source pixels
const ROCK_ANCHOR := Vector2(767, 840)    # footprint centre in source pixels
const TREE_SCALE := 220.0 / 1217.0        # ~220 units tall (player is ~46)
const ROCK_SCALE := 90.0 / 1417.0         # ~90 units wide at sc = 1
const GRASS_TILE := 300.0                 # world units per grass texture repeat
const CLIFF_TEX := preload("res://prototypes/perspective_test/assets/cliff_01.png")
const DIRT_TEX := preload("res://prototypes/perspective_test/assets/dirt_01.png")
const CLIFF_PPU := 2.06                   # cliff source px per world unit (~1055-unit repeat)
const CLIFF_V := Vector3(34, 130, 688)    # rows: first opaque (below stray specks), first rock-only, last opaque
const DIRT_TILE := 230.0
const PATH_HW := 50.0                     # strip half width incl. soft edge
const STAIRS_TEX := preload("res://prototypes/perspective_test/assets/stairs_01.png")
const STAIRS_SRC := Rect2(48, 54, 416, 916)   # opaque stair art
const STAIRS_STEPS := 11
const VEG_TEX := preload("res://prototypes/perspective_test/assets/vegetation_01.png")
const VEG := [  # [sheet region, ground anchor in sheet px, height in world units, shadow radius]
	[Rect2(30, 80, 732, 580), Vector2(430, 560), 42.0, 16.0],     # fern
	[Rect2(952, 284, 270, 196), Vector2(1075, 462), 18.0, 8.0],   # grass tuft
	[Rect2(1510, 137, 570, 440), Vector2(1790, 548), 40.0, 19.0], # flowering bush
]
const VEG_SHADER := "shader_type canvas_item;\nvoid fragment() { COLOR.a = smoothstep(0.35, 0.7, COLOR.a); }"  # trims the sheet's faint yellow fringe
const PATH_SHADER := """
shader_type canvas_item;
uniform sampler2D dirt : repeat_enable, filter_linear_mipmap;
uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec4 fog_color;
varying vec4 vc;
void vertex() { vc = COLOR; }
void fragment() {
	vec2 w = UV;
	float n = texture(noise, w * 0.8).r;
	float m = texture(noise, w * 0.17 + vec2(0.37, 0.71)).r;
	vec3 col = mix(texture(dirt, w).rgb, texture(dirt, w * 0.57 + vec2(0.31, 0.77)).rgb, smoothstep(0.35, 0.65, m));
	col *= 0.88 + 0.24 * m;
	float edge = 0.6 + (n - 0.5) * 0.45;
	float a = (1.0 - smoothstep(edge - 0.25, edge + 0.05, abs(vc.r * 2.0 - 1.0))) * vc.g;
	COLOR = vec4(mix(col, fog_color.rgb, vc.b), a);
}
"""

var terraces := [
	{y0 = 0.0, y1 = 1500.0, z = 0.0, col = Color(0.33, 0.52, 0.27)},
	{y0 = 1500.0, y1 = 2500.0, z = -300.0, col = Color(0.29, 0.46, 0.28)},
	{y0 = 2500.0, y1 = SOUTH, z = -660.0, col = Color(0.30, 0.40, 0.31)},
]
var stairs := [
	{x0 = 1100.0, x1 = 1240.0, y0 = 1500.0, y1 = 1860.0, z0 = 0.0, z1 = -300.0, n = 12},
	{x0 = 1700.0, x1 = 1840.0, y0 = 2500.0, y1 = 2900.0, z0 = -300.0, z1 = -660.0, n = 12},
]
var paths := [
	[[Vector2(1500, 40), Vector2(1350, 300), Vector2(1600, 650), Vector2(1550, 900), Vector2(1200, 1100), Vector2(1170, 1500)],
	 [Vector2(1600, 650), Vector2(1760, 520)]],
	[[Vector2(1170, 1860), Vector2(1300, 2050), Vector2(1650, 2200), Vector2(1770, 2500)],
	 [Vector2(1300, 2050), Vector2(950, 2110), Vector2(800, 2100), Vector2(650, 2080)]],
	[[Vector2(1770, 2900), Vector2(1450, 2990), Vector2(1120, 3100), Vector2(850, 3170)]],
]
var falls := [
	{x0 = RIVER.x, x1 = RIVER.y, y = 1500.0, zt = 0.0, zb = -300.0, fade = false},
	{x0 = RIVER.x, x1 = RIVER.y, y = 2500.0, zt = -300.0, zb = -660.0, fade = false},
	{x0 = RIVER.x, x1 = RIVER.y, y = SOUTH, zt = -660.0, zb = ABYSS_Z, fade = true},
]

var pitch := 45.0
var s := 0.0
var c := 0.0
var angle_i := 0  # 35° is the approved default
var zoom := ZOOM_DEFAULT
var t_anim := 0.0
var vis_z := 0.0
var facing := Vector2.DOWN
var rng := RandomNumberGenerator.new()

var terrain: Node2D
var falls_node: Node2D
var objects: Node2D
var logic: Node2D
var objs: Array[Node2D] = []
var cv: CanvasItem
var body: CharacterBody2D
var pnode: Node2D
var cam: Camera2D
var hud: Label
var shadows_node: Node2D
var shadow_tex: GradientTexture2D
var paths_node: Node2D
var path_fade := [[[true, false], [true, true]], [[false, false], [true, true]], [[false, true]]]  # [start, end] per path
var spires := []
var taken: Array[Vector2] = []
var blocked := []


func _ready() -> void:
	RenderingServer.set_default_clear_color(FOG)
	rng.seed = 1337
	terrain = _layer(-10)
	falls_node = _layer(-5)
	shadows_node = _layer(-4)
	paths_node = _layer(-9)
	var nt := NoiseTexture2D.new()
	nt.seamless = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.02
	nt.noise = fn
	var pm := ShaderMaterial.new()
	pm.shader = Shader.new()
	pm.shader.code = PATH_SHADER
	pm.set_shader_parameter("dirt", DIRT_TEX)
	pm.set_shader_parameter("noise", nt)
	pm.set_shader_parameter("fog_color", FOG)
	paths_node.material = pm
	paths_node.draw.connect(_draw_paths)
	objects = _layer(0)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	terrain.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	shadow_tex = GradientTexture2D.new()
	shadow_tex.fill = GradientTexture2D.FILL_RADIAL
	shadow_tex.fill_from = Vector2(0.5, 0.5)
	shadow_tex.fill_to = Vector2(1.0, 0.5)
	var gr := Gradient.new()
	gr.set_color(0, Color(0, 0, 0, 0.55))
	gr.set_color(1, Color(0, 0, 0, 0))
	gr.add_point(0.55, Color(0, 0, 0, 0.3))
	shadow_tex.gradient = gr
	shadows_node.draw.connect(_draw_shadows)
	terrain.draw.connect(_draw_terrain)
	falls_node.draw.connect(_draw_falls)
	logic = Node2D.new()
	logic.visible = false
	add_child(logic)
	_build_world()
	var start := Vector2(1190, 1300)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pos="):
			start = Vector2(float(a.substr(6).get_slice(",", 0)), float(a.substr(6).get_slice(",", 1)))
	_make_player(start)
	_make_hud()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--angle="):
			angle_i = clampi(int(a.substr(8)), 0, 2)
	_set_angle(angle_i)


func _layer(z: int) -> Node2D:
	var n := Node2D.new()
	n.z_index = z
	add_child(n)
	return n


# ---------- projection & height ----------

func proj(x: float, y: float, z: float) -> Vector2:
	return Vector2(x, y * s - z * c)


func fogc(col: Color, z: float) -> Color:
	var out := col.lerp(FOG, clampf(-z / 2600.0, 0.0, 0.82))
	out.a = col.a
	return out


func terrace_at(y: float) -> int:
	for i in terraces.size():
		if y < terraces[i].y1:
			return i
	return terraces.size() - 1


func step_z(st: Dictionary, k: int) -> float:
	return st.z0 + (st.z1 - st.z0) * float(k + 1) / float(st.n + 1)


func height_at(x: float, y: float) -> float:
	for st in stairs:
		if x >= st.x0 and x <= st.x1 and y >= st.y0 and y < st.y1:
			return step_z(st, clampi(int((y - st.y0) / (st.y1 - st.y0) * st.n), 0, st.n - 1))
	return terraces[terrace_at(y)].z


# ---------- world construction ----------

func _build_world() -> void:
	_seg(Vector2(0, 0), Vector2(W, 0))
	_seg(Vector2(0, 0), Vector2(0, SOUTH))
	_seg(Vector2(W, 0), Vector2(W, SOUTH))
	_seg(Vector2(0, SOUTH), Vector2(W, SOUTH))
	for st in stairs:  # cliff edges with a gap for the stairs, plus stair side walls
		_seg(Vector2(0, st.y0), Vector2(st.x0, st.y0))
		_seg(Vector2(st.x1, st.y0), Vector2(W, st.y0))
		_seg(Vector2(st.x0, st.y0), Vector2(st.x0, st.y1))
		_seg(Vector2(st.x1, st.y0), Vector2(st.x1, st.y1))
		blocked.append(Vector3((st.x0 + st.x1) / 2.0, (st.y0 + st.y1) / 2.0, 260))
	_rect_body(Rect2(RIVER.x, 0, RIVER.y - RIVER.x, SOUTH))
	_circle_body(Vector2(POOL.x, POOL.y), POOL.z)
	blocked.append(Vector3(1190, 1300, 90))

	# Ancient ruins: [ox, oy, oz, w, d, h]
	for p in [Vector2(1780, 400), Vector2(2020, 400), Vector2(1780, 600), Vector2(2020, 600)]:
		_pillar(p.x, p.y, 130.0)
	_pillar(1900, 400, 55.0)
	_ruin(1900, 330, [[0, 0, 0, 230, 26, 70]])
	_ruin(1890, 630, [[0, 0, 0, 100, 44, 28]])
	_ruin(800, 2100, [[-70, 0, 0, 36, 36, 120], [70, 0, 0, 36, 36, 120], [0, 0, 120, 176, 40, 30]])
	var moss := Color(0.5, 0.55, 0.48)
	_pillar(650, 3120, 150.0, moss)
	_pillar(980, 3040, 100.0, moss)
	_pillar(1250, 3160, 45.0, moss)
	_ruin(1400, 3130, [[0, 0, 0, 80, 40, 30]], moss)
	blocked.append_array([Vector3(1900, 500, 250), Vector3(800, 2100, 150), Vector3(1000, 3100, 420)])

	var weights := [1.0, 0.55, 0.25]
	var tries := 0
	var trees := 0
	while trees < 75 and tries < 5000:
		tries += 1
		var x := rng.randf_range(20, W - 20)
		var y := rng.randf_range(20, SOUTH - 30)
		var ti := terrace_at(y)
		if rng.randf() > weights[ti] or not _free(x, y, 150.0):
			continue
		trees += 1
		taken.append(Vector2(x, y))
		var sc := rng.randf_range(0.85, 1.15)
		_add_obj("tree", Vector3(x, y, terraces[ti].z), {sc = sc, flip = rng.randf() < 0.5})
		_circle_body(Vector2(x, y), 16.0 * sc)
	for k in 260:
		var x := rng.randf_range(20, W - 20)
		var y := rng.randf_range(20, SOUTH - 30)
		if not _free(x, y, 75.0):
			continue
		taken.append(Vector2(x, y))
		var sc := rng.randf_range(0.6, 1.5)
		_add_obj("rock", Vector3(x, y, terraces[terrace_at(y)].z), {sc = sc, flip = rng.randf() < 0.5})
		_circle_body(Vector2(x, y), 34.0 * sc)
		if taken.size() > 135:
			break
	_scatter_veg()

	for k in 16:
		var x := rng.randf_range(-700, W + 700)
		if x > 150 and x < 700:
			x += 650
		spires.append({x = x, y = rng.randf_range(3350, 4800), w = rng.randf_range(60, 170), top = rng.randf_range(-1750, -1000)})
	spires.sort_custom(func(a, b): return a.y < b.y)


func _free(x: float, y: float, min_d: float) -> bool:
	var ti := terrace_at(y)
	var t: Dictionary = terraces[ti]
	var p := Vector2(x, y)
	if y > t.y1 - 45 or y < t.y0 + 18:
		return false
	if x > RIVER.x - 50 and x < RIVER.y + 50:
		return false
	if p.distance_to(Vector2(POOL.x, POOL.y)) < POOL.z + 50:
		return false
	for b in blocked:
		if p.distance_to(Vector2(b.x, b.y)) < b.z:
			return false
	for pl in paths[ti]:
		for k in pl.size() - 1:
			if Geometry2D.get_closest_point_to_segment(p, pl[k], pl[k + 1]).distance_to(p) < 60:
				return false
	for q in taken:
		if q.distance_to(p) < min_d:
			return false
	return true


## Vegetation: irregular clusters seeded around tree roots, rocks, path edges and cliff
## edges only, so open ground stays clear. Decorative: no collision bodies.
func _scatter_veg() -> void:
	var seeds: Array[Vector2] = []
	for n in objs:
		var k: String = n.get_meta("k")
		var p: Vector3 = n.get_meta("p")
		if (k == "tree" and rng.randf() < 0.6) or (k == "rock" and rng.randf() < 0.5):
			var a := rng.randf() * TAU
			seeds.append(Vector2(p.x, p.y) + Vector2(cos(a), sin(a)) * rng.randf_range(28.0, 60.0))
	for ti in paths.size():
		for pl in paths[ti]:
			for k in pl.size() - 1:
				var a: Vector2 = pl[k]
				var b: Vector2 = pl[k + 1]
				var steps := int(a.distance_to(b) / 110.0)
				for j in steps:
					if rng.randf() < 0.45:
						var side := 1.0 if rng.randf() < 0.5 else -1.0
						seeds.append(a.lerp(b, (j + rng.randf()) / steps) + (b - a).normalized().orthogonal() * rng.randf_range(44.0, 62.0) * side)
	for t in terraces:
		var x := 0.0
		while x < W:
			x += rng.randf_range(50.0, 160.0)
			if rng.randf() < 0.55:
				seeds.append(Vector2(x, t.y1 - rng.randf_range(12.0, 35.0)))  # cliff top edge
			if t.y0 > 0.0 and rng.randf() < 0.4:
				seeds.append(Vector2(x, t.y0 + rng.randf_range(14.0, 40.0)))  # foot of cliff above
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = VEG_SHADER
	for c0 in seeds:
		for j in rng.randi_range(1, 5):
			var p := c0 + Vector2(rng.randfn(0.0, 22.0), rng.randfn(0.0, 16.0))
			if not _veg_ok(p):
				continue
			var roll := rng.randf()
			var type := 1 if roll < 0.55 else (0 if roll < 0.85 else 2)
			var n := _add_obj("veg", Vector3(p.x, p.y, height_at(p.x, p.y)), {t = type, sc = rng.randf_range(0.8, 1.2), flip = rng.randf() < 0.5})
			n.material = mat


func _veg_ok(p: Vector2) -> bool:
	if p.x < 10 or p.x > W - 10 or p.y < 5:
		return false
	var ti := terrace_at(p.y)
	var t: Dictionary = terraces[ti]
	if p.y > t.y1 - 6 or p.y < t.y0 + 8:
		return false
	if p.x > RIVER.x - 15 and p.x < RIVER.y + 15 or p.distance_to(Vector2(POOL.x, POOL.y)) < POOL.z + 10:
		return false
	for st in stairs:
		if p.x > st.x0 - 12 and p.x < st.x1 + 12 and p.y > st.y0 - 30 and p.y < st.y1 + 20:
			return false
	for pl in paths[ti]:
		for k in pl.size() - 1:
			if Geometry2D.get_closest_point_to_segment(p, pl[k], pl[k + 1]).distance_to(p) < 38:
				return false
	for n in objs:  # not inside trunks, rocks or ruin footprints
		var k: String = n.get_meta("k")
		var q: Vector3 = n.get_meta("p")
		if k == "tree" and p.distance_to(Vector2(q.x, q.y)) < 14:
			return false
		if k == "rock" and p.distance_to(Vector2(q.x, q.y)) < 30.0 * n.get_meta("d").sc:
			return false
		if k == "boxes":
			for b in n.get_meta("d").b:
				if b[2] == 0 and Rect2(q.x + b[0] - b[3] / 2.0, q.y + b[1] - b[4] / 2.0, b[3], b[4]).grow(6).has_point(p):
					return false
	return true


func _pillar(x: float, y: float, h: float, col := Color(0.64, 0.61, 0.55)) -> void:
	var b := [[0, 0, 0, 34, 34, h]]
	if h > 90:
		b.append([0, 0, h, 46, 46, 12])
	_ruin(x, y, b, col)


func _ruin(x: float, y: float, boxes: Array, col := Color(0.64, 0.61, 0.55)) -> void:
	_add_obj("boxes", Vector3(x, y, terraces[terrace_at(y)].z), {b = boxes, col = col})
	for b in boxes:
		if b[2] == 0:
			_rect_body(Rect2(x + b[0] - b[3] / 2.0, y + b[1] - b[4] / 2.0, b[3], b[4]))


func _add_obj(k: String, p: Vector3, d: Dictionary) -> Node2D:
	var n := Node2D.new()
	n.set_meta("k", k)
	n.set_meta("p", p)
	n.set_meta("d", d)
	n.z_index = int(p.y)  # depth sort by logical ground y (terrain descends southward)
	n.draw.connect(_draw_obj.bind(n))
	objects.add_child(n)
	objs.append(n)
	return n


func _static(shape: Shape2D, pos: Vector2) -> void:
	var b := StaticBody2D.new()
	var cs := CollisionShape2D.new()
	cs.shape = shape
	b.position = pos
	b.add_child(cs)
	logic.add_child(b)


func _seg(a: Vector2, b: Vector2) -> void:
	var sh := SegmentShape2D.new()
	sh.a = a
	sh.b = b
	_static(sh, Vector2.ZERO)


func _rect_body(r: Rect2) -> void:
	var sh := RectangleShape2D.new()
	sh.size = r.size
	_static(sh, r.get_center())


func _circle_body(p: Vector2, r: float) -> void:
	var sh := CircleShape2D.new()
	sh.radius = r
	_static(sh, p)


# ---------- player, camera, HUD, input ----------

func _make_player(start: Vector2) -> void:
	body = CharacterBody2D.new()
	body.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 14
	cs.shape = sh
	body.add_child(cs)
	body.position = start
	logic.add_child(body)
	vis_z = height_at(start.x, start.y)
	pnode = _add_obj("player", Vector3(start.x, start.y, vis_z), {})
	cam = Camera2D.new()
	cam.position = Vector2(0, -30)
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 9.0
	pnode.add_child(cam)
	cam.make_current()


func _make_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	hud.position = Vector2(14, 10)
	hud.add_theme_font_size_override("font_size", 18)
	hud.add_theme_color_override("font_outline_color", Color.BLACK)
	hud.add_theme_constant_override("outline_size", 5)
	layer.add_child(hud)


func _update_hud() -> void:
	hud.text = "Perspective: %d°  [%d]\nZoom: %.2fx\nElevation: %d\nWASD move · 1/2/3 angle · wheel zoom · R reset" % [int(pitch), angle_i + 1, zoom, int(vis_z)]


func _physics_process(delta: float) -> void:
	var dir := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	if dir != Vector2.ZERO:
		dir = dir.normalized()
		facing = dir
	body.velocity = dir * SPEED
	body.move_and_slide()
	vis_z = move_toward(vis_z, height_at(body.position.x, body.position.y), 900.0 * delta)
	_place_player()


func _process(delta: float) -> void:
	t_anim += delta
	falls_node.queue_redraw()


func _place_player() -> void:
	var p := Vector3(body.position.x, body.position.y, vis_z)
	pnode.set_meta("p", p)
	pnode.position = proj(p.x, p.y, p.z)
	pnode.z_index = int(p.y)
	pnode.queue_redraw()
	_update_hud()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_1: _set_angle(0)
			KEY_2: _set_angle(1)
			KEY_3: _set_angle(2)
			KEY_R: _set_zoom(ZOOM_DEFAULT)
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_set_zoom(zoom * 1.1)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_set_zoom(zoom / 1.1)


func _set_zoom(v: float) -> void:
	zoom = clampf(v, 0.3, 3.0)
	cam.zoom = Vector2(zoom, zoom)
	_update_hud()


func _set_angle(i: int) -> void:
	angle_i = i
	pitch = ANGLES[i]
	s = sin(deg_to_rad(pitch))
	c = cos(deg_to_rad(pitch))
	for n in objs:
		var p: Vector3 = n.get_meta("p")
		n.position = proj(p.x, p.y, p.z)
		n.queue_redraw()
	terrain.queue_redraw()
	shadows_node.queue_redraw()
	paths_node.queue_redraw()
	_place_player()
	cam.reset_smoothing()
	_set_zoom(zoom)


# ---------- drawing ----------

func _poly(pts: Array, col: Color) -> void:
	cv.draw_colored_polygon(PackedVector2Array(pts), col)


func _ellipse(ctr: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(ctr + Vector2(cos(a) * rx, sin(a) * ry))
	cv.draw_colored_polygon(pts, col)


func _gquad(x0: float, y0: float, x1: float, y1: float, z: float, col: Color) -> void:
	_poly([proj(x0, y0, z), proj(x1, y0, z), proj(x1, y1, z), proj(x0, y1, z)], col)


## South-facing vertical face at ground line y, from height zt down to zb.
func _face(x0: float, x1: float, y: float, zt: float, zb: float, ct: Color, cb: Color) -> void:
	cv.draw_polygon(PackedVector2Array([proj(x0, y, zt), proj(x1, y, zt), proj(x1, y, zb), proj(x0, y, zb)]),
		PackedColorArray([ct, ct, cb, cb]))


func _draw_terrain() -> void:
	cv = terrain
	var n := terraces.size()
	for i in n:
		var t: Dictionary = terraces[i]
		var z: float = t.z
		# Grass: UVs come from ground coordinates, so the texture inherits the ground projection.
		var uvs := PackedVector2Array()
		for q in [Vector2(0, t.y0), Vector2(W, t.y0), Vector2(W, t.y1), Vector2(0, t.y1)]:
			uvs.append(q / GRASS_TILE)
		cv.draw_colored_polygon(PackedVector2Array([proj(0, t.y0, z), proj(W, t.y0, z), proj(W, t.y1, z), proj(0, t.y1, z)]),
			fogc(Color.WHITE.darkened(0.08 * i), z), uvs, GRASS_TEX)
		if i == 0:
			_gquad(1740, 300, 2060, 660, z, fogc(Color(0.55, 0.53, 0.47), z))
		var wc := fogc(Color(0.2, 0.45, 0.7), z)
		_gquad(RIVER.x, t.y0, RIVER.y, t.y1, z, wc)
		if i == 1:
			_ellipse(proj(POOL.x, POOL.y, z), POOL.z, POOL.z * s, wc)
		if i > 0:  # soft contact shadow where the cliff above meets this terrace
			var sh := Color(0, 0, 0, 0.5)
			cv.draw_polygon(PackedVector2Array([proj(0, t.y0, z), proj(W, t.y0, z), proj(W, t.y0 + 70, z), proj(0, t.y0 + 70, z)]),
				PackedColorArray([sh, sh, Color(0, 0, 0, 0), Color(0, 0, 0, 0)]))
		for st in stairs:
			if st.y0 == t.y0:
				_draw_stairs(st)
		_cliff(t.y1, z, terraces[i + 1].z if i + 1 < n else ABYSS_Z)
	_gquad(-1500, SOUTH, W + 1500, 5200, ABYSS_Z, fogc(Color(0.14, 0.16, 0.2), ABYSS_Z))
	_gquad(-1500, SOUTH, W + 1500, 5200, -1550, Color(0.3, 0.36, 0.48, 0.22))
	for sp in spires:
		var hw: float = sp.w / 2.0
		var d: float = sp.w * 0.35
		var rock := Color(0.45, 0.4, 0.37)
		_face(sp.x - hw, sp.x + hw, sp.y + d, sp.top, ABYSS_Z, fogc(rock, sp.top), fogc(rock.darkened(0.6), ABYSS_Z))
		_gquad(sp.x - hw, sp.y - d, sp.x + hw, sp.y + d, sp.top, fogc(Color(0.3, 0.42, 0.28), sp.top))


## Cliff artwork: repeats horizontally at its own aspect; grass lip (first band) sits on the
## upper edge. Taller cliffs continue with the rock-only rows, every other band mirrored
## vertically so the band joins are seamless.
func _cliff(y: float, zt: float, zb: float) -> void:
	var segs := [[0.0, W]]  # full width: the stair art (drawn later) covers it, incl. its soft edges
	var tw := CLIFF_TEX.get_width() / CLIFF_PPU
	var th := float(CLIFF_TEX.get_height())
	var v0 := CLIFF_V.x
	var z := zt
	var band := 0
	while z > zb + 0.01:
		var z2 := maxf(z - (CLIFF_V.z - v0) / CLIFF_PPU, zb)
		var va := v0
		var vb := v0 + (z - z2) * CLIFF_PPU
		if band % 2 == 1:
			va = CLIFF_V.z
			vb = CLIFF_V.z - (z - z2) * CLIFF_PPU
		var ct := fogc(Color.WHITE.darkened(0.05 + 0.35 * (zt - z) / (zt - zb)), z)
		var cb := fogc(Color.WHITE.darkened(0.05 + 0.35 * (zt - z2) / (zt - zb)), z2)
		for sg in segs:
			cv.draw_polygon(PackedVector2Array([proj(sg[0], y, z), proj(sg[1], y, z), proj(sg[1], y, z2), proj(sg[0], y, z2)]),
				PackedColorArray([ct, ct, cb, cb]),
				PackedVector2Array([Vector2(sg[0] / tw, va / th), Vector2(sg[1] / tw, va / th), Vector2(sg[1] / tw, vb / th), Vector2(sg[0] / tw, vb / th)]),
				CLIFF_TEX)
		z = z2
		band += 1
		v0 = CLIFF_V.y


## Dirt paths: smoothed centre lines become projected strips; the shader turns the lateral
## coordinate (COLOR.r) plus noise into a soft, irregular edge and mixes two dirt scales.
func _draw_paths() -> void:
	cv = paths_node
	for i in terraces.size():
		var z: float = terraces[i].z
		var ff := clampf(-z / 2600.0, 0.0, 0.82)
		for j in paths[i].size():
			var src: Array = paths[i][j]
			var crv := Curve2D.new()
			crv.bake_interval = 10.0
			for k in src.size():
				var tg: Vector2 = (src[mini(k + 1, src.size() - 1)] - src[maxi(k - 1, 0)]) * 0.22
				crv.add_point(src[k], -tg, tg)
			var pts := crv.get_baked_points()
			var last := pts.size() - 1
			var dist := PackedFloat32Array([0.0])
			for k in range(1, pts.size()):
				dist.append(dist[k - 1] + pts[k].distance_to(pts[k - 1]))
			var fades: Array = path_fade[i][j]
			var left := PackedVector2Array()
			var right := PackedVector2Array()
			var alpha := PackedFloat32Array()
			for k in pts.size():
				var nr := (pts[mini(k + 1, last)] - pts[maxi(k - 1, 0)]).normalized().orthogonal() * PATH_HW
				left.append(pts[k] + nr)
				right.append(pts[k] - nr)
				var a := 1.0
				if fades[0]:
					a = minf(a, clampf(dist[k] / 60.0, 0.0, 1.0))
				if fades[1]:
					a = minf(a, clampf((dist[last] - dist[k]) / 60.0, 0.0, 1.0))
				alpha.append(a)
			for k in last:
				var q := [left[k], left[k + 1], right[k + 1], right[k]]
				var pp := PackedVector2Array()
				var uv := PackedVector2Array()
				for v in q:
					pp.append(proj(v.x, v.y, z))
					uv.append(v / DIRT_TILE)
				cv.draw_primitive(pp, PackedColorArray([Color(0, alpha[k], ff), Color(0, alpha[k + 1], ff),
					Color(1, alpha[k + 1], ff), Color(1, alpha[k], ff)]), uv)


func _draw_stairs(st: Dictionary) -> void:
	# Stair art spans from the upper terrace edge (y0, z0) to the lower landing (y1, z1).
	# Width sets a uniform scale; the art's step rows are repeated (first and last steps kept
	# at the ends) so the visual step count fits with < half-a-step of vertical stretch.
	var top := proj(st.x0, st.y0, st.z0)
	var bot_y: float = proj(st.x0, st.y1, st.z1).y
	var w: float = st.x1 - st.x0
	var period := STAIRS_SRC.size.y / STAIRS_STEPS
	var m := maxi(2, roundi((bot_y - top.y) / (period * w / STAIRS_SRC.size.x)))
	var bh := (bot_y - top.y) / m
	for j in m:
		var src := 0 if j == 0 else (STAIRS_STEPS - 1 if j == m - 1 else 1 + (j - 1) % (STAIRS_STEPS - 2))
		cv.draw_texture_rect_region(STAIRS_TEX, Rect2(top.x, top.y + j * bh, w, bh),
			Rect2(STAIRS_SRC.position.x, STAIRS_SRC.position.y + src * period, STAIRS_SRC.size.x, period),
			fogc(Color.WHITE, lerpf(st.z0, st.z1, (j + 0.5) / m)))


func _draw_falls() -> void:
	cv = falls_node
	for f in falls:
		var h: float = f.zt - f.zb
		var x0: float = f.x0
		var x1: float = f.x1
		var y: float = f.y
		_face(x0, x1, y, f.zt, f.zb, fogc(Color(0.45, 0.7, 0.95, 0.92), f.zt),
			fogc(Color(0.75, 0.88, 1.0, 0.0 if f.fade else 0.92), f.zb))
		for j in 9:
			var x := lerpf(x0 + 6, x1 - 6, j / 8.0)
			for m in int(h / 70.0) + 1:
				var dz := fmod(t_anim * 320.0 + j * 41.0 + m * 70.0, h)
				var a := 0.55 * ((1.0 - dz / h) if f.fade else 1.0)
				cv.draw_line(proj(x, y, f.zt - dz), proj(x, y, f.zt - minf(dz + 28.0, h)), Color(1, 1, 1, a), 2.0)
		if not f.fade:
			for k in 3:
				var ph := t_anim * 2.0 + k * 2.1
				var r := 60.0 + 12.0 * sin(ph)
				_ellipse(proj((x0 + x1) / 2.0 + sin(ph) * 20.0, y + 30, f.zb), r, r * s, Color(1, 1, 1, 0.12))


## Upright sprite at the node origin (= projected ground contact). Uniform scale only:
## the ground projection is never applied to sprites, so artwork proportions are kept.
func _sprite(tex: Texture2D, anchor: Vector2, sc: float, flip: bool, z: float) -> void:
	cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2(-sc if flip else sc, sc))
	cv.draw_texture(tex, -anchor, fogc(Color.WHITE, z))
	cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _sprite_region(tex: Texture2D, region: Rect2, anchor: Vector2, sc: float, flip: bool, z: float) -> void:
	cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2(-sc if flip else sc, sc))
	cv.draw_texture_rect_region(tex, Rect2(region.position - anchor, region.size), region, fogc(Color.WHITE, z))
	cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Soft contact shadow lying on the ground plane (so it does follow the ground projection).
func _soft_shadow(ctr: Vector2, rx: float, a: float) -> void:
	cv.draw_texture_rect(shadow_tex, Rect2(ctr.x - rx, ctr.y - rx * s, rx * 2.0, rx * 2.0 * s), false, Color(1, 1, 1, a))


## All static shadows on one layer under every object, so they never cover sprites behind them.
func _draw_shadows() -> void:
	cv = shadows_node
	for n in objs:
		var k: String = n.get_meta("k")
		if k == "tree" or k == "rock":
			var sc: float = n.get_meta("d").sc
			if k == "tree":
				_soft_shadow(n.position, 80.0 * sc, 0.55)
			else:
				_soft_shadow(n.position, 56.0 * sc, 0.75)
		elif k == "veg":
			var d: Dictionary = n.get_meta("d")
			_soft_shadow(n.position, VEG[d.t][3] * d.sc, 0.4)


func _draw_obj(n: Node2D) -> void:
	cv = n
	var p: Vector3 = n.get_meta("p")
	var d: Dictionary = n.get_meta("d")
	match n.get_meta("k"):
		"tree":
			_sprite(TREE_TEX, TREE_ANCHOR, TREE_SCALE * d.sc, d.flip, p.z)
		"rock":
			_sprite(ROCK_TEX, ROCK_ANCHOR, ROCK_SCALE * d.sc, d.flip, p.z)
		"veg":
			var v: Array = VEG[d.t]
			_sprite_region(VEG_TEX, v[0], v[1], v[2] / (v[0] as Rect2).size.y * d.sc, d.flip, p.z)
		"boxes":
			var col := fogc(d.col, p.z)
			for b in d.b:
				var ox: float = b[0]
				var oy: float = b[1]
				var oz: float = b[2]
				var hw: float = b[3] / 2.0
				var hd: float = b[4] / 2.0
				var top: float = oz + b[5]
				_poly([proj(ox - hw, oy + hd, oz), proj(ox + hw, oy + hd, oz), proj(ox + hw, oy + hd, top), proj(ox - hw, oy + hd, top)], col.darkened(0.25))
				_poly([proj(ox - hw, oy - hd, top), proj(ox + hw, oy - hd, top), proj(ox + hw, oy + hd, top), proj(ox - hw, oy + hd, top)], col.lightened(0.12))
				cv.draw_line(proj(ox - hw, oy + hd, top), proj(ox + hw, oy + hd, top), col.darkened(0.5), 1.5)
		"player":
			_soft_shadow(Vector2.ZERO, 17.0, 0.8)
			var bc := Color(0.86, 0.26, 0.2)
			_poly([proj(-11, 0, 0), proj(11, 0, 0), proj(11, 0, 30), proj(-11, 0, 30)], bc.darkened(0.25))
			cv.draw_circle(proj(0, 0, 30), 11, bc)
			cv.draw_circle(proj(0, 0, 46), 9, Color(0.95, 0.8, 0.65))
			cv.draw_circle(proj(facing.x * 7, facing.y * 7, 46), 3, Color(0.1, 0.1, 0.1))
