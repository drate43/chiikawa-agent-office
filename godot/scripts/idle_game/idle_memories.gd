extends RefCounted

# Only completed, witnessed scenes can provide names. Keep the first cast even
# after an entry ages out of the journal or a resident leaves the village.
const CHAPTERS := [
	["첫 낮잠", ["daily_work", "cushion_nap"]],
	["다시 만난 두 사람", ["snack_share", "shared_shade"]],
	["마을의 하루", ["daily_rest", "daily_meal", "friends_greet", "tidy_help"]],
	["길을 나서면", ["pochette_visit", "east_visit", "anoko_recall"]],
	["꽃과 열매", ["garden_flower", "garden_berry"]],
]
const ResidentRules := preload("res://scripts/rules/idle_resident_rules.gd")
const PAIRS := ["friends_greet", "tidy_help", "snack_share", "shared_shade", "garden_flower", "garden_berry"]

var firsts := {}
# All unique snack pairs count. Only the oldest pair gets first choice of a free partner.
var _pairs := []
var pending: Array:
	get:
		return _pairs.front() if not _pairs.is_empty() else []
var reunited := []


static func _valid_group(scene: String, cast: Array) -> bool:
	if cast.size() == 2:
		return cast[0] != cast[1]
	if scene != "friends_greet" or cast.size() != 3:
		return false
	for i in cast.size():
		if not ResidentRules.share_activity(cast[i], cast[(i + 1) % cast.size()], "walk"):
			return false
	return true


func observe(scene: String, participants: Array) -> bool:
	if scene.is_empty() or participants.is_empty():
		return false
	var cast := participants.duplicate()
	if scene in PAIRS:
		if not _valid_group(scene, cast):
			return false
		cast.sort()
	var changed := not firsts.has(scene)
	if changed:
		firsts[scene] = cast
	if reunited.is_empty():
		if scene == "snack_share" and not _pairs.has(cast) and ResidentRules.share_activity(cast[0], cast[1], "shared_shade"):
			_pairs.append(cast.duplicate())
			return true
		if scene == "shared_shade" and _pairs.has(cast):
			reunited = cast
			_pairs.clear()
			return true
	return changed


func partner(id: String) -> String:
	for pair: Array in _pairs:
		if id in pair:
			return pair[1 - pair.find(id)]
	return ""


func available_pair(ready: Dictionary) -> Array:
	for pair: Array in _pairs:
		if ready.has(pair[0]) and ready.has(pair[1]):
			return pair
	return []


func departure(id: String) -> void:
	_pairs = _pairs.filter(func(pair: Array) -> bool: return id not in pair)


func snapshot() -> Dictionary:
	return {"firsts": firsts, "pairs": _pairs, "reunited": reunited}.duplicate(true)


func restore(data: Variant, journal: Array, discoveries: Dictionary, catalog: Dictionary, residents: Array) -> void:
	firsts.clear()
	_pairs.clear()
	reunited.clear()
	if data == null:
		# Pre-album saves can recover only surviving journal evidence, in time order.
		for event: Dictionary in journal:
			var scene := String(event.get("scene_id", ""))
			if discoveries.has(scene) and event.get("observed") == true and event.get("status") == "completed":
				observe(scene, _valid_cast(scene, event.get("resident_ids"), catalog))
	elif data is Dictionary and data.get("firsts") is Dictionary:
		for chapter: Array in CHAPTERS:
			for scene: String in chapter[1]:
				if discoveries.has(scene):
					var cast := _valid_cast(scene, data.firsts.get(scene), catalog)
					if not cast.is_empty():
						firsts[scene] = cast
		if firsts.has("snack_share"):
			if firsts.has("shared_shade"):
				reunited = _valid_cast("shared_shade", data.get("reunited"), catalog)
			if reunited.is_empty():
				var pairs: Variant = data.get("pairs", [data.get("pending")])
				if pairs is Array:
					for ids in pairs.slice(0, catalog.size() * catalog.size()):
						var pair := _valid_cast("snack_share", ids, catalog)
						if not pair.is_empty() and not _pairs.has(pair):
							_pairs.append(pair)
	var present := residents.map(func(entry: Dictionary): return entry.character_id)
	_pairs = _pairs.filter(func(pair: Array) -> bool: return pair[0] in present and pair[1] in present and ResidentRules.share_activity(pair[0], pair[1], "shared_shade"))


func _valid_cast(scene: String, ids: Variant, catalog: Dictionary) -> Array:
	if not ids is Array or ids.is_empty() or ids.size() > catalog.size():
		return []
	var result := []
	for id in ids:
		if not id is String or not catalog.has(id) or id in result:
			return []
		result.append(id)
	if scene in PAIRS:
		if not _valid_group(scene, result):
			return []
		result.sort()
	elif scene != "anoko_recall" and result.size() != 1:
		return []
	return result
