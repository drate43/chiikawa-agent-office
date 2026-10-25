extends RefCounted

const CanonData = preload("res://addons/character_canon_inspector/canon_data.gd")


static func validate(character_path: String, animation_path: String, review_path: String) -> Dictionary:
	var errors := PackedStringArray()
	var character := _read_json(character_path)
	var animation := _read_json(animation_path)
	var review := CanonData.load_record(review_path)
	if not character.ok:
		errors.append("character: " + character.error)
	if not animation.ok:
		errors.append("animation: " + animation.error)
	if not review.ok:
		errors.append("review: " + review.error)
	if not errors.is_empty():
		return {"ok": false, "errors": errors}

	var c: Dictionary = character.data
	var a: Dictionary = animation.data
	var r: Dictionary = review.record
	if c.get("version") != 1 or not _valid_id(c.get("character_id")) or not _nonempty_string(c.get("display_name")) or typeof(c.get("distribution_allowed")) != TYPE_BOOL:
		errors.append("character manifest v1 필드가 올바르지 않습니다.")
	if a.get("version") != 1 or not _valid_id(a.get("character_id")) or not _valid_id(a.get("animation_id")):
		errors.append("animation manifest v1 식별자가 올바르지 않습니다.")
	if a.get("layout") != "direction_rows_frame_columns" or a.get("directions") != CanonData.DIRECTIONS or a.get("frames_per_direction") != 4 or a.get("frame_size") != 128:
		errors.append("animation manifest의 8방향·4프레임·128px 규격이 맞지 않습니다.")
	if not _nonempty_string(a.get("sheet_path")) or not _valid_hash(a.get("sheet_sha256")):
		errors.append("animation manifest의 시트 경로·해시가 올바르지 않습니다.")
	if not errors.is_empty():
		return {"ok": false, "errors": errors}

	if c.character_id != a.character_id:
		errors.append("캐릭터 ID가 두 manifest에서 다릅니다.")
	var sheet: Dictionary = CanonData.load_png(a.sheet_path, true)
	if not sheet.ok:
		errors.append("sprite sheet: " + sheet.error)
	else:
		if sheet.hash != a.sheet_sha256:
			errors.append("sprite sheet SHA-256이 manifest와 다릅니다.")
		for direction in range(8):
			for frame in range(4):
				var cell: Image = CanonData.frame_image(sheet.image, direction, frame)
				if cell == null or cell.get_size() != Vector2i(128, 128):
					errors.append("32프레임 추출에 실패했습니다.")
					break
	if r.sheet_hash != a.sheet_sha256:
		errors.append("검수한 시트 해시가 animation manifest와 다릅니다.")
	var frame_key_pattern := RegEx.create_from_string("^(N|NE|E|SE|S|SW|W|NW):[0-3]$")
	for key in r.reviews.keys():
		if frame_key_pattern.search(key) == null:
			errors.append("검수 프레임 키가 올바르지 않습니다: " + key)
	if r.reference_path == "" or not _valid_hash(r.reference_hash):
		errors.append("검수 Reference 경로·해시가 없습니다.")
	else:
		var reference: Dictionary = CanonData.load_png(r.reference_path, false)
		if not reference.ok or reference.hash != r.reference_hash:
			errors.append("검수 Reference PNG 또는 해시가 올바르지 않습니다.")
	if r.stale:
		errors.append("검수 결과가 stale입니다.")
	if not r.official_reference_exists:
		errors.append("공식 자료 존재가 확인되지 않았습니다.")
	if not r.manual_approved:
		errors.append("수동 검수 승인이 없습니다.")
	if not c.distribution_allowed:
		errors.append("에셋 배포 권한이 없습니다.")
	return {"ok": errors.is_empty(), "errors": errors}


static func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false, "error": "JSON 파일을 찾을 수 없습니다."}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return {"ok": false, "error": "JSON 객체를 읽을 수 없습니다."}
	return {"ok": true, "data": json.data}


static func _valid_id(value: Variant) -> bool:
	if typeof(value) != TYPE_STRING:
		return false
	var pattern := RegEx.create_from_string("^[a-z0-9][a-z0-9_-]*$")
	return pattern.search(value) != null


static func _nonempty_string(value: Variant) -> bool:
	return typeof(value) == TYPE_STRING and not value.is_empty()


static func _valid_hash(value: Variant) -> bool:
	if typeof(value) != TYPE_STRING:
		return false
	var pattern := RegEx.create_from_string("^[a-f0-9]{64}$")
	return pattern.search(value) != null
