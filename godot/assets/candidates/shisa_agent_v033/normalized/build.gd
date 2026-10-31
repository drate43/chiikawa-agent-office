extends SceneTree
# Deterministic local PoC conversion of transparent shisa-agent PNGs.
# Run: godot --headless --path godot --script res://assets/candidates/shisa_agent_v033/normalized/build.gd
# Add -- --analyze to print source alpha statistics without writing files.

const FrameGeometry := preload("res://scripts/frame_geometry.gd")
const ROOT := "res://assets/candidates/shisa_agent_v033/"
const MAX_WIDTH := 116
const MAX_HEIGHT := 110
# This source has transparent corners but a solid gray scene rectangle behind the character.
const SCENE_BACKGROUND_EXCEPTIONS := {"kani/study.png": true}


func _initialize() -> void:
	var analyze_only := OS.get_cmdline_user_args().has("--analyze")
	var source_manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "manifest.json"))
	var output := {
		"version": 1,
		"source_manifest": "../manifest.json",
		"frame_size": [FrameGeometry.FRAME_SIZE, FrameGeometry.FRAME_SIZE],
		"foot_pivot": [int(FrameGeometry.FOOT_PIVOT.x), int(FrameGeometry.FOOT_PIVOT.y)],
		"target_body_height": FrameGeometry.TARGET_BODY_HEIGHT,
		"official_art": false,
		"approved_asset": false,
		"distribution_allowed": false,
		"runtime_registered": false,
		"files": [],
	}
	for entry in source_manifest.files:
		var source_path: String = ROOT + String(entry.candidate_path)
		var source_absolute := ProjectSettings.globalize_path(source_path)
		if FileAccess.get_sha256(source_absolute) != String(entry.candidate_sha256):
			push_error("Source changed: " + source_path)
			quit(1)
			return
		var image := Image.load_from_file(source_absolute)
		if image == null or image.is_empty():
			push_error("PNG could not load: " + source_path)
			quit(1)
			return
		image.convert(Image.FORMAT_RGBA8)
		var bounds := _alpha_bounds(image)
		var corners := _transparent_corners(image)
		var fraction := float(bounds.rect.get_area()) / float(image.get_width() * image.get_height())
		var record := {
			"character_id": entry.character_id,
			"slot": entry.slot,
			"source_path": entry.candidate_path,
			"source_sha256": entry.candidate_sha256,
			"source_size": [image.get_width(), image.get_height()],
			"source_alpha_bounds": [bounds.rect.position.x, bounds.rect.position.y, bounds.rect.size.x, bounds.rect.size.y],
			"transparent_corners": corners,
			"bounds_fraction": snappedf(fraction, 0.0001),
		}
		var cutout: bool = corners >= 3 and bounds.rect.size.x > 0 and bounds.rect.size.y > 0 and not SCENE_BACKGROUND_EXCEPTIONS.has(String(entry.candidate_path))
		if not cutout:
			record.excluded_reason = "embedded_opaque_scene_background" if SCENE_BACKGROUND_EXCEPTIONS.has(String(entry.candidate_path)) else "opaque_scene_or_background" if corners < 3 else "empty_alpha"
			output.files.append(record)
			if not analyze_only:
				var old_output := ProjectSettings.globalize_path(ROOT + "normalized/" + String(entry.candidate_path))
				if FileAccess.file_exists(old_output):
					DirAccess.remove_absolute(old_output)
			if analyze_only:
				print("EXCLUDE %s corners=%d bounds_fraction=%.3f bounds=%s" % [entry.candidate_path, corners, fraction, bounds.rect])
			continue
		var crop := image.get_region(bounds.rect)
		var body_height: int = FrameGeometry.body_height(crop)
		if body_height <= 0:
			record.excluded_reason = "empty_body"
			output.files.append(record)
			continue
		var desired_scale := FrameGeometry.TARGET_BODY_HEIGHT / float(body_height)
		var scale := minf(desired_scale, minf(float(MAX_WIDTH) / crop.get_width(), float(MAX_HEIGHT) / crop.get_height()))
		var size := Vector2i(maxi(1, roundi(crop.get_width() * scale)), maxi(1, roundi(crop.get_height() * scale)))
		var at := Vector2i(roundi(FrameGeometry.FOOT_PIVOT.x - size.x / 2.0), int(FrameGeometry.FOOT_PIVOT.y) - size.y)
		if analyze_only:
			print("INCLUDE %s corners=%d bounds_fraction=%.3f bounds=%s body=%d size=%s at=%s" % [entry.candidate_path, corners, fraction, bounds.rect, body_height, size, at])
			continue
		crop.fix_alpha_edges()
		crop.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
		var canvas := Image.create(FrameGeometry.FRAME_SIZE, FrameGeometry.FRAME_SIZE, false, Image.FORMAT_RGBA8)
		canvas.blit_rect(crop, Rect2i(Vector2i.ZERO, size), at)
		var relative := String(entry.candidate_path)
		var target_path := ROOT + "normalized/" + relative
		var target_absolute := ProjectSettings.globalize_path(target_path)
		DirAccess.make_dir_recursive_absolute(target_absolute.get_base_dir())
		if canvas.save_png(target_absolute) != OK:
			push_error("PNG could not save: " + target_path)
			quit(1)
			return
		record.normalized_path = relative
		record.normalized_sha256 = FileAccess.get_sha256(target_absolute)
		record.normalized_size = [FrameGeometry.FRAME_SIZE, FrameGeometry.FRAME_SIZE]
		record.normalized_alpha_bounds = [at.x, at.y, size.x, size.y]
		record.normalized_body_height = FrameGeometry.body_height(canvas)
		record.scale_limited = scale < desired_scale - 0.0001
		output.files.append(record)
	if not analyze_only:
		var manifest_path := ProjectSettings.globalize_path(ROOT + "normalized/manifest.json")
		var file := FileAccess.open(manifest_path, FileAccess.WRITE)
		file.store_string(JSON.stringify(output, "\t") + "\n")
		print("Normalized %d source PNG records" % output.files.size())
	quit()


func _alpha_bounds(image: Image) -> Dictionary:
	return {"rect": image.get_used_rect()}


func _transparent_corners(image: Image) -> int:
	var count := 0
	for point in [Vector2i(0, 0), Vector2i(image.get_width() - 1, 0), Vector2i(0, image.get_height() - 1), Vector2i(image.get_width() - 1, image.get_height() - 1)]:
		if image.get_pixelv(point).a <= 0.05:
			count += 1
	return count
