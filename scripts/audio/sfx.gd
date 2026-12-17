class_name Sfx
extends Node
## Placeholder sound effects synthesised at startup (no audio assets): short procedural PCM clips played
## through a small voice pool. `Sfx.play(tree, name)` is a no-op without an Sfx node in the tree.
## Each sound is throttled so dense combat never stacks dozens of copies.

const RATE := 22050

static var _cache := {}

@export var volume_db := -9.0
@export var voices := 10
@export_range(0.0, 0.5, 0.01, "suffix:s") var min_interval := 0.06

var _players: Array[AudioStreamPlayer] = []
var _last := {}


func _ready() -> void:
	add_to_group(&"sfx")
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in voices:
		var p := AudioStreamPlayer.new()
		p.volume_db = volume_db
		add_child(p)
		_players.append(p)


static func play(tree: SceneTree, sound: StringName, volume := 0.0, pitch := 1.0) -> void:
	var node := tree.get_first_node_in_group(&"sfx") as Sfx
	if node:
		node._play(sound, volume, pitch)


func _play(sound: StringName, volume: float, pitch: float) -> void:
	var now := Time.get_ticks_msec()
	if now - int(_last.get(sound, -100000)) < int(min_interval * 1000.0):
		return
	_last[sound] = now
	for p in _players:
		if not p.playing:
			p.stream = _stream(sound)
			p.volume_db = volume_db + volume
			p.pitch_scale = pitch * randf_range(0.95, 1.05)
			p.play()
			return


static func _stream(sound: StringName) -> AudioStreamWAV:
	if not _cache.has(sound):
		_cache[sound] = _synth(sound)
	return _cache[sound]


## Builds one clip: a decaying mix of a pitch-swept tone and filtered noise.
static func _synth(sound: StringName) -> AudioStreamWAV:
	# [length s, tone start Hz, tone end Hz, tone level, noise level, noise smoothing 0..1, decay power]
	var p: Array = {
		&"shock": [0.55, 140.0, 38.0, 0.8, 0.6, 0.85, 1.6],
		&"fire": [0.6, 90.0, 60.0, 0.2, 0.8, 0.6, 1.2],
		&"zap": [0.16, 1100.0, 260.0, 0.5, 0.5, 0.1, 1.0],
		&"chime": [0.45, 880.0, 1320.0, 0.6, 0.0, 0.0, 2.0],
		&"pop": [0.25, 320.0, 90.0, 0.7, 0.6, 0.5, 1.8],
		&"roar": [1.6, 70.0, 42.0, 0.7, 0.5, 0.9, 0.8],
		&"rise": [0.9, 200.0, 900.0, 0.6, 0.25, 0.7, 0.7],
		&"boom": [1.3, 60.0, 30.0, 0.8, 0.9, 0.92, 1.3],
		&"hit": [0.08, 420.0, 200.0, 0.5, 0.4, 0.3, 1.5],
	}.get(sound, [0.2, 440.0, 440.0, 0.5, 0.0, 0.0, 1.0])
	var length: float = p[0]
	var n := int(length * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var phase := 0.0
	var noise := 0.0
	for i in n:
		var t := float(i) / n
		var freq := lerpf(float(p[1]), float(p[2]), t)
		phase += TAU * freq / RATE
		noise = lerpf(randf_range(-1.0, 1.0), noise, float(p[5]))
		var env := pow(1.0 - t, float(p[6])) * minf(t * 60.0, 1.0)
		var s := (sin(phase) * float(p[3]) + noise * float(p[4]) * 1.6) * env * 0.5
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav
