extends Node2D

const DIRECTIONS: Array[String] = ["n", "ne", "e", "se", "s", "sw", "w", "nw"]
var direction := 5
var running := true
var players: Array[AnimatedSprite2D] = []
var heading: Label

func _ready() -> void:
	var directory: String = get_script().resource_path.get_base_dir()
	var frames := load(directory.path_join("abyss_sprite_frames.tres")) as SpriteFrames
	var meta = JSON.parse_string(FileAccess.get_file_as_string(directory.path_join("animation_metadata.json")))
	var pivot := Vector2(meta.fixed_pivot_px[0], meta.fixed_pivot_px[1])
	for i in range(2):
		var player := AnimatedSprite2D.new()
		player.sprite_frames = frames
		player.centered = false
		player.offset = -pivot
		player.position = Vector2(135 + 210*i, 196)
		player.scale = Vector2.ONE * (64.0 + 32*i) / 199.0
		player.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(player)
		players.append(player)
		add_label("%d px" % (64 + 32*i), Vector2(112 + 210*i, 205))
	heading = add_label("", Vector2(18, 12))
	add_label("Left / Right: direction    Space: Idle / Run", Vector2(18, 230))
	play_clips()

func add_label(value: String, at: Vector2) -> Label:
	var label := Label.new()
	label.position = at
	label.text = value
	add_child(label)
	return label

func _draw() -> void:
	draw_line(Vector2(28, 196), Vector2(452, 196), Color(0.3, 0.27, 0.37), 1.0)

func play_clips() -> void:
	var movement := "run" if running else "idle"
	var clip_name := movement + "_" + DIRECTIONS[direction]
	heading.text = "The Great Abyss   ·   %s   ·   %s" % [movement.capitalize(), DIRECTIONS[direction].to_upper()]
	for player in players:
		player.play(clip_name)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed("ui_left"):
		direction = posmod(direction-1, 8)
	elif event.is_action_pressed("ui_right"):
		direction = posmod(direction+1, 8)
	elif event.is_action_pressed("ui_accept"):
		running = not running
	else:
		return
	play_clips()
