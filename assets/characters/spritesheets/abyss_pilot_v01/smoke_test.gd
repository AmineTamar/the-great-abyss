extends SceneTree

func _initialize() -> void:
	check.call_deferred()

func fail(message: String) -> void:
	printerr(message)
	quit(1)

func check() -> void:
	var directory: String = get_script().resource_path.get_base_dir()
	var source := load(directory.path_join("abyss_sprite_frames.tres")) as SpriteFrames
	var meta = JSON.parse_string(FileAccess.get_file_as_string(directory.path_join("animation_metadata.json")))
	if source == null or meta == null:
		fail("Cannot load the packed SpriteFrames or metadata")
		return
	var player := AnimatedSprite2D.new()
	player.sprite_frames = source
	root.add_child(player)
	var frame_total := 0
	var clip_total := 0
	for animation in meta.animations:
		var spec: Dictionary = meta.animations[animation]
		for direction in spec.directions:
			var clip := String(animation).to_lower()+"_"+String(direction).to_lower()
			if not source.has_animation(clip) or source.get_frame_count(clip) != int(spec.frame_count) or not is_equal_approx(source.get_animation_speed(clip), float(spec.fps)) or not source.get_animation_loop(clip):
				fail("Animation settings differ from metadata: " + clip)
				return
			for info in spec.directions[direction]:
				var texture := source.get_frame_texture(clip, int(info.index)) as AtlasTexture
				var rect: Array = info.rect
				if texture == null or texture.atlas == null or texture.region != Rect2(rect[0],rect[1],rect[2],rect[3]) or not Rect2(Vector2.ZERO, texture.atlas.get_size()).encloses(texture.region):
					fail("Atlas region differs from metadata: " + clip)
					return
				frame_total += 1
			player.stop()
			player.play(clip)
			var state := [false]
			var on_loop := func(): state[0] = true
			player.animation_looped.connect(on_loop)
			for i in range(300):
				await process_frame
				if state[0]:
					break
			player.animation_looped.disconnect(on_loop)
			if not state[0]:
				fail("Playback did not complete a loop: " + clip)
				return
			clip_total += 1
	if clip_total != source.get_animation_names().size():
		fail("Unexpected SpriteFrames animations")
		return
	print("GODOT_SPRITE_PILOT_OK clips=%d frames=%d" % [clip_total,frame_total])
	quit()
