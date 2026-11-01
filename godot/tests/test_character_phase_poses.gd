extends SceneTree

const ActionClips := preload("res://scripts/action_clips.gd")
const CAST := ["chiikawa", "hachiware", "usagi", "momonga", "kurimanju", "rakko", "shisa", "kani"]

func _initialize() -> void:
	for character in CAST:
		var clips := ActionClips.new(character)
		for action in ["grass_pull", "gathering", "studying", "exam", "hunting", "sticker_work", "waiting", "receive_reward", "resting"]:
			if clips.animation_for(action, "S").is_empty() and clips.animation_for(action, "E").is_empty():
				push_error(character + " missing " + action)
				quit(1)
				return
		# Only chiikawa/hachiware have dedicated wake art; the rest keep the motion fallback (docs/CHARACTER_PHASE_POSES.md).
		var wake := "clip_waking_up_S" if character in ["chiikawa", "hachiware"] else ""
		if clips.animation_for("sleeping", "S") != "clip_context_sleeping_S" or clips.animation_for("waking_up", "S") != wake:
			push_error(character + " must use its sleeping image and expected wake art: " + wake)
			quit(1)
			return
		for reaction in ["startled", "test_failed"]:
			var animation := clips.reaction_animation(reaction, "S")
			if not animation.begins_with("clip_codex_") or clips.frames.get_frame_count(animation) != 8:
				push_error(character + " missing its own failure reaction: " + reaction)
				quit(1)
				return
	print("CHARACTER PHASE POSES PASS")
	quit(0)
