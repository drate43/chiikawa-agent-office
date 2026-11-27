extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("IDLE P3 WORLD FAIL: " + message)


func _run() -> void:
	var path := "/private/tmp/idle-p3-world-%d.json" % OS.get_process_id()
	var village := SCENE.instantiate()
	village.save_path = path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	village.game_seconds = 90.0
	var materials_before: int = village.materials
	village.tick_game(0.25)
	_check(not village.visitor_node.visible and village.roster.snapshot().residents.any(
		func(resident: Dictionary) -> bool: return resident.character_id == "kurimanju"),
		"resident Kurimanju does not duplicate as a visitor")
	_check(village.materials == materials_before, "visitor does not grant virtual materials")
	village.live_sessions.on_connection(true)
	village.live_sessions.on_snapshot([])
	var workers := []
	for index in range(5):
		var worker := {"dispatchId": "d%d" % index, "taskId": "task", "workerState": "ready",
			"outcome": "in_progress", "activity": "coding"}
		if index > 0:
			worker.parentDispatchId = "d0"
		workers.append(worker)
	var run := {"id": "run", "tasks": [{"id": "task", "title": "private"}], "workers": workers}
	village.orca_adapter.on_snapshot([run], "connected")
	village.tick_game(0.25)
	_check(village.temporary_roles.slots.size() > 0 and village.temporary_roles.slots.size() <= 2,
		"unleased child sessions receive bounded temporary roles")
	for step in range(120):
		if not village.temporary_role_view.snapshot().is_empty():
			break
		village.tick_game(0.25)
	_check(village.temporary_role_view.snapshot().size() > 0 and village.temporary_role_view.snapshot().size() <= 2,
		"V1 anonymous helper art keeps child sessions visible")
	for item in village.temporary_role_view.snapshot().values():
		_check(String(item.actor.character_id).begins_with("session_helper_")
			and item.actor.sprite.sprite_frames.has_animation("walk_E"),
			"helper roles are distinct from the eight residents and retain directional movement")
	_check(village.materials == materials_before, "real session visual roles do not pay game resources")
	for step in range(240):
		village.tick_game(0.25)
		if village.temporary_role_view.snapshot().values().any(
				func(item: Dictionary) -> bool: return item.phase == "active"):
			break
	_check(village.temporary_role_view.snapshot().values().any(
		func(item: Dictionary) -> bool: return item.phase == "active" and "실제" in item.actor.cue_label.text),
		"the visible helper reaches its slot and shows the factual session state")
	village.queue_free()
	await process_frame
	for suffix in ["", ".tmp", ".bak"]:
		DirAccess.remove_absolute(path + suffix)
	print("IDLE P3 WORLD: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
