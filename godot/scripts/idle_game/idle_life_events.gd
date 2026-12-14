extends RefCounted

const Rules := preload("res://scripts/rules/idle_life_event_rules.gd")
const PREVIEW_SECONDS := 1.0

var _definitions: Array[Dictionary] = []
var _cooldowns := {}
var _active := {}
var _next_attempt := 0.0
var _global_cooldown := 45.0
var _attempt_seconds := 75.0
var _reaction_seconds := 1.5
var _previous_id := ""
var _sequence := 0
var _run_id := "%d-%d" % [int(Time.get_unix_time_from_system() * 1000000), OS.get_process_id()]


func configure(source: Dictionary, now: float = 0.0) -> void:
	_definitions = Rules.catalog(source)
	_cooldowns.clear()
	_active.clear()
	_previous_id = ""
	_global_cooldown = maxf(0.0, float(source.get("global_cooldown_seconds", 45.0)))
	_attempt_seconds = maxf(1.0, float(source.get("attempt_seconds", [75])[0]))
	_reaction_seconds = maxf(0.0, float(source.get("reaction_mark_seconds", 1.5)))
	_next_attempt = now + maxf(0.0, float(source.get("first_attempt_seconds", 45.0)))


# Caller reserves these IDs and applies event.visuals; positions remain unchanged.
func try_start(residents: Array, now: float, phase: String = "", observed: bool = true) -> Dictionary:
	if not _active.is_empty() or now < _next_attempt:
		return {}
	_next_attempt = now + _attempt_seconds
	var pool := _definitions if observed else _definitions.filter(func(d: Dictionary): return not d.has("guest"))
	var candidate := Rules.choose(pool, residents, phase, now, _cooldowns, _previous_id)
	if candidate.is_empty():
		return {}
	var definition: Dictionary = candidate.definition
	_sequence += 1
	_previous_id = String(definition.id)
	# Cancelled attempts also keep their cooldown, so AI interruptions cannot spam a scene.
	_cooldowns[definition.id] = now + float(definition.cooldown_seconds)
	_active = {"event_id": "life-event:%s:%d" % [_run_id, _sequence], "id": definition.id,
		"title": definition.title, "resident_ids": candidate.resident_ids, "phase": "preview",
		"elapsed": 0.0, "observed": observed, "definition": definition,
		"visuals": definition.get("visuals", {}).duplicate(true),
		"source": "virtual_life", "source_ref": "res://data/world_events.json#" + String(definition.id),
		"canon_scope": definition.get("canon_scope", "inspired"),
		"staging": definition.get("staging", "game_reconstruction"),
		"asset_status": definition.get("asset_status", "existing_candidate")}
	if definition.has("guest"):
		_active.source_ref = "res://scripts/idle_game/idle_guest_visits.gd#" + String(definition.id)
		_active.canon_scope = "original"
	return snapshot()


# Each result includes a copy of the event; completed/cancelled is emitted once.
# Main releases participant reservations on either terminal status. Only completed
# AND observed may be forwarded to the life journal. No materials/album writes occur.
func advance(delta: float, residents: Array, now: float, phase: String = "", observed: bool = true) -> Dictionary:
	if _active.is_empty():
		return {}
	if not is_finite(delta) or delta < 0.0:
		return {}
	var eligible := Rules.participants(_active.definition, residents, phase)
	if eligible != _active.resident_ids:
		return cancel(now, "participant_unavailable")
	if _active.definition.has("guest") and not observed:
		return cancel(now, "observation_lost")
	_active.observed = bool(_active.observed) and observed
	_active.elapsed = float(_active.elapsed) + delta
	var action_end := PREVIEW_SECONDS + float(_active.definition.duration_seconds)
	var total := action_end + _reaction_seconds
	_active.phase = "preview" if float(_active.elapsed) < PREVIEW_SECONDS else "action" if float(_active.elapsed) < action_end else "reaction"
	if float(_active.elapsed) >= total:
		var completed := snapshot()
		completed.phase = "completed"
		_active.clear()
		_next_attempt = now + _global_cooldown
		return {"status": "completed", "event": completed}
	return {"status": "running", "event": snapshot()}


func cancel(now: float, reason: String = "interrupted") -> Dictionary:
	if _active.is_empty():
		return {}
	var cancelled := snapshot()
	cancelled.phase = "cancelled"
	_active.clear()
	_next_attempt = now + _global_cooldown
	return {"status": "cancelled", "reason": reason, "event": cancelled}


func snapshot() -> Dictionary:
	return _active.duplicate(true)


# Running scenes never survive restart and are never completed offline.
func save_snapshot(now: float) -> Dictionary:
	var remaining := {}
	for id in _cooldowns:
		remaining[id] = maxf(0.0, float(_cooldowns[id]) - now)
	return {"cooldowns": remaining, "attempt_remaining": maxf(0.0, _next_attempt - now)}


func load_snapshot(value: Variant, now: float) -> void:
	_active.clear()
	_cooldowns.clear()
	if not value is Dictionary:
		return
	var saved: Variant = value.get("cooldowns", {})
	if saved is Dictionary:
		for definition in _definitions:
			var remaining: Variant = saved.get(definition.id, 0.0)
			if (remaining is float or remaining is int) and is_finite(float(remaining)):
				_cooldowns[definition.id] = now + clampf(float(remaining), 0.0, float(definition.cooldown_seconds))
	var delay: Variant = value.get("attempt_remaining", 0.0)
	if (delay is float or delay is int) and is_finite(float(delay)):
		_next_attempt = now + clampf(float(delay), 0.0, maxf(_global_cooldown, _attempt_seconds))
