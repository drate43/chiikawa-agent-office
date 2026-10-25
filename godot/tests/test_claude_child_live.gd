extends SceneTree

const START_CAPTURE := "/private/tmp/chiikawa-claude-child-live-start.png"
const END_CAPTURE := "/private/tmp/chiikawa-claude-child-live-end.png"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(900, 600)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	var deadline := Time.get_ticks_msec() + 120000
	var child_key := ""
	while Time.get_ticks_msec() < deadline:
		await create_timer(0.05).timeout
		for key in world.agent_slots.live_records:
			var record: Dictionary = world.agent_slots.live_records[key]
			if record.get("provider") == "claude" and not String(record.get("agentId", "")).is_empty() and not String(record.get("parentAgentId", "")).is_empty() and world.resident_manager.orca_residents.has(key):
				child_key = key
				break
		if not child_key.is_empty():
			break
	if child_key.is_empty():
		push_error("CLAUDE LIVE CHILD FAIL: no actual child resident")
		quit(1)
		return
	var child: Dictionary = world.agent_slots.live_records[child_key]
	var parent_key := "claude:" + String(child.get("parentAgentId", ""))
	if not world.live_sessions.has(parent_key) or world.live_sessions.has(child_key):
		push_error("CLAUDE LIVE CHILD FAIL: parent/child slot allocation")
		quit(1)
		return
	world.camera.global_position = world.resident_manager.orca_residents[child_key].global_position + Vector2(120, 0)
	world.camera.zoom = Vector2.ONE * 1.45
	world.camera.force_update_scroll()
	world.monitor_panel.show_agent(child_key)
	for _frame in range(5):
		await process_frame
	if root.get_texture().get_image().save_png(START_CAPTURE) != OK:
		push_error("CLAUDE LIVE CHILD FAIL: start capture")
		quit(1)
		return
	print("CLAUDE LIVE CHILD START: %s parent=%s capture=%s" % [child_key, parent_key, START_CAPTURE])
	while Time.get_ticks_msec() < deadline:
		await create_timer(0.05).timeout
		if not world.resident_manager.orca_residents.has(child_key) and String(world.agent_slots.live_records.get(child_key, {}).get("lastEvent", "")) == "session_end":
			break
	if world.resident_manager.orca_residents.has(child_key) or String(world.agent_slots.live_records.get(child_key, {}).get("lastEvent", "")) != "session_end" or world.registry.status(child_key) == "completed":
		push_error("CLAUDE LIVE CHILD FAIL: stop missing or inferred success")
		quit(1)
		return
	for _frame in range(5):
		await process_frame
	if root.get_texture().get_image().save_png(END_CAPTURE) != OK:
		push_error("CLAUDE LIVE CHILD FAIL: end capture")
		quit(1)
		return
	print("CLAUDE LIVE CHILD PASS: %s capture=%s" % [child_key, END_CAPTURE])
	quit(0)
