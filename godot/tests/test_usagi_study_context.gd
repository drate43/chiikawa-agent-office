extends SceneTree

const Clips := preload("res://scripts/action_clips.gd")

func _initialize() -> void:
	var clips := Clips.new("usagi")
	for entry in [["studying", "context_studying"], ["qualification_exam", "context_qualification_exam"], ["sticker_work", "context_sticker_work"]]:
		var animation: String = clips.animation_for(entry[0], "NW")
		if animation != "clip_%s_S" % entry[1] or clips.body_heights.has(animation):
			push_error("USAGI STUDY CONTEXT FAIL: " + String(entry[0]))
			quit(1)
			return
	print("USAGI STUDY CONTEXT PASS: study, exam and sticker writing poses with body measurement")
	quit(0)
