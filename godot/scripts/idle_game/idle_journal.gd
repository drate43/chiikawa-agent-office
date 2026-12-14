extends RefCounted

# Only the world's observed virtual-life completion boundary may call record().
# No Bridge subscription, offline simulation, economy writes or file I/O lives here.
# Retention and duplicate protection cover the same latest 300 entries / seven days.
const SCHEMA_VERSION := 1
const MAX_ENTRIES := 300
const MAX_AGE_SECONDS := 7 * 24 * 3600

var _content: Dictionary = {}
var _entries: Array[Dictionary] = []


func configure(content: Dictionary) -> void:
	_content = content.duplicate(true)
	_entries.clear()


# Required: event_id, source="virtual_life", status="completed", observed=true,
# action, resident_ids and at (Unix seconds). scene_id may be empty.
# A caller-supplied clock is only needed for deterministic tests.
func record(event: Dictionary, now: float = -1.0) -> bool:
	if now < 0.0:
		now = Time.get_unix_time_from_system()
	_prune(now)
	var entry := _validated(event, now)
	if entry.is_empty():
		return false
	for previous in _entries:
		if previous.event_id == entry.event_id:
			return false
	_insert_by_time(entry)
	_prune(now)
	return true


# JSON-safe value for the game's existing atomic save; callers receive a copy.
func snapshot() -> Dictionary:
	return {"schema_version": SCHEMA_VERSION, "entries": _entries.duplicate(true)}


func entry_count() -> int:
	return _entries.size()


# Missing journal in older game saves becomes an empty diary. Damage drops only
# invalid entries; unknown journal versions are not interpreted as this schema.
func load_snapshot(value: Variant, now: float = -1.0) -> void:
	_entries.clear()
	if now < 0.0:
		now = Time.get_unix_time_from_system()
	if not value is Dictionary or value.get("schema_version") != SCHEMA_VERSION \
			or not value.get("entries") is Array:
		return
	var seen := {}
	for candidate in value.entries:
		if not candidate is Dictionary:
			continue
		# Earlier saves kept the witnessed recall only in the journal.
		if candidate.get("action") == "ambient_X27" and candidate.get("scene_id") == "":
			candidate = candidate.duplicate()
			candidate.scene_id = _content.activities.get("ambient_X27", {}).get("scene_id", "")
		var entry := _validated(candidate, now)
		if entry.is_empty() or seen.has(entry.event_id):
			continue
		seen[entry.event_id] = true
		_insert_by_time(entry)
	_prune(now)


func recent_entries(limit: int = 20) -> Array[Dictionary]:
	var recent: Array[Dictionary] = []
	for index in range(_entries.size() - 1, maxi(-1, _entries.size() - 1 - clampi(limit, 0, MAX_ENTRIES)), -1):
		recent.append(_entries[index].duplicate(true))
	return recent


func dates() -> Array[String]:
	var result: Array[String] = []
	for entry in _entries:
		if not result.has(entry.date):
			result.append(entry.date)
	result.sort()
	result.reverse()
	return result


func entries_for_date(date: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry in recent_entries(MAX_ENTRIES):
		if entry.date == date:
			result.append(entry)
	return result


func _validated(event: Dictionary, now: float) -> Dictionary:
	if event.get("source") != "virtual_life" or event.get("status") != "completed" \
			or event.get("observed") != true:
		return {}
	for field in ["provider", "sessionId", "session_id", "agentId", "taskProgress", "lastEvent", "sequence"]:
		if event.has(field):
			return {}
	var event_id: Variant = event.get("event_id")
	var action: Variant = event.get("action")
	var scene_id: Variant = event.get("scene_id", "")
	var at: Variant = event.get("at")
	if not event_id is String or event_id.is_empty() or event_id.length() > 160 \
			or not action is String or not scene_id is String \
			or not (at is int or at is float):
		return {}
	for character in event_id:
		if not character in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789:._-":
			return {}
	if not is_finite(float(at)) or float(at) <= 0.0 or float(at) > now \
			or now - float(at) > MAX_AGE_SECONDS:
		return {}
	var definition: Variant = _content.get("activities", {}).get(action)
	if not definition is Dictionary:
		return {}
	if not scene_id.is_empty() and not _content.get("scenes", {}).has(scene_id):
		return {}
	# A known scene must belong to this action, rather than an arbitrary event title.
	if scene_id != String(definition.get("scene_id", "")):
		return {}
	var resident_ids: Variant = event.get("resident_ids")
	if not resident_ids is Array or resident_ids.is_empty() \
			or resident_ids.size() > _content.get("residents", []).size():
		return {}
	var ids: Array[String] = []
	var names: Array[String] = []
	for id in resident_ids:
		if not id is String or ids.has(id):
			return {}
		var found := false
		for resident in _content.get("residents", []):
			if resident.id == id:
				ids.append(id)
				names.append(String(resident.name))
				found = true
				break
		if not found:
			return {}
	if bool(definition.get("paired", false)) and ids.size() < 2:
		return {}
	var offset: Variant = event.get("utc_offset_minutes", int(Time.get_time_zone_from_system().bias))
	if not (offset is int or offset is float) or not is_finite(float(offset)) \
			or float(offset) != int(offset) or absi(int(offset)) > 14 * 60:
		return {}
	var day := Time.get_date_string_from_unix_time(int(at) + int(offset) * 60)
	var title := String(_content.scenes[scene_id].title) if not scene_id.is_empty() else String(definition.get("cue", action))
	var entry := {"event_id": event_id, "source": "virtual_life", "status": "completed", "observed": true,
		"action": action, "scene_id": scene_id, "resident_ids": ids, "names": names, "title": title,
		"at": int(at), "utc_offset_minutes": int(offset), "date": day}
	var source_event: Variant = event.get("recollection", "")
	if action == "friend" and ids.size() == 2 and source_event is String \
			and _content.activities.has("ambient_" + source_event):
		entry.recollection = source_event
	return entry


func _insert_by_time(entry: Dictionary) -> void:
	# Insert after existing observations from the same second.
	var index := _entries.size()
	while index > 0 and int(_entries[index - 1].at) > int(entry.at):
		index -= 1
	_entries.insert(index, entry)


func _prune(now: float) -> void:
	_entries = _entries.filter(func(entry: Dictionary) -> bool: return now - int(entry.at) <= MAX_AGE_SECONDS)
	if _entries.size() > MAX_ENTRIES:
		_entries = _entries.slice(_entries.size() - MAX_ENTRIES)
