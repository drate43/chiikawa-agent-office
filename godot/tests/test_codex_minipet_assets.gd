extends SceneTree
# Existing Codex pet pixels are copied and resized into candidate art. sticker_work used the review row until
# 2026-11-03 and now loads the Gemini sticker poses (chiikawa_sticker_20261103); the pet row stays as sheet_prev_codex_review.png.

const ActionClips := preload("res://scripts/action_clips.gd")
const ROOT := "res://assets/candidates/codex_minipet_chiikawa/"
const SOURCE_SHA := "811dc97aaef56ed7bb8685800ca2194aed85ea80ae001208e428d1b3e4d3f870"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var manifest = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "manifest.json"))
	if not manifest is Dictionary or manifest.get("source_sha256") != SOURCE_SHA or manifest.get("distribution_allowed", true):
		_fail("source manifest")
		return
	if FileAccess.get_sha256(ProjectSettings.globalize_path(ROOT + "source_spritesheet.png")) != SOURCE_SHA:
		_fail("source atlas changed")
		return
	var rows: Array = manifest.get("rows", [])
	if rows.size() != 11:
		_fail("missing pet rows")
		return
	for row in rows:
		var path: String = ROOT + String(row.candidate)
		if FileAccess.get_sha256(ProjectSettings.globalize_path(path)) != row.sha256:
			_fail("candidate hash: " + path)
			return
		var sheet := Image.load_from_file(path)
		if sheet == null or sheet.get_size() != Vector2i(int(row.frames) * 128, 128):
			_fail("candidate geometry: " + path)
			return
		for frame in range(int(row.frames)):
			if sheet.get_region(Rect2i(frame * 128, 0, 128, 128)).get_used_rect().size == Vector2i.ZERO:
				_fail("blank frame: " + path)
				return
	var action_path := "res://assets/candidates/chiikawa_action_clips/sticker_work/"
	var action = JSON.parse_string(FileAccess.get_file_as_string(action_path + "action.json"))
	if not action is Dictionary or not action.get("representative_picture", false) or action.get("distribution_allowed", true):
		_fail("sticker_work must remain a local stand-in")
		return
	if FileAccess.get_sha256(ProjectSettings.globalize_path(action_path + "sheet.png")) != action.sheet_sha256:
		_fail("sticker_work image hash")
		return
	ActionClips.set_roots(["res://assets/candidates/"])
	var clips = ActionClips.new("chiikawa")
	var animation: String = clips.animation_for("sticker_work", "S")
	if animation != "clip_sticker_work_S" or not clips.has_animation(animation) or clips.frames.get_frame_count(animation) != 4:
		_fail("sticker_work clip not loaded")
		return
	ActionClips.set_roots(["res://assets/generated/", "res://assets/candidates/"])
	print("CODEX MINIPET ASSETS PASS")
	quit(0)


func _fail(problem: String) -> void:
	ActionClips.set_roots(["res://assets/generated/", "res://assets/candidates/"])
	push_error("CODEX MINIPET ASSETS FAIL: " + problem)
	quit(1)
