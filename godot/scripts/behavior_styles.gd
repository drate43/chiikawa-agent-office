extends RefCounted

const DATA_PATH := "res://data/behavior_styles.json"
const DEFAULT_STYLE := "cautious"

static var _cache: Dictionary = {}


static func _styles() -> Dictionary:
	if _cache.is_empty():
		var file := FileAccess.open(DATA_PATH, FileAccess.READ)
		var parsed = null if file == null else JSON.parse_string(file.get_as_text())
		if parsed is Dictionary:
			_cache = parsed
	return _cache


static func value(style: String, key: String) -> Variant:
	var styles := _styles()
	var table: Dictionary = styles.get(style, styles.get(DEFAULT_STYLE, {}))
	if not table.has(key):
		table = styles.get(DEFAULT_STYLE, {})
	return table.get(key)


static func color(style: String, key: String) -> Color:
	return Color(String(value(style, key)))


static func vectors(style: String, key: String) -> Array[Vector2]:
	var result: Array[Vector2] = []
	var items = value(style, key)
	if items is Array:
		for pair in items:
			if pair is Array and pair.size() >= 2:
				result.append(Vector2(float(pair[0]), float(pair[1])))
	return result
