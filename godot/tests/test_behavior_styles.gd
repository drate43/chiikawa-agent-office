extends SceneTree

# Scene-free check of godot/data/behavior_styles.json: a new personality must define every key,
# otherwise it would silently fall back to the default style's values.
const BehaviorStyles := preload("res://scripts/behavior_styles.gd")


func _initialize() -> void:
	var file := FileAccess.open("res://data/behavior_styles.json", FileAccess.READ)
	var styles: Dictionary = JSON.parse_string(file.get_as_text()) if file != null else {}
	if styles.size() < 3 or not styles.has("cautious"):
		return _fail("Style table missing or without the default style")
	var reference: Array = styles.cautious.keys()
	reference.sort()
	for style in styles:
		var keys: Array = styles[style].keys()
		keys.sort()
		if keys != reference:
			return _fail("Style %s keys differ from cautious: %s" % [style, str(keys)])
		for action in ["grass_pull", "hunting", "studying", "exam"]:
			if BehaviorStyles.vectors(style, action + "_poses").size() != 4 or BehaviorStyles.value(style, action + "_tilts").size() != 4:
				return _fail("Style %s %s motion is not four keys" % [style, action])
	if BehaviorStyles.value("no_such_style", "notice_seconds") != BehaviorStyles.value("cautious", "notice_seconds"):
		return _fail("Unknown style did not fall back to cautious")
	print("BEHAVIOR STYLES PASS: %d styles share %d keys, four-key motions, unknown style falls back" % [styles.size(), reference.size()])
	quit(0)


func _fail(message: String) -> void:
	push_error("BEHAVIOR STYLES FAIL: " + message)
	quit(1)
