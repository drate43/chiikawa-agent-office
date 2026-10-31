extends SceneTree

const Clips := preload("res://scripts/action_clips.gd")

func _initialize() -> void:
	var clips := Clips.new("shisa")
	for entry in [["studying", "context_studying"], ["qualification_exam", "context_qualification_exam"], ["sticker_work", "context_sticker_work"]]:
		var animation: String = clips.animation_for(entry[0], "NW")
		if animation != "clip_%s_S" % entry[1] or float(clips.body_heights.get(animation, 0)) != 84.0:
			push_error("SHISA STUDY CONTEXT FAIL: " + String(entry[0]))
			quit(1)
			return
	print("SHISA STUDY CONTEXT PASS: study, exam and sticker writing poses with body measurement")
	quit(0)
