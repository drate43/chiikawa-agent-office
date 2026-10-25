@tool
extends RefCounted

const DIRECTIONS := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
const PARTS := [
	"머리 실루엣", "귀 모양과 위치", "눈과 입의 위치", "몸통 비율",
	"팔과 다리", "꼬리 및 고유 무늬", "발 Pivot", "프레임별 외형 일관성"
]
const STATUSES := ["pending", "pass", "fix", "unknown"]
const FRAME_SIZE := 128
const SHEET_SIZE := Vector2i(512, 1024)


static func load_png(path: String, is_sheet: bool) -> Dictionary:
	if path.get_extension().to_lower() != "png" or not FileAccess.file_exists(path):
		return {"ok": false, "error": "PNG 파일을 선택해 주세요."}
	var image := Image.new()
	if image.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK or image.is_empty():
		return {"ok": false, "error": "PNG 이미지를 읽을 수 없습니다."}
	if image.get_format() != Image.FORMAT_RGBA8:
		return {"ok": false, "error": "PNG RGBA8 형식이 필요합니다."}
	if is_sheet and image.get_size() != SHEET_SIZE:
		return {"ok": false, "error": "시트 크기는 512×1024px이어야 합니다."}
	return {"ok": true, "image": image, "hash": FileAccess.get_sha256(path)}


static func frame_image(sheet: Image, direction: int, frame: int) -> Image:
	if sheet == null or sheet.get_size() != SHEET_SIZE:
		return null
	if direction < 0 or direction >= DIRECTIONS.size() or frame < 0 or frame >= 4:
		return null
	return sheet.get_region(Rect2i(frame * FRAME_SIZE, direction * FRAME_SIZE, FRAME_SIZE, FRAME_SIZE))


static func new_record() -> Dictionary:
	return {
		"version": 1,
		"reference_path": "", "sheet_path": "",
		"reference_hash": "", "sheet_hash": "",
		"official_reference_exists": false,
		"manual_approved": false,
		"stale": false,
		"reviews": {}
	}


static func review_key(direction: int, frame: int) -> String:
	return "%s:%d" % [DIRECTIONS[direction], frame]


static func update_stale(record: Dictionary) -> bool:
	var stale := false
	for kind in ["reference", "sheet"]:
		var path: String = record.get(kind + "_path", "")
		var expected: String = record.get(kind + "_hash", "")
		if expected != "" and (path == "" or FileAccess.get_sha256(path) != expected):
			stale = true
	record["stale"] = stale
	if stale:
		record["manual_approved"] = false
	return stale


static func save_record(path: String, record: Dictionary) -> Error:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(record, "\t") + "\n")
	file.close()
	return OK


static func load_record(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false, "error": "JSON 파일을 찾을 수 없습니다."}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return {"ok": false, "error": "JSON 문법이 올바르지 않습니다."}
	var parsed: Variant = json.data
	if typeof(parsed) != TYPE_DICTIONARY or parsed.get("version") != 1 or typeof(parsed.get("reviews")) != TYPE_DICTIONARY:
		return {"ok": false, "error": "지원하지 않는 검수 JSON입니다."}
	for key in ["reference_path", "sheet_path", "reference_hash", "sheet_hash"]:
		if typeof(parsed.get(key)) != TYPE_STRING:
			return {"ok": false, "error": "검수 JSON의 이미지 정보가 올바르지 않습니다."}
	for key in ["official_reference_exists", "manual_approved", "stale"]:
		if typeof(parsed.get(key)) != TYPE_BOOL:
			return {"ok": false, "error": "검수 JSON의 승인 정보가 올바르지 않습니다."}
	for reviews in parsed.reviews.values():
		if typeof(reviews) != TYPE_DICTIONARY:
			return {"ok": false, "error": "검수 JSON의 부위 기록이 올바르지 않습니다."}
		for entry in reviews.values():
			if typeof(entry) != TYPE_DICTIONARY or not STATUSES.has(entry.get("status")) or typeof(entry.get("memo")) != TYPE_STRING:
				return {"ok": false, "error": "검수 JSON의 상태 또는 메모가 올바르지 않습니다."}
	var record: Dictionary = parsed
	update_stale(record)
	return {"ok": true, "record": record}
