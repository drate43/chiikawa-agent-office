extends SceneTree

const CanonData = preload("res://addons/character_canon_inspector/canon_data.gd")

var failures := 0


func _initialize() -> void:
	var validator_script: Script = load(get_script().resource_path.get_base_dir().path_join("asset_validator.gd"))
	var root_dir := ProjectSettings.globalize_path("res://project.godot").get_base_dir().get_base_dir()
	var schemas := root_dir.path_join("contracts/schemas")
	var character_schema: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(schemas.path_join("character.schema.json")))
	var animation_schema: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(schemas.path_join("animation.schema.json")))
	var review_schema: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(schemas.path_join("review.schema.json")))
	_check(character_schema.get("$schema") == "https://json-schema.org/draft/2020-12/schema", "character schema parses")
	_check(animation_schema.get("$schema") == "https://json-schema.org/draft/2020-12/schema", "animation schema parses")
	_check(review_schema.get("$schema") == "https://json-schema.org/draft/2020-12/schema", "review schema parses")
	for key in CanonData.new_record().keys():
		_check(review_schema.required.has(key), "legacy review requires " + key)
	_check(character_schema.required.has("distribution_allowed"), "distribution right is a separate character field")
	_check(review_schema.required.has("official_reference_exists") and review_schema.required.has("manual_approved"), "provenance and approval are separate review fields")
	_check(animation_schema.properties.directions.const == CanonData.DIRECTIONS, "schema direction order matches Inspector")

	var temp_dir := "/tmp/chiikawa_asset_pipeline_%d" % OS.get_process_id()
	DirAccess.make_dir_absolute(temp_dir)
	var character_path := temp_dir.path_join("character.json")
	var animation_path := temp_dir.path_join("animation.json")
	var review_path := temp_dir.path_join("review.json")
	var sheet_path := ProjectSettings.globalize_path("res://assets/samples/sample_walk_8dir.png")
	var reference_path := ProjectSettings.globalize_path("res://assets/samples/sample_reference.png")
	var character := {"version": 1, "character_id": "synthetic_test", "display_name": "Synthetic test", "distribution_allowed": true}
	var animation := {
		"version": 1, "character_id": "synthetic_test", "animation_id": "walk",
		"layout": "direction_rows_frame_columns", "directions": CanonData.DIRECTIONS,
		"frames_per_direction": 4, "frame_size": 128,
		"sheet_path": sheet_path, "sheet_sha256": FileAccess.get_sha256(sheet_path)
	}
	var review: Dictionary = CanonData.new_record()
	review.reference_path = reference_path
	review.reference_hash = FileAccess.get_sha256(reference_path)
	review.sheet_path = sheet_path
	review.sheet_hash = animation.sheet_sha256
	review.official_reference_exists = true
	review.manual_approved = true
	_write_json(character_path, character)
	_write_json(animation_path, animation)
	CanonData.save_record(review_path, review)
	_check(validator_script.validate(character_path, animation_path, review_path).ok, "valid synthetic fixture passes all gates")
	var output := []
	var cli_path: String = get_script().resource_path.get_base_dir().path_join("validate.gd")
	var exit_code := OS.execute(OS.get_executable_path(), PackedStringArray([
		"--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", cli_path,
		"--", character_path, animation_path, review_path
	]), output, true)
	_check(exit_code == 0 and not output.is_empty() and output[0].contains("PASS:"), "CLI validates manifests end to end")

	character.distribution_allowed = false
	_write_json(character_path, character)
	_check(not validator_script.validate(character_path, animation_path, review_path).ok, "missing distribution permission rejected")
	character.distribution_allowed = true
	_write_json(character_path, character)
	review.manual_approved = false
	CanonData.save_record(review_path, review)
	_check(not validator_script.validate(character_path, animation_path, review_path).ok, "missing human approval rejected")
	review.manual_approved = true
	review.official_reference_exists = false
	CanonData.save_record(review_path, review)
	_check(not validator_script.validate(character_path, animation_path, review_path).ok, "missing official evidence rejected")
	review.official_reference_exists = true
	CanonData.save_record(review_path, review)
	review.reference_hash = ""
	CanonData.save_record(review_path, review)
	_check(not validator_script.validate(character_path, animation_path, review_path).ok, "missing reference hash rejected")
	review.reference_hash = FileAccess.get_sha256(reference_path)
	CanonData.save_record(review_path, review)
	animation.sheet_sha256 = "0".repeat(64)
	_write_json(animation_path, animation)
	_check(not validator_script.validate(character_path, animation_path, review_path).ok, "manifest hash mismatch rejected")
	animation.sheet_sha256 = review.sheet_hash
	animation.sheet_path = ProjectSettings.globalize_path("res://assets/samples/invalid_sheet.png")
	_write_json(animation_path, animation)
	_check(not validator_script.validate(character_path, animation_path, review_path).ok, "invalid sheet dimensions rejected")
	var rgb_path := temp_dir.path_join("rgb_sheet.png")
	var rgb_image := Image.create(512, 1024, false, Image.FORMAT_RGB8)
	rgb_image.fill(Color.WHITE)
	rgb_image.save_png(rgb_path)
	animation.sheet_path = rgb_path
	animation.sheet_sha256 = FileAccess.get_sha256(rgb_path)
	_write_json(animation_path, animation)
	_check(not validator_script.validate(character_path, animation_path, review_path).ok, "PNG without alpha channel rejected")
	animation.sheet_path = sheet_path
	animation.sheet_sha256 = review.sheet_hash
	animation.directions = ["S", "SE", "E", "NE", "N", "NW", "W", "SW"]
	_write_json(animation_path, animation)
	_check(not validator_script.validate(character_path, animation_path, review_path).ok, "incorrect direction order rejected")
	animation.directions = CanonData.DIRECTIONS
	_write_json(animation_path, animation)
	review.reviews["SIDE:0"] = {}
	CanonData.save_record(review_path, review)
	_check(not validator_script.validate(character_path, animation_path, review_path).ok, "invalid review frame key rejected")
	for path in [character_path, animation_path, review_path, rgb_path]:
		DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(temp_dir)
	print("Asset pipeline tests: %d failure(s)" % failures)
	quit(0 if failures == 0 else 1)


func _write_json(path: String, value: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(value))
	file.close()


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: " + label)
	else:
		failures += 1
		push_error("FAIL: " + label)
