extends SceneTree

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(900, 600)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	world.bubble_mode = 0
	for _frame in range(6):
		await physics_frame
	world.set_process(false)
	world.cast.set_process(false)
	world.selected_agent = 0
	world.camera.position = Vector2(330, 660)
	world.camera.zoom = Vector2.ONE
	world.camera.force_update_scroll()
	var positions: Array[Vector2] = []
	for index in range(world.agents.size()):
		var actor = world.agents[index]
		actor.show()
		world.controllers[index].clear_assignment()
		actor.set_physics_process(false)
		actor.set_process(false)
		actor.global_position = Vector2(280 + (index % 3) * 56, 600 + floori(index / 3.0) * 64)
		positions.append(actor.global_position)
		world.actor_keys[index] = world.registry.upsert_mock(index, "coding")
		world.agent_slots.refresh_label(index)
	world.live_mode = 1
	world.cast.waiting_roam.clear()
	world.overview.actor_label_layout.clear()
	var original_name: String = world.agent_labels[0].text
	var records: Dictionary = world.registry.records.duplicate(true)
	world.overview.refresh_overview()
	_check(world.agent_badges[0].get_theme_font_size("font_size") >= 17, "agent work bubble uses readable enlarged text")
	_check(world.agent_badges[0].size.x >= 156.0 and world.agent_badges[0].size.y >= 52.0, "agent work bubble has room for two lines")
	_check(world.agent_labels[0].get_theme_font_size("font_size") >= 16, "character name uses enlarged text")
	var compact_badges := 0
	for index in range(world.agents.size()):
		_check(world.agents[index].global_position == positions[index], "display pass preserves actor position")
		_check(world.agent_labels[index].visible and world.agent_badges[index].visible, "display pass preserves visibility flags")
		if world.agent_badges[index].text.is_empty():
			compact_badges += 1
			_check(world.agent_labels[index].size.x > 10.0, "compact character name retains a readable width")
	_check(compact_badges >= 7, "crowded routine badges no longer repeat")
	_check(world.agent_labels[0].text == original_name and world.agent_badges[0].text == "작업 중", "selected actor preserves full name/status")
	var event_cue: Label = world.social_effects[0]
	event_cue.text = "잠깐 쉬자!"
	event_cue.set_meta("event_cue", event_cue.text)
	world.overview.refresh_overview()
	_check(world.agent_badges[0].text.is_empty() and world.agent_badges[0].self_modulate.a == 0.0, "event cue folds routine badge")
	_check(event_cue.position.y + event_cue.size.y < world.agent_labels[0].position.y, "event cue stays just above character name")
	event_cue.text = ""
	event_cue.set_meta("event_cue", false)
	world.overview.refresh_overview()
	_check(world.agent_badges[0].text == "작업 중" and event_cue.self_modulate.a == 0.0, "routine badge returns without an empty event panel")
	_check(records == world.registry.records, "display pass preserves registry")
	_check(_overlaps(world) == 0, "crowded retained names and badges do not overlap")
	_check(_body_overlaps(world) == 0, "crowded retained labels clear actor faces/bodies")
	var first_positions: Array[Vector2] = []
	for label in world.agent_labels:
		first_positions.append(label.position)
	# The row signature is unchanged, but moving actors must still trigger a new layout.
	world.agents[5].position.x += 160.0
	world.overview.refresh_overview()
	_check(world.agent_labels[5].position != first_positions[5], "same overview signature still updates layout")
	world.agents[5].position = positions[5]
	for case in ["approval", "input_required", "disconnected", "failed", "interrupted", "completed", "blocked", "orca"]:
		var record: Dictionary = records[world.actor_keys[1]].duplicate(true)
		if case in ["approval", "input_required"]:
			record.currentActivity = "waiting_approval"
			record.lastEvent = case
		elif case == "disconnected":
			record.connectionStatus = "disconnected"
		elif case in ["failed", "interrupted", "completed"]:
			record.lifecycle = case
		elif case == "blocked":
			record.taskProgress.blockedReason = "fixture input needed"
		else:
			record.provider = "orca"
			record.orcaRequiresAction = true
			record.orcaAttentionCategories = ["input_required"]
		world.registry.records[world.actor_keys[1]] = record
		world.overview.refresh_overview()
		_check(not world.agent_badges[1].text.is_empty(), "critical status retained: " + case)
		_check(world.agent_labels[1].text == world.overview.actor_label_layout[1].name, "critical name retained: " + case)
		_check(_overlaps(world) == 0 and _body_overlaps(world) == 0, "critical layout clears labels and faces: " + case)
	# A session merely waiting for its next prompt is routine: crowded, it folds to the name.
	var waiting: Dictionary = records[world.actor_keys[1]].duplicate(true)
	waiting.lifecycle = "waiting"
	waiting.currentActivity = "idle"
	waiting.lastEvent = "session_idle"
	world.registry.records[world.actor_keys[1]] = waiting
	world.overview.refresh_overview()
	_check(world.agent_badges[1].text.is_empty() and not world.agent_labels[1].text.is_empty(), "crowded waiting session folds to its name")
	_check(_overlaps(world) == 0 and _body_overlaps(world) == 0, "waiting fold clears labels and faces")
	world.registry.records = records.duplicate(true)
	world.agent_labels[2].hide()
	world.agent_badges[2].hide()
	world.agents[3].hide()
	world.overview.refresh_overview()
	_check(not world.agent_labels[2].visible and not world.agent_badges[2].visible and not world.agents[3].visible, "external label/actor hiding remains owned by existing modules")
	world.agent_labels[2].show()
	world.agent_badges[2].show()
	world.agents[3].show()
	for index in range(world.agents.size()):
		world.agents[index].position = Vector2(180 + (index % 5) * 300, 420 + floori(index / 5.0) * 360)
	world.overview.refresh_overview()
	_check(world.agent_badges[1].text == "작업 중" and world.agent_labels[1].text == world.overview.actor_label_layout[1].name, "separated routine labels restore full content")
	world.input_router.select_agent(1)
	world.overview.refresh_overview()
	_check(world.agent_badges[1].text == "작업 중", "selection restores full status")
	var empty_badge: Label = world.agent_badges[0]
	empty_badge.text = ""
	world.overview.layout_actor_labels()
	_check(empty_badge.self_modulate.a == 0.0, "empty work bubble draws no panel")
	empty_badge.text = "작업 중"
	world.overview.layout_actor_labels()
	_check(empty_badge.self_modulate.a == 1.0 and empty_badge.size.y >= 52.0, "work bubble returns when content arrives")
	main.free()
	print("ACTOR LABEL LAYOUT %s: 10-actor dense fixture, selected/critical priority, unchanged state, row-signature refresh, external visibility, restoration; GUI NOT_TESTED" % ("PASS" if failures == 0 else "FAIL"))
	quit(1 if failures else 0)


func _overlaps(world) -> int:
	var rects: Array[Rect2] = []
	var count := 0
	for label in world.agent_labels + world.agent_badges:
		if label.is_visible_in_tree() and not label.text.is_empty():
			var rect: Rect2 = label.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, label.size)
			for other in rects:
				if rect.intersects(other):
					count += 1
			rects.append(rect)
	return count


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("ACTOR LABEL LAYOUT FAIL: " + message)


func _body_overlaps(world) -> int:
	var count := 0
	for actor in world.agents:
		var height := 120.0 if actor.behavior_profile.character_id == "usagi" else 96.0
		var body: Rect2 = actor.get_global_transform_with_canvas() * Rect2(-42, -height, 84, height)
		for label in world.agent_labels + world.agent_badges:
			if label.is_visible_in_tree() and not label.text.is_empty():
				var rect: Rect2 = label.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, label.size)
				if rect.intersects(body):
					count += 1
	return count
