extends SceneTree
# Run after export_sprite_frames.gd with the synthetic smoke manifest and output path.
# godot --headless --path godot --script res://tests/test_sprite_studio_export.gd -- <res://.../sprite_frames.tres>

const SpritePlayback := preload("res://scripts/sprite_studio/sprite_playback.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		_fail("Expected one SpriteFrames output path")
		return
	var frames := ResourceLoader.load(args[0], "SpriteFrames", ResourceLoader.CACHE_MODE_IGNORE) as SpriteFrames
	if frames == null or not frames.has_animation("idle_S") or not frames.has_animation("wave_S"):
		_fail("Exported animations did not reload")
		return
	if frames.get_frame_count("idle_S") != 2 or frames.get_frame_count("wave_S") != 1:
		_fail("Exported frame counts differ")
		return
	if not is_equal_approx(frames.get_frame_duration("idle_S", 1), 1.5):
		_fail("Per-frame duration was lost")
		return
	if not frames.get_animation_loop("idle_S") or frames.get_animation_loop("wave_S"):
		_fail("Loop settings differ")
		return
	for animation in frames.get_animation_names():
		for index in range(frames.get_frame_count(animation)):
			var texture := frames.get_frame_texture(animation, index)
			if texture == null or texture.get_image().get_size() != Vector2i(128, 128):
				_fail("Texture pixels did not reload: " + String(animation))
				return
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = frames
	root.add_child(sprite)
	var playback := SpritePlayback.new(sprite)
	if not playback.is_animation_available("idle", "S") or playback.is_animation_available("idle", "N"):
		_fail("Exact-direction lookup failed")
		return
	if playback.play_animation("idle", "N") or not playback.play_one_shot("wave", "S"):
		_fail("Playback availability or one-shot failed")
		return
	await create_timer(0.35).timeout
	if sprite.animation != &"idle_S" or playback.play_one_shot("idle", "S"):
		_fail("One-shot followup or loop guard failed")
		return
	sprite.free()
	print("SPRITE STUDIO GODOT PASS")
	quit(0)


func _fail(message: String) -> void:
	push_error("SPRITE STUDIO GODOT FAIL: " + message)
	quit(1)
