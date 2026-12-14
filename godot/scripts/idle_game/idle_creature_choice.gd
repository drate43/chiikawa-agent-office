extends RefCounted

const Rules := preload("res://scripts/rules/idle_creature_rules.gd")
const Client := preload("res://scripts/idle_game/idle_local_qwen.gd")
const SLOT := "creature"

var _client: Client
var _event_id := ""
var _kind := ""
var _scene := ""
var _prompt := ""
var _options: Array[String] = []
var _action := ""
var _walks := 0
var _previous := {}


func notice(client: Client, event: Dictionary, sky: Dictionary, distance: float) -> void:
	clear()
	if not client.ready:
		return
	_kind = Rules.species(event.definition)
	if _kind.is_empty():
		return
	_client = client
	_event_id = event.event_id
	_scene = event.id
	var previous: String = _previous.get(_kind, "")
	_options = Rules.choices(_kind, _scene, previous)
	_prompt = Rules.prompt(_kind, event, sky, distance <= 120.0, previous, _options)
	poll()


func poll() -> void:
	if _client == null:
		return
	if not _client.ready:
		clear()
		return
	if not _prompt.is_empty() and _client.available(SLOT):
		_client.submit(SLOT, [_event_id, _scene], _options, "", _prompt)
		_prompt = ""
	if _action.is_empty() and _client.has_reply(SLOT):
		var offer := _client.take(SLOT)
		if offer.get("context", []) == [_event_id, _scene] and offer.action in _options:
			_action = offer.action


func begin_walk(event_id: String, origin: Vector2, path: PackedVector2Array, speed: float, timeout: float) -> Dictionary:
	if _client == null:
		return {}
	if not _client.ready or _event_id != event_id or _action.is_empty():
		# Never wait on an actor's first step or reuse a late reply for its exit.
		clear()
		return {}
	var length := 0.0
	for point in path:
		length += origin.distance_to(point)
		origin = point
	var motion := Rules.motion(_action, _walks > 0, length, speed, timeout)
	if motion.is_empty():
		clear()
		return {}
	if _walks == 0:
		_client.creature_accepted += 1
		_previous[_kind] = _action
		print_verbose("Creature Qwen selected %s / %s / %s" % [_scene, _kind, _action])
	_walks += 1
	return motion


func clear() -> void:
	if _client != null:
		_client.take(SLOT)
	_client = null
	_prompt = ""
	_action = ""
	_walks = 0
