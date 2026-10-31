extends SceneTree
# Real, unapproved v1 candidate art: the six added unique clips load and match their recorded sheet hashes.

const ActionClips := preload("res://scripts/action_clips.gd")
const EXPECTED := {
	"chiikawa": ["chiikawa_unique_02", "chiikawa_unique_03"],
	"hachiware": ["hachiware_unique_02", "hachiware_unique_03"],
	"usagi": ["usagi_unique_01", "usagi_unique_02"],
}


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	ActionClips.set_roots(["res://assets/candidates/"])
	for character_id in EXPECTED:
		var clips = ActionClips.new(character_id)
		for behavior in EXPECTED[character_id]:
			var path := "res://assets/candidates/%s_action_clips/%s/" % [character_id, behavior]
			var manifest = JSON.parse_string(FileAccess.get_file_as_string(path + "action.json"))
			if not manifest is Dictionary or manifest.get("behavior") != behavior or not manifest.get("representative_picture", false) or manifest.get("distribution_allowed", true):
				_fail("Invalid temporary manifest: " + behavior)
				return
			# Scale-normalized clips point sheet_path at a res:// copy; resolve it the way action_clips.gd does.
			var sheet_path := String(manifest.sheet_path)
			if not sheet_path.begins_with("res://"):
				sheet_path = path + sheet_path
			if FileAccess.get_sha256(ProjectSettings.globalize_path(sheet_path)) != manifest.sheet_sha256:
				_fail("Sheet hash differs: " + behavior)
				return
			var animation := "clip_%s_S" % behavior
			if clips.animation_for(behavior, "S") != animation or not clips.has_animation(animation):
				_fail("New v1 clip did not load: " + behavior)
				return
			if clips.frames.get_frame_count(animation) != int(manifest.frames_per_direction):
				_fail("Frame count differs: " + behavior)
				return
	ActionClips.set_roots(["res://assets/generated/", "res://assets/candidates/"])
	print("V1 EXTRA ACTION ASSETS PASS")
	quit(0)


func _fail(problem: String) -> void:
	ActionClips.set_roots(["res://assets/generated/", "res://assets/candidates/"])
	push_error("V1 EXTRA ACTION ASSETS FAIL: " + problem)
	quit(1)
