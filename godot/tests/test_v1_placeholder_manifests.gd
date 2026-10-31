extends SceneTree
# Every current behavior has a local candidate clip for each character; aliases keep their source sheets intact.

const ActionClips := preload("res://scripts/action_clips.gd")
const IDS := ["chiikawa", "hachiware", "usagi", "momonga", "kurimanju", "rakko", "shisa", "kani"]
const MAIN_IDS := ["chiikawa", "hachiware", "usagi"]


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var catalog = JSON.parse_string(FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../contracts/action_catalog.json")))
	ActionClips.set_roots(["res://assets/candidates/"])
	var alias_count := 0
	for character_id in IDS:
		var folder := "res://assets/candidates/%s_action_clips/" % character_id
		var index = JSON.parse_string(FileAccess.get_file_as_string(folder + "index.json"))
		var by_behavior := {}
		for entry in index.clips:
			var manifest = JSON.parse_string(FileAccess.get_file_as_string(folder + entry))
			if not by_behavior.has(manifest.behavior):
				by_behavior[manifest.behavior] = manifest
			if not manifest.has("reused_from_manifest"):
				continue
			alias_count += 1
			var source = JSON.parse_string(FileAccess.get_file_as_string(folder + manifest.reused_from_manifest))
			var sheet_path: String = folder.path_join(String(entry).get_base_dir()).path_join(String(manifest.sheet_path))
			if String(manifest.sheet_path).begins_with("res://"):
				sheet_path = String(manifest.sheet_path)
			if not manifest.representative_picture or manifest.distribution_allowed or manifest.sheet_sha256 != source.sheet_sha256 or FileAccess.get_sha256(ProjectSettings.globalize_path(sheet_path)) != manifest.sheet_sha256:
				_fail("Alias source or sheet hash differs: " + character_id + "/" + entry)
				return
			if manifest.frames_per_direction != source.frames_per_direction or manifest.fps != source.fps:
				_fail("Alias frame contract differs: " + character_id + "/" + entry)
				return
		var clips = ActionClips.new(character_id)
		for behavior in catalog.behaviors:
			var name: String = behavior.behavior
			if behavior.activity == "character_unique" and (character_id not in MAIN_IDS or behavior.character_id != character_id):
				continue
			if name in ["sleeping", "waking_up"] and not by_behavior.has(name):
				continue # Dedicated art is optional; test_rest_sleep_hard_pull verifies the actual motion fallback.
			if not by_behavior.has(name) or not clips.by_variant.has(name):
				_fail("Missing catalog clip: " + character_id + "/" + name)
				return
			var direction: String = by_behavior[name].directions[0]
			if clips.animation_for(name, direction).is_empty():
				_fail("Catalog clip cannot be selected: " + character_id + "/" + name)
				return
			if by_behavior[name].has("reused_from_manifest") and (by_behavior[name].loop_policy != behavior.loop_policy or by_behavior[name].canon_status != behavior.canon_status):
				_fail("Alias catalog metadata differs: " + character_id + "/" + name)
				return
	ActionClips.set_roots(["res://assets/generated/", "res://assets/candidates/"])
	print("V1 PLACEHOLDER MANIFESTS PASS: %d shared-sheet aliases" % alias_count)
	quit(0)


func _fail(problem: String) -> void:
	ActionClips.set_roots(["res://assets/generated/", "res://assets/candidates/"])
	push_error("V1 PLACEHOLDER MANIFESTS FAIL: " + problem)
	quit(1)
