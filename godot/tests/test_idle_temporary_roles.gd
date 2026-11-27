extends SceneTree

const Roles := preload("res://scripts/idle_game/idle_temporary_roles.gd")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE TEMPORARY ROLES FAIL: " + message)


func _record(id: String, parent: String, provider := "codex") -> Dictionary:
	return {"agentId": id, "parentAgentId": parent, "provider": provider, "lifecycle": "running", "lastEvent": "working", "connected": true}


func _run() -> void:
	var roles := Roles.new()
	var snapshot := {"connected": true, "awaiting_snapshot": false, "slots": {0: {"key": "codex:a"}}, "records": {
		"codex:a": _record("a", "root"), "codex:b": _record("b", "root"),
		"codex:c": _record("c", "root"), "codex:d": _record("d", "root"),
		"codex:root": _record("root", "")}}
	var original := snapshot.duplicate(true)
	var result: Dictionary = roles.reconcile(snapshot)
	_check(result.active_sessions == 5 and result.slots.size() == 2 and result.waiting == ["codex:d"], "actual count is separate and capacity is two")
	_check(result.slots[0].key == "codex:b" and result.slots[1].key == "codex:c", "resident lease is excluded")
	_check(snapshot == original, "source snapshot is unchanged")
	snapshot.records["codex:b"].parentAgentId = "new-parent"
	result = roles.reconcile(snapshot)
	_check(result.slots[0].key == "codex:b" and result.slots[0].parent_agent_id == "new-parent" and result.departed.is_empty(), "parent change preserves key and slot")
	snapshot.records["codex:b"].lifecycle = "completed"
	result = roles.reconcile(snapshot)
	_check(result.departed == ["codex:b"] and result.slots[0].key == "codex:d", "completed child leaves and waiting child enters")
	snapshot.slots[1] = {"key": "codex:c"}
	result = roles.reconcile(snapshot)
	_check(result.departed == ["codex:c"] and result.slots.size() == 1, "new resident lease releases temporary role")
	snapshot.connected = false
	result = roles.reconcile(snapshot)
	_check(result.slots.is_empty() and result.departed == ["codex:d"], "transport disconnect removes stale children")
	snapshot.records["orca:x"] = _record("x", "p", "orca")
	result = roles.reconcile(snapshot)
	_check(result.slots.size() == 1 and result.slots[0].provider == "orca", "Orca transport is independent")
	snapshot.records["orca:x"].connected = false
	result = roles.reconcile(snapshot)
	_check(result.slots.is_empty() and result.departed == ["orca:x"], "individual disconnect releases role")
	snapshot.connected = true
	snapshot.awaiting_snapshot = true
	result = roles.reconcile(snapshot)
	_check(result.slots.is_empty(), "unconfirmed snapshot creates no temporary role")
	if failures == 0:
		print("IDLE TEMPORARY ROLES PASS")
	quit(1 if failures else 0)
