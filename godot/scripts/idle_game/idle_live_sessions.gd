extends Node

# World owns safe boundaries, paths and actor poses. It ticks this node explicitly.
signal control_requested(slot: int, key: String, state: Dictionary)
signal state_changed(slot: int, key: String, state: Dictionary)
signal release_requested(slot: int, key: String, state: Dictionary)
signal queue_changed(keys: Array[String])
signal records_changed

const Rules := preload("res://scripts/rules/idle_live_session_rules.gd")
const HISTORY_LIMIT := 20

var records := {}
var _history := {}
var slots := {}
var preferences := {}
var queue: Array[String] = []
var slot_count := 2
var _next_slot := 0
var disconnect_grace_seconds := 15.0
var connected := false
var awaiting_snapshot := true
var _snapshot_pending := {}
var _snapshot_keys: Array[String] = []
var _snapshot_waiting := {}
var _orca_baseline: Array[String] = []
var _snapshot_open := false
var _new_connection_baseline := true
var _grace_remaining := -1.0


func configure(count: int = 2, grace_seconds: float = 15.0) -> void:
	slot_count = maxi(0, count)
	disconnect_grace_seconds = maxf(0.0, grace_seconds)
	set_process(false)
	_drain_queue(queue.duplicate())


func on_connection(value: bool) -> void:
	if value == connected:
		return
	connected = value
	awaiting_snapshot = true
	_snapshot_open = false
	_snapshot_pending.clear()
	if value:
		_new_connection_baseline = true
		records_changed.emit()
		return # A socket alone is not evidence that a turn is still running.
	_snapshot_waiting.clear()
	_orca_baseline.clear()
	_grace_remaining = disconnect_grace_seconds
	for slot in slots.keys():
		if slots[slot].phase != "releasing":
			state_changed.emit(slot, slots[slot].key, _confirming(slots[slot].key))
	_set_queue([])
	records_changed.emit()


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
	if key.is_empty() or record.get("provider", "") not in ["claude", "codex", "orca"]:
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
		records_changed.emit()
		return
	var events: Array = _history.get(key, [])
	events.append({"currentActivity": record.get("currentActivity", "unknown"),
		"lastEvent": record.get("lastEvent", ""), "lastEventAt": record.get("lastEventAt", 0),
		"parentAgentId": record.get("parentAgentId", null)})
	if events.size() > HISTORY_LIMIT:
		events.pop_front()
	_history[key] = events
	var waiting := queue.duplicate()
	var state := Rules.classify(record)
	if waiting.has(key):
		var attention: bool = state.status in ["approval", "input"]
		var was_attention: bool = Rules.classify(previous).status in ["approval", "input"]
		if attention != was_attention:
			waiting.erase(key)
	_apply_record(key, state, waiting)
	_drain_queue(waiting)
	records_changed.emit()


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
	# Arrival is physical, even if the current work is still being reconfirmed.
	slots[slot].phase = "ready"
	if not connected or awaiting_snapshot:
		return
	var state := Rules.classify(records[key])
	if not state.active:
		_request_release(slot, state)
		return
	state_changed.emit(slot, key, state)


func actor_released(slot: int, key: String) -> void:
	if not slots.has(slot) or slots[slot].key != key or slots[slot].phase != "releasing":
		return
	slots.erase(slot)
	_drain_queue(queue.duplicate())
	records_changed.emit()


func snapshot() -> Dictionary:
	return {"records": records.duplicate(true), "slots": slots.duplicate(true), "queue": queue.duplicate(),
		"connected": connected, "awaiting_snapshot": awaiting_snapshot, "grace_remaining": _grace_remaining}


func history_for(key: String) -> Array:
	return _history.get(key, []).duplicate(true)


func _finish_snapshot() -> void:
	_snapshot_open = false
	awaiting_snapshot = false
	_new_connection_baseline = false
	_grace_remaining = -1.0
	var waiting := queue.duplicate()
	for key in records:
		if records[key].get("provider") == "orca":
			continue # Orca sends its own authoritative worker list after this snapshot.
		if not _snapshot_keys.has(key):
			records[key]["connected"] = false
		_apply_record(key, Rules.classify(records[key]), waiting, true)
	_drain_queue(waiting)
	records_changed.emit()


func _apply_record(key: String, state: Dictionary, waiting: Array[String], baseline := false) -> void:
	# Child sessions have a separate temporary cast. Never occupy both rosters.
	var child := not Rules.parent_agent_id(state.record).is_empty()
	var needs_resident: bool = state.active and not child
	_snapshot_waiting.erase(key)
	for slot in slots:
		if slots[slot].key != key or slots[slot].phase == "releasing":
			continue
		waiting.erase(key)
		if needs_resident:
			state_changed.emit(slot, key, state)
		else:
			if baseline or child:
				state.gesture = "idle"
			_request_release(slot, state)
		return
	if not needs_resident:
		waiting.erase(key)
		return
	if baseline:
		_snapshot_waiting[key] = true
	if not waiting.has(key):
		waiting.append(key)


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


func _drain_queue(waiting: Array[String]) -> void:
	if not connected or awaiting_snapshot:
		return
	if waiting.is_empty():
		_set_queue(waiting)
		return
	# Preserve FIFO order within each class, including a whole incoming snapshot.
	var priority: Array[String] = []
	var ordinary: Array[String] = []
	for key in waiting:
		if Rules.classify(records[key]).status in ["approval", "input"]:
			priority.append(key)
		else:
			ordinary.append(key)
	var pending: Array[String] = []
	for key in priority + ordinary:
		# A new turn may arrive during its predecessor's reaction. The same
		# key must wait for release even if another resident is currently free.
		if slots.size() >= slot_count or slots.values().any(func(lease): return lease.key == key):
			pending.append(key)
			continue
		var available := int(preferences.get(key, -1))
		if available < 0 or available >= slot_count or slots.has(available):
			available = _next_slot % slot_count
			while slots.has(available):
				available = (available + 1) % slot_count
			_next_slot = (available + 1) % slot_count
		slots[available] = {"key": key, "phase": "requested"}
		preferences[key] = available
		var state := Rules.classify(records[key])
		state.snapshot = _snapshot_waiting.has(key)
		_snapshot_waiting.erase(key)
		control_requested.emit(available, key, state)
	_set_queue(pending)


func on_orca_baseline(record: Dictionary) -> void:
	var key := String(record.get("key", ""))
	if key.is_empty() or record.get("provider") != "orca":
		return
	records[key] = record.duplicate(true)
	_orca_baseline.append(key)


func on_orca_absent(keys: Array) -> void:
	var waiting := queue.duplicate()
	var changed := not _orca_baseline.is_empty()
	for key in _orca_baseline:
		_apply_record(key, Rules.classify(records[key]), waiting, true)
	_orca_baseline.clear()
	for key in records.keys():
		if records[key].get("provider") != "orca" or keys.has(key) or not records[key].get("connected", true):
			continue
		records[key]["connected"] = false
		records[key]["connectionStatus"] = "disconnected"
		_apply_record(key, Rules.classify(records[key]), waiting)
		changed = true
	if changed:
		_drain_queue(waiting)
		records_changed.emit()
