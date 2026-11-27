extends RefCounted

# Local candidate walks only. A roster is game state, not an agent assignment.
const WALKS := {
	"chiikawa": "res://assets/candidates/chiikawa_walk_v2_runtime/walk.res",
	"hachiware": "res://assets/candidates/hachiware_existing_walk_20261105/v3_walk.res",
	"usagi": "res://assets/candidates/usagi_walk_runtime/walk.res",
	"shisa": "res://assets/candidates/shisa_v1_walk_runtime/walk.res",
	"kani": "res://assets/candidates/kani_v1_walk_runtime/walk.res",
	"rakko": "res://assets/candidates/rakko_v1_walk_runtime/walk.res",
	"kurimanju": "res://assets/candidates/kurimanju_v1_walk_runtime/walk.res",
	"momonga": "res://assets/candidates/momonga_v1_walk_runtime/walk.res"}
const DEFAULT_IDS := ["chiikawa", "hachiware", "usagi", "shisa", "kani", "rakko", "kurimanju", "momonga"]
var _residents: Array[Dictionary] = []


func _init() -> void:
	for id in DEFAULT_IDS:
		_residents.append({"character_id": id, "home_id": id})


func catalog() -> Dictionary:
	return WALKS.duplicate()


# Candidate characters exclude both current residents and active visitor/temporary roles.
func available(occupied_ids: Array = []) -> Array[String]:
	var result: Array[String] = []
	for id in WALKS:
		if occupied_ids.has(id):
			continue
		if _residents.any(func(resident): return resident.character_id == id):
			continue
		result.append(id)
	return result


# Restore atomically; missing roster receives the current default cast.
# occupied_ids must contain currently visible visitor and temporary cast identities.
func restore(saved: Dictionary, occupied_ids: Array = []) -> bool:
	var entries: Variant = saved.get("residents", null)
	if entries == null:
		entries = []
		for id in DEFAULT_IDS:
			entries.append({"character_id": id, "home_id": id})
	if not entries is Array or entries.size() > WALKS.size():
		return false
	var next: Array[Dictionary] = []
	var ids := {}
	var homes := {}
	for entry in entries:
		if not entry is Dictionary or not entry.get("character_id") is String or not entry.get("home_id") is String:
			return false
		var id: String = entry.character_id
		var home: String = entry.home_id
		if not WALKS.has(id) or home.strip_edges().is_empty() or ids.has(id) or homes.has(home) or occupied_ids.has(id):
			return false
		ids[id] = true
		homes[home] = true
		next.append({"character_id": id, "home_id": home})
	_residents = next
	return true


func admit(character_id: String, home_id: String, occupied_ids: Array = []) -> bool:
	if not WALKS.has(character_id) or home_id.strip_edges().is_empty() or occupied_ids.has(character_id):
		return false
	for resident in _residents:
		if resident.character_id == character_id or resident.home_id == home_id:
			return false
	_residents.append({"character_id": character_id, "home_id": home_id})
	return true


func remove(character_id: String) -> bool:
	for index in range(_residents.size()):
		if _residents[index].character_id == character_id:
			_residents.remove_at(index)
			return true
	return false


func snapshot() -> Dictionary:
	return {"residents": _residents.duplicate(true)}
