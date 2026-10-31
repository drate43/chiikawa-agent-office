extends SceneTree

const ActionClips := preload("res://scripts/action_clips.gd")
const BASE := "res://assets/candidates/rakko_grass_pull_dir05_20261030/"

func _initialize() -> void:
	ActionClips.set_roots([])
	var clips = ActionClips.new("rakko")
	clips._load_clip(BASE, "action.json")
	var animation := "clip_rakko_dir05_grass_pull_S"
	assert(clips.has_animation(animation), "DIR-05 action failed to load")
	assert(clips.frames.get_frame_count(animation) == 4)
	var distinct_pixels: Array = []
	for frame in range(4):
		var image: Image = clips.frames.get_frame_texture(animation, frame).get_image()
		var pixels := image.get_data()
		if not distinct_pixels.has(pixels):
			distinct_pixels.append(pixels)
	assert(distinct_pixels.size() == 2, "Expected two independent keyposes in four cells")
	assert(clips.frames.get_frame_texture(animation, 0).get_size() == Vector2(128, 128))
	assert(is_equal_approx(clips.display_scales[animation], 77.0 / 81.0))
	assert(clips.animation_canons[animation] == "invented")
	assert(clips.by_behavior.has("grass_pull"))
	print("DIR05_ACTION PASS: two keyposes in four cells, grass_pull behavior, uniform scale; no index/runtime connection")
	quit(0)
