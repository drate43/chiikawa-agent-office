extends SceneTree
# Local PoC only: fill unillustrated catalog behaviors with another existing clip of the same character.
# Shares the existing sheet PNG and records its SHA-256. Never edits source clips or image files.

const ActionClips := preload("res://scripts/action_clips.gd")
const IDS := ["chiikawa", "hachiware", "usagi", "momonga", "kurimanju", "rakko", "shisa", "kani"]
const MAIN_IDS := ["chiikawa", "hachiware", "usagi"]
const PREFER := {
	"idle": ["resting", "waiting", "eating"],
	"grass_pull": ["gathering", "waiting", "idle"],
	"gathering": ["grass_pull", "studying", "idle"],
	"studying": ["qualification_exam", "waiting", "idle"],
	"qualification_exam": ["studying", "waiting", "idle"],
	"hunting": ["grass_pull", "surprised", "waiting"],
	"waiting": ["idle", "resting", "studying"],
	"receive_reward": ["celebrating", "waiting", "idle"],
	"eating": ["resting", "waiting", "idle"],
	"resting": ["idle", "waiting", "eating"],
	"surprised": ["disappointed", "celebrating", "waiting"],
	"celebrating": ["receive_reward", "surprised", "idle"],
	"disappointed": ["surprised", "waiting", "idle"],
	"sticker_work": ["studying", "waiting", "receive_reward", "idle"],
	"sleeping": ["resting", "idle", "waiting"],
	"waking_up": ["idle", "waiting", "resting"],
	"grass_pull_hard": ["grass_pull", "gathering", "idle"],
}


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var catalog = JSON.parse_string(FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../contracts/action_catalog.json")))
	if not catalog is Dictionary:
		push_error("Action catalog could not load")
		quit(1)
		return
	for character_id in IDS:
		var folder := "res://assets/candidates/%s_action_clips/" % character_id
		var index_path := folder + "index.json"
		var index = JSON.parse_string(FileAccess.get_file_as_string(index_path))
		if not index is Dictionary or not index.get("clips") is Array:
			push_error("Missing clip index: " + character_id)
			quit(1)
			return
		var sources := {}
		for entry in index.clips:
			var source = JSON.parse_string(FileAccess.get_file_as_string(folder + entry))
			if source is Dictionary and not sources.has(source.behavior):
				sources[source.behavior] = {"entry": entry, "manifest": source}
		var added := 0
		for behavior in catalog.behaviors:
			var action_id: String = behavior.behavior
			if behavior.activity == "character_unique" and (character_id not in MAIN_IDS or behavior.character_id != character_id):
				continue
			if sources.has(action_id):
				continue
			var preferences: Array = PREFER.get(action_id, [])
			if behavior.activity == "character_unique":
				preferences = ["grass_pull"] if action_id.ends_with("_01") else ["hunting", "grass_pull"] if action_id.ends_with("_02") else ["celebrating", "receive_reward"]
			var source_entry := ""
			for choice in preferences:
				if sources.has(choice):
					source_entry = choice
					break
			if source_entry.is_empty():
				source_entry = String(sources.keys()[0])
			var selected: Dictionary = sources[source_entry]
			var original: Dictionary = selected.manifest
			var original_sheet: String = folder.path_join(String(selected.entry).get_base_dir()).path_join(String(original.sheet_path))
			var hash := FileAccess.get_sha256(ProjectSettings.globalize_path(original_sheet))
			if hash.is_empty() or hash != String(original.sheet_sha256):
				push_error("Source sheet hash mismatch: " + original_sheet)
				quit(1)
				return
			var target_folder := folder + action_id + "/"
			var target_manifest := {
				"version": 1, "character_id": character_id, "action_id": action_id, "behavior": action_id,
				"directions": original.directions, "frames_per_direction": original.frames_per_direction,
				"fps": original.fps, "frame_size": original.frame_size, "foot_pivot": original.foot_pivot,
				"loop_policy": behavior.loop_policy, "canon_status": behavior.canon_status,
				"original_reference_url": behavior.get("original_reference_url", ""),
				"sheet_path": "../%s/%s" % [String(selected.entry).get_base_dir(), original.sheet_path],
				"sheet_sha256": hash, "representative_picture": true, "distribution_allowed": false,
				"reused_from_manifest": selected.entry,
				"temporary_source": "Same-character temporary picture reused from %s (%s)" % [selected.entry, original.get("temporary_source", "")],
			}
			if original.has("mirrored_from"):
				target_manifest.mirrored_from = original.mirrored_from
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(target_folder))
			var file := FileAccess.open(target_folder + "action.json", FileAccess.WRITE)
			file.store_string(JSON.stringify(target_manifest, "\t") + "\n")
			index.clips.append(action_id + "/action.json")
			added += 1
		var output := FileAccess.open(index_path, FileAccess.WRITE)
		output.store_string(JSON.stringify(index, "\t") + "\n")
		print("%s: %d shared-sheet placeholder manifests added" % [character_id, added])
	quit(0)
