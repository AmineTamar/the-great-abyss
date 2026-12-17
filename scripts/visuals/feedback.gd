class_name Feedback
extends Node
## Screen feedback for major events: trauma-based camera shake (on the sibling Camera2D's offset), very short
## hit-stops and slow motion (Engine.time_scale, timed in unscaled frame time and always restored). Effects read
## `Feedback.intensity` to scale particle counts. Static helpers find the node via the "feedback" group,
## so callers work (as no-ops) without it.

static var intensity := 1.0  ## Visual effect intensity (particles, flashes), shared by effects.

@export_range(0.0, 2.0, 0.05) var shake_scale := 1.0
@export_range(0.0, 2.0, 0.05) var visual_intensity := 1.0
@export var hit_stop_enabled := true
@export_range(0.0, 2.0, 0.05, "suffix:s") var hit_stop_cooldown := 0.5  ## Minimum unscaled time between hit-stops.
@export var max_shake_offset := 18.0

var _trauma := 0.0
var _scale_left := 0.0  ## Unscaled seconds until time_scale returns to 1.
var _hit_stop_ready := 0.0  ## Unscaled seconds until the next hit-stop is allowed.
var _camera: Camera2D


func _ready() -> void:
	add_to_group(&"feedback")
	process_mode = Node.PROCESS_MODE_ALWAYS
	intensity = visual_intensity
	_camera = get_parent().get_node_or_null(^"Camera2D") as Camera2D


func _exit_tree() -> void:
	Engine.time_scale = 1.0


static func shake(tree: SceneTree, amount: float) -> void:
	var node := tree.get_first_node_in_group(&"feedback") as Feedback
	if node:
		node._trauma = minf(node._trauma + amount * node.shake_scale, 1.0)


## Nearly freezes the game for `seconds` of unscaled time (hit-stop).
static func hit_stop(tree: SceneTree, seconds: float) -> void:
	var node := tree.get_first_node_in_group(&"feedback") as Feedback
	if node and node.hit_stop_enabled and node._hit_stop_ready <= 0.0 and Engine.time_scale >= 1.0:
		node._hit_stop_ready = node.hit_stop_cooldown + seconds
		node.slow_motion(0.05, seconds)


static func slow(tree: SceneTree, time_scale: float, seconds: float) -> void:
	var node := tree.get_first_node_in_group(&"feedback") as Feedback
	if node:
		node.slow_motion(time_scale, seconds)


## Slows time to `time_scale` for `seconds` of unscaled time (frame time ÷ time_scale, so it stays in step with
## timers that ignore the time scale).
func slow_motion(time_scale: float, seconds: float) -> void:
	if Engine.time_scale < 1.0 and seconds < _scale_left and time_scale >= Engine.time_scale:
		return  # a stronger/longer slowdown is already running
	Engine.time_scale = time_scale
	_scale_left = seconds


func _process(delta: float) -> void:
	_hit_stop_ready -= delta / maxf(Engine.time_scale, 0.01)
	if Engine.time_scale < 1.0:
		_scale_left -= delta / maxf(Engine.time_scale, 0.01)
		if _scale_left <= 0.0:
			Engine.time_scale = 1.0
	if _camera == null:
		return
	if _trauma > 0.0:
		var real := delta / maxf(Engine.time_scale, 0.05)
		_trauma = maxf(_trauma - 2.2 * real, 0.0)
		var s := _trauma * _trauma * max_shake_offset
		_camera.offset = Vector2(randf_range(-s, s), randf_range(-s, s))
	elif _camera.offset != Vector2.ZERO:
		_camera.offset = Vector2.ZERO
