extends RefCounted

const Catalog := preload("res://data/idle_game/encounter_memories.json")
const Relationships := preload("res://scripts/idle_game/idle_relationships.gd")

var _stories := {}
var _pending := {}


func _init() -> void:
	for row: Dictionary in Catalog.data.stories:
		var key := Relationships._key(row.ids[0], row.ids[1])
		if not _stories.has(key):
			_stories[key] = {}
		assert(not _stories[key].has(row.event))
		_stories[key][row.event] = row


# Only the cast of an observed, completed event can take a story home.
func observe(event_id: String, participants: Array) -> bool:
	var remembered := false
	for row: Dictionary in Catalog.data.stories:
		if row.event == event_id and row.ids[0] in participants and row.ids[1] in participants:
			_pending[Relationships._key(row.ids[0], row.ids[1])] = event_id
			remembered = true
	return remembered


func pending(first: String, second: String) -> Dictionary:
	var key := Relationships._key(first, second)
	return _stories[key][_pending[key]] if _pending.has(key) else {}


func story(event_id: String, resident_ids: Array) -> Dictionary:
	if event_id.is_empty() or resident_ids.size() != 2:
		return {}
	var key := Relationships._key(resident_ids[0], resident_ids[1])
	# Old diary entries remain readable, but cannot queue a new invitation.
	if _stories.get(key, {}).has(event_id):
		return _stories[key][event_id]
	for row: Dictionary in Catalog.data.journal_only:
		if row.event == event_id and Relationships._key(row.ids[0], row.ids[1]) == key:
			return row
	return {}


func consume(memory: Dictionary) -> void:
	var key := Relationships._key(memory.ids[0], memory.ids[1])
	if _pending.get(key) == memory.event:
		_pending.erase(key)


func snapshot() -> Dictionary:
	return _pending.duplicate()


func restore(saved: Variant) -> void:
	_pending.clear()
	if not saved is Dictionary:
		return
	for key: String in _stories:
		var event_id: Variant = saved.get(key)
		if event_id is String and _stories[key].has(event_id):
			_pending[key] = event_id
