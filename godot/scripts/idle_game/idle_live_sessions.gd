extends Node

# World owns safe boundaries, paths and actor poses. It ticks this node explicitly.
signal control_requested(slot: int, key: String, state: Dictionary)
signal state_changed(slot: int, key: String, state: Dictionary)
signal release_requested(slot: int, key: String, state: Dictionary)
signal queue_changed(keys: Array[String])

const Rules := preload("res://scripts/rules/idle_live_session_rules.gd")

var records := {}
var slots := {}
var preferences := {}
var queue: Array[String] = []
var slot_count := 2
var disconnect_grace_seconds := 15.0
var connected := false
var awaiting_snapshot := true
var _snapshot_pending := {}
var _snapshot_keys: Array[String] = []
var _snapshot_open := false
var _new_connection_baseline := true
var _grace_remaining := -1.0


func configure(count: int = 2, grace_seconds: float = 15.0) -> void:
	slot_count = maxi(0, count)
	disconnect_grace_seconds = maxf(0.0, grace_seconds)
	set_process(false)


func on_connection(value: bool) -> void:
	if value == connected:
		return
	connected = value
	awaiting_snapshot = true
	_snapshot_open = false
	_snapshot_pending.clear()
	if value:
		_new_connection_baseline = true
		return # A socket alone is not evidence that a turn is still running.
	_grace_remaining = disconnect_grace_seconds
	for slot in slots.keys():
		if slots[slot].phase != "releasing":
			state_changed.emit(slot, slots[slot].key, _confirming(slots[slot].key))
	_set_queue([])


# LiveAgentBridge sends the keys first, then each full record synchronously.
func on_snapshot(active_keys: Array) -> void:
	_snapshot_keys.clear()
	_snapshot_pending.clear()
	for key in active_keys:
		if String(key).begins_with("claude:") or String(key).begins_with("codex:"):
			_snapshot_keys.append(String(key))
			_snapshot_pending[String(key)] = true
	_snapshot_open = true
	awaiting_snapshot = true
	if _snapshot_pending.is_empty():
		_finish_snapshot()


func on_session(record: Dictionary) -> void:
	var key := String(record.get("key", ""))
	if key.is_empty() or record.get("provider", "") not in ["claude", "codex"]:
		return
	var baseline := _snapshot_open and _snapshot_pending.has(key)
	var previous: Dictionary = records.get(key, {})
	var sequence := int(record.get("eventSequence", 0))
	# A fresh socket's authoritative snapshot may come from a restarted Bridge.
	# Within an epoch, lower/equal sequence never repeats a transition.
	if not previous.is_empty() and sequence <= int(previous.get("eventSequence", 0)) \
			and not (baseline and _new_connection_baseline):
		if baseline:
			_snapshot_pending.erase(key)
			if _snapshot_pending.is_empty():
				_finish_snapshot()
		return
	records[key] = record.duplicate(true)
	if baseline:
		_snapshot_pending.erase(key)
		if _snapshot_pending.is_empty():
			_finish_snapshot()
		return
	if not connected or awaiting_snapshot:
		return
	_apply_record(key)
	_drain_queue()


func tick(delta: float) -> void:
	if _grace_remaining < 0.0:
		return
	_grace_remaining = maxf(0.0, _grace_remaining - maxf(0.0, delta))
	if _grace_remaining > 0.0:
		return
	_grace_remaining = -1.0
	for slot in slots.keys():
		var key: String = slots[slot].key
		var state := _confirming(key)
		state.status = "disconnected"
		state.text = "연결 끊김 · 생활로 돌아가요"
		state.terminal = true
		_request_release(slot, state)


# Only after the world has reached the real work point, never on teleport/start.
func actor_ready(slot: int, key: String) -> void:
	if not slots.has(slot) or slots[slot].key != key or slots[slot].phase != "requested":
		return
	if not connected or awaiting_snapshot:
		return
	var state := Rules.classify(records[key])
	if not state.active:
		_request_release(slot, state)
		return
	slots[slot].phase = "ready"
	state_changed.emit(slot, key, state)


func actor_released(slot: int, key: String) -> void:
	if not slots.has(slot) or slots[slot].key != key or slots[slot].phase != "releasing":
		return
	slots.erase(slot)
	_drain_queue()


func snapshot() -> Dictionary:
	return {"records": records.duplicate(true), "slots": slots.duplicate(true), "queue": queue.duplicate(),
		"connected": connected, "awaiting_snapshot": awaiting_snapshot, "grace_remaining": _grace_remaining}


func _finish_snapshot() -> void:
	_snapshot_open = false
	awaiting_snapshot = false
	_new_connection_baseline = false
	_grace_remaining = -1.0
	for key in records.keys():
		if not _snapshot_keys.has(key):
			records[key]["connected"] = false
	for slot in slots.keys():
		var key: String = slots[slot].key
		var state := Rules.classify(records[key])
		if not _snapshot_keys.has(key) or not state.active:
			# Baseline terminal records are facts, never a replayed completion gesture.
			state.gesture = "idle"
			_request_release(slot, state)
		elif slots[slot].phase != "releasing":
			state_changed.emit(slot, key, state)
	_drain_queue()


func _apply_record(key: String) -> void:
	var state := Rules.classify(records[key])
	for slot in slots.keys():
		if slots[slot].key != key:
			continue
		if slots[slot].phase == "releasing":
			return
		if not state.active:
			_request_release(slot, state)
		else:
			state_changed.emit(slot, key, state)
		return


func _request_release(slot: int, state: Dictionary) -> void:
	if slots[slot].phase == "releasing":
		return
	var key: String = slots[slot].key
	slots[slot].phase = "releasing"
	state_changed.emit(slot, key, state.duplicate(true))
	release_requested.emit(slot, key, state.duplicate(true))


func _confirming(key: String) -> Dictionary:
	var state := Rules.classify(records[key])
	state.status = "confirming"
	state.text = "연결 확인 중"
	state.gesture = "waiting"
	state.active = false
	state.terminal = false
	return state


func _set_queue(keys: Array[String]) -> void:
	if keys == queue:
		return
	queue = keys
	queue_changed.emit(queue.duplicate())


func _drain_queue() -> void:
	if not connected or awaiting_snapshot:
		return
	var candidates: Array[Dictionary] = []
	for key in records:
		if not Rules.classify(records[key]).active:
			continue
		var assigned := false
		for slot in slots:
			if slots[slot].key == key:
				assigned = true
		if not assigned:
			candidates.append(records[key])
	candidates.sort_custom(Rules.queue_before)
	var waiting: Array[String] = []
	for record in candidates:
		var key: String = record.key
		var available := -1
		var preferred := int(preferences.get(key, -1))
		if preferred >= 0 and preferred < slot_count and not slots.has(preferred):
			available = preferred
		else:
			for slot in range(slot_count):
				if not slots.has(slot):
					available = slot
					break
		if available < 0:
			waiting.append(key)
			continue
		slots[available] = {"key": key, "phase": "requested"}
		preferences[key] = available
		control_requested.emit(available, key, Rules.classify(record))
	_set_queue(waiting)
