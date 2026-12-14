extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("IDLE WORLD CONTEXT WORLD FAIL: " + message)


func _run() -> void:
	var path := "/private/tmp/idle-world-context-%d.json" % OS.get_process_id()
	var village := SCENE.instantiate()
	village.save_path = path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	_check(village._world_event_context("V19").roles.staff.id == "pochette_armor",
		"pochette event sees the actual on-screen staff actor")
	_check(village._world_event_context("V20").roles.staff.id == "ramen_armor",
		"ramen event sees its own staff actor")
	_check(not village._world_event_context().roles.has("mob") and not village._world_event_context().roles.has("mob2"),
		"no phantom audience remains after retiring the anonymous walkers")
	_check(village._world_event_context("V06").anchors.has("venue:ramen")
		and not village._world_event_context().anchors.has("zone:battle"),
		"new ramen route supplies a safe anchor while absent battle remains unavailable")
	_check(not village._world_event_context().roles.has("worker"), "past or absent AI work is not a worker role")
	var state: Dictionary = village.resident_states[0]
	state.phase = "live_act"
	village.resident_states[0] = state
	village.live_requests[0] = {"key": "test-current", "state": {"status": "working", "activity": "debugging"}}
	_check(village._world_event_context("V36").roles.worker.id == "chiikawa",
		"confirmed current Provider work supplies an observable target")
	village.live_requests[0].state.status = "completed"
	_check(not village._world_event_context("V36").roles.has("worker"),
		"completed work no longer supplies a worker target")
	village.queue_free()
	await process_frame
	for suffix in ["", ".tmp", ".bak"]:
		DirAccess.remove_absolute(path + suffix)
	print("IDLE WORLD CONTEXT WORLD: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
