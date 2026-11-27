extends RefCounted

const SCHEMA_VERSION := 1
const MAX_HISTORY := 30
const WORK_TICKETS := ["labor", "labor_collect", "labor_stickers", "labor_scout"]
const REQUESTS := {
	"labor": {"action": "work", "title": "풀 뽑기 의뢰"},
	"labor_collect": {"action": "labor_collect", "title": "숲 채집 의뢰"},
	"labor_stickers": {"action": "labor_stickers", "title": "스티커 붙이기 의뢰"},
	"labor_scout": {"action": "labor_scout", "title": "토벌 의뢰"},
	"pochette": {"action": "pochette_visit", "title": "포셰트 가게 방문"},
	"ramen": {"action": "eat", "title": "라멘 가게에서 식사"},
	"ramen_help": {"action": "ramen_help", "title": "시사의 가게 돕기", "resident_id": "shisa"},
}
const STATUS_TITLES := {
	"accepted": "수락",
	"completed": "완료",
	"cancelled": "중단",
}

var _active := {}
var _history: Array[Dictionary] = []
var _sequence := 0
var _run_id := "%d:%d" % [int(Time.get_unix_time_from_system() * 1000000.0), get_instance_id()]


func accept(resident_id: String, staff_id: String, now: float) -> Dictionary:
	if resident_id.strip_edges().is_empty() or _active.has(resident_id) \
			or not _can_accept(resident_id, staff_id) or not _valid_time(now):
		return {}
	_sequence += 1
	var request_id := "armor-request:%s:%d" % [_run_id, _sequence]
	var entry := _entry(request_id, resident_id, staff_id, "accepted", now, 0.0, "")
	_active[resident_id] = entry
	return entry.duplicate()


func current(resident_id: String) -> Dictionary:
	return _active.get(resident_id, {}).duplicate()


# Only call from the game's finished-action boundary. Pass the request ID bound
# when scheduling the action to disambiguate late callbacks for the same action.
func complete(resident_id: String, action: String, now: float, request_id: String = "") -> Dictionary:
	var entry: Dictionary = _active.get(resident_id, {})
	if entry.is_empty() or entry.action != action \
			or (not request_id.is_empty() and entry.request_id != request_id):
		return {}
	return _finish(entry, "completed", now, "")


func cancel(resident_id: String, reason: String, now: float) -> Dictionary:
	var entry: Dictionary = _active.get(resident_id, {})
	if entry.is_empty():
		return {}
	return _finish(entry, "cancelled", now, reason)


func recent_entries(limit: int = 20) -> Array[Dictionary]:
	var recent: Array[Dictionary] = []
	for index in range(_history.size() - 1, _history.size() - 1 - clampi(limit, 0, _history.size()), -1):
		recent.append(_history[index].duplicate())
	return recent


func snapshot() -> Dictionary:
	return {"schema_version": SCHEMA_VERSION, "active": _active.values().duplicate(true),
		"history": _history.duplicate(true)}


func load_snapshot(value: Variant, now: float) -> void:
	_active.clear()
	_history.clear()
	if not value is Dictionary or value.get("schema_version") != SCHEMA_VERSION or not _valid_time(now):
		return
	var seen := {}
	var saved_history: Variant = value.get("history", [])
	if saved_history is Array:
		for saved in saved_history.slice(-MAX_HISTORY):
			var entry := _load_entry(saved)
			if entry.is_empty() or entry.status == "accepted" or seen.has(entry.request_id):
				continue
			seen[entry.request_id] = true
			_append_history(entry)
	var saved_active: Variant = value.get("active", [])
	if saved_active is Array:
		for saved in saved_active:
			var entry := _load_entry(saved)
			if entry.is_empty() or entry.status != "accepted" or seen.has(entry.request_id):
				continue
			seen[entry.request_id] = true
			# There is no in-flight action to resume in a restarted world.
			_finish(entry, "cancelled", maxf(now, entry.accepted_at), "restart")


func _finish(entry: Dictionary, status: String, now: float, reason: String) -> Dictionary:
	if not _valid_time(now) or now < entry.accepted_at:
		return {}
	var result := _entry(entry.request_id, entry.resident_id, entry.staff_id, status, entry.accepted_at, now, reason)
	_active.erase(entry.resident_id)
	_append_history(result)
	return result.duplicate()


func _append_history(entry: Dictionary) -> void:
	_history.append(entry)
	if _history.size() > MAX_HISTORY:
		_history.pop_front()


func _load_entry(saved: Variant) -> Dictionary:
	if not saved is Dictionary:
		return {}
	var request_id: Variant = saved.get("request_id")
	var resident_id: Variant = saved.get("resident_id")
	var staff_id: Variant = saved.get("staff_id")
	var status: Variant = saved.get("status")
	var accepted_at: Variant = saved.get("accepted_at")
	var ended_at: Variant = saved.get("ended_at")
	var reason: Variant = saved.get("reason", "")
	if not request_id is String or not request_id.begins_with("armor-request:") \
			or not resident_id is String or resident_id.strip_edges().is_empty() \
			or not staff_id is String or not _can_accept(resident_id, staff_id) \
			or not status is String or not STATUS_TITLES.has(status) \
			or not _valid_time(accepted_at) or not _valid_time(ended_at) or not reason is String:
		return {}
	if status != "accepted" and ended_at < accepted_at:
		return {}
	return _entry(request_id, resident_id, staff_id, status, float(accepted_at), float(ended_at), reason)


func _can_accept(resident_id: String, staff_id: String) -> bool:
	return REQUESTS.has(staff_id) and REQUESTS[staff_id].get("resident_id", resident_id) == resident_id


func _valid_time(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value)) and float(value) >= 0.0


func _entry(request_id: String, resident_id: String, staff_id: String, status: String, accepted_at: float, ended_at: float, reason: String) -> Dictionary:
	var definition: Dictionary = REQUESTS[staff_id]
	return {"request_id": request_id, "resident_id": resident_id, "staff_id": staff_id,
		"action": definition.action, "status": status, "title": definition.title,
		"status_title": STATUS_TITLES[status], "accepted_at": accepted_at, "ended_at": ended_at,
		"reason": reason, "source": "virtual_life"}
