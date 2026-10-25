extends SceneTree

# 에셋 빌더의 mirrored_from 지원(반전 빌드·파일 불필요·미승인 차단·기존 source 호환)을 검사한다.
const CanonData = preload("res://addons/character_canon_inspector/canon_data.gd")
const DRAWN := ["N", "NE", "E", "SE", "S"]
const MIRRORED := {"W": "E", "NW": "NE", "SW": "SE"}

var failures := 0
var temp := "/private/tmp/chiikawa_mirror_build_%d" % OS.get_process_id()
var sample: Dictionary
var builder: Script


func _initialize() -> void:
	builder = load("res://../tools/asset_pipeline/build.gd")
	DirAccess.make_dir_recursive_absolute(temp)
	sample = CanonData.load_png(ProjectSettings.globalize_path("res://assets/samples/sample_walk_8dir.png"), true)
	_check(sample.ok, "synthetic sample loads")
	if not sample.ok:
		quit(1)
		return
	var created: Array[String] = []

	var source := _source("mirror_test_a_%d" % OS.get_process_id(), DRAWN, MIRRORED)
	_check(not source.walk_frames.has("W") and not source.poses.has("W"), "mirrored directions have no files")
	var built: Dictionary = builder.build(_write(source))
	_check(built.ok, "5 drawn directions + mirrored_from build")
	if built.ok:
		created.append(built.candidate_path)
		_check(not built.release_ready, "mirrored build without review stays candidate")
		var folder: String = built.candidate_path
		var sheet := CanonData.load_png(ProjectSettings.globalize_path(folder.path_join("walk.png")), true)
		for target in MIRRORED:
			for column in range(4):
				var expected: Image = CanonData.frame_image(sheet.image, CanonData.DIRECTIONS.find(MIRRORED[target]), column).duplicate()
				expected.flip_x()
				var actual: Image = CanonData.frame_image(sheet.image, CanonData.DIRECTIONS.find(target), column)
				_check(expected.get_data() == actual.get_data(), "%s:%d is exact flip of %s" % [target, column, MIRRORED[target]])
		var animation: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ProjectSettings.globalize_path(folder.path_join("animation.json"))))
		_check(animation.get("mirrored_from") == MIRRORED, "animation.json records mirrored_from")

	var unapproved := _source("mirror_test_b_%d" % OS.get_process_id(), DRAWN, MIRRORED)
	unapproved.poses.E.approved = false
	_check(not builder.build(_write(unapproved)).ok, "unapproved drawn source direction still blocks")
	var bad_hash := _source("mirror_test_b_%d" % OS.get_process_id(), DRAWN, MIRRORED)
	bad_hash.poses.NE.sha256 = "0".repeat(64)
	_check(not builder.build(_write(bad_hash)).ok, "changed drawn pose hash still blocks")
	var missing := _source("mirror_test_b_%d" % OS.get_process_id(), DRAWN, MIRRORED)
	missing.walk_frames.SE.pop_back()
	_check(not builder.build(_write(missing)).ok, "missing frame of mirror source still blocks")
	var without_mirror := _source("mirror_test_b_%d" % OS.get_process_id(), DRAWN, {})
	_check(not builder.build(_write(without_mirror)).ok, "undeclared undrawn directions still blocked")
	var chained := _source("mirror_test_b_%d" % OS.get_process_id(), DRAWN, {"W": "E", "SW": "W", "NW": "NE"})
	_check(not builder.build(_write(chained)).ok, "mirroring from a mirrored direction rejected")
	var redundant := _source("mirror_test_b_%d" % OS.get_process_id(), CanonData.DIRECTIONS, MIRRORED)
	_check(not builder.build(_write(redundant)).ok, "files for a mirrored direction rejected")

	var legacy := _source("mirror_test_c_%d" % OS.get_process_id(), CanonData.DIRECTIONS, {})
	_check(not legacy.has("mirrored_from"), "legacy source has no mirrored_from")
	var legacy_built: Dictionary = builder.build(_write(legacy))
	_check(legacy_built.ok, "legacy 8 drawn directions build")
	if legacy_built.ok:
		created.append(legacy_built.candidate_path)
		var legacy_sheet := CanonData.load_png(ProjectSettings.globalize_path(legacy_built.candidate_path.path_join("walk.png")), true)
		_check(legacy_sheet.image.get_data() == sample.image.get_data(), "legacy sheet equals drawn frames unchanged")
		var legacy_animation: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ProjectSettings.globalize_path(legacy_built.candidate_path.path_join("animation.json"))))
		_check(not legacy_animation.has("mirrored_from"), "legacy animation.json has no mirrored_from")

	for folder in created:
		_remove_dir(ProjectSettings.globalize_path(folder))
	_remove_dir(temp)
	print("Asset builder mirror tests: %d failure(s)" % failures)
	quit(0 if failures == 0 else 1)


func _source(id: String, directions: Array, mirrored: Dictionary) -> Dictionary:
	var source := {"version": 1, "character_id": id, "display_name": "Mirror fixture", "distribution_allowed": false, "fps": 6, "foot_pivot": [64, 112], "review_path": "", "poses": {}, "walk_frames": {}}
	if not mirrored.is_empty():
		source["mirrored_from"] = mirrored
	for direction in directions:
		var row: int = CanonData.DIRECTIONS.find(direction)
		var frame_paths := []
		for column in range(4):
			var path := temp.path_join("%s_%d.png" % [direction, column])
			CanonData.frame_image(sample.image, row, column).save_png(path)
			frame_paths.append(path)
		source.walk_frames[direction] = frame_paths
		var pose_path := temp.path_join(direction + "_pose.png")
		CanonData.frame_image(sample.image, row, 0).save_png(pose_path)
		source.poses[direction] = {"path": pose_path, "sha256": FileAccess.get_sha256(pose_path), "approved": true}
	return source


func _write(source: Dictionary) -> String:
	var path := temp.path_join("source.json")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(source))
	file.close()
	return path


func _remove_dir(path: String) -> void:
	for name in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(name))
	DirAccess.remove_absolute(path)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: " + label)
	else:
		failures += 1
		push_error("FAIL: " + label)
