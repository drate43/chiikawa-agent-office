extends SceneTree

const Clips := preload("res://scripts/action_clips.gd")

func _initialize() -> void:
	var clips := Clips.new("usagi")
	# Exam and sticker work use their own furniture-free poses (2026-11-03); the world desk stays visible for them.
	for entry in [["studying", "context_studying", true], ["qualification_exam", "qualification_exam", false], ["sticker_work", "sticker_work", false]]:
		var animation: String = clips.animation_for(entry[0], "NW")
		if animation != "clip_%s_S" % entry[1] or clips.body_heights.has(animation) or bool(clips.furniture_animations.get(animation, false)) != entry[2]:
			push_error("USAGI STUDY CONTEXT FAIL: " + String(entry[0]))
			quit(1)
			return
	print("USAGI STUDY CONTEXT PASS: study writing pose with drawn furniture, furniture-free exam and sticker poses")
	quit(0)
