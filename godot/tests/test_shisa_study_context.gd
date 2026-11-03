extends SceneTree

const Clips := preload("res://scripts/action_clips.gd")

func _initialize() -> void:
	var clips := Clips.new("shisa")
	var animation: String = clips.animation_for("studying", "NW")
	if animation != "clip_context_studying_S" or float(clips.body_heights.get(animation, 0)) != 84.0:
		push_error("SHISA STUDY CONTEXT FAIL: studying")
		quit(1)
		return
	# Since 2026-11-03 exam and sticker use their own clips; context_studying/exam.json and sticker.json left index.json.
	for behavior in ["qualification_exam", "sticker_work"]:
		if clips.animation_for(behavior, "NW") != "clip_%s_S" % behavior:
			push_error("SHISA STUDY CONTEXT FAIL: " + behavior)
			quit(1)
			return
	print("SHISA STUDY CONTEXT PASS: study writing pose with body measurement, own exam and sticker clips")
	quit(0)
