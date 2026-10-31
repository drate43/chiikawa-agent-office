extends SceneTree

# D7: F2 overlay shows clip source, confidence, canon_status and a real-vs-staged timeline.
var world
var failures: Array[String] = []


func _initialize() -> void:
	OS.set_environment("CHIIKAWA_BRIDGE_PORT", "18797")
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(900, 600)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	world = main.get_node("World")
	world.live_bridge.set_process(false)
	for _frame in range(8):
		await process_frame
	world.set_process(false)
	world.social_director.social_cooldown = 10000.0
	world.mock_demo.scenario_remaining = -1.0
	var overlay = world.debug_overlay
	var registry_before: Dictionary = world.registry.records.duplicate(true)
	overlay.log_village_event("C", "산책", ["chiikawa", "hachiware"], "시작")
	overlay.log_village_event("C", "산책", ["chiikawa", "hachiware"], "중단", "activity_changed")
	overlay.log_village_event("D", "노래", ["usagi"], "종료")
	overlay.toggle()
	var shared_text: String = overlay.body.get_parsed_text()
	_expect(overlay.panel.visible and shared_text.contains("선택한 에이전트가 없습니다") and shared_text.contains("가상 마을 연출"), "Shared events must be visible without a selection")
	_expect(shared_text.contains("chiikawa, hachiware") and shared_text.contains("usagi") and shared_text.contains("중단 · activity_changed") and shared_text.contains("종료"), "Shared event details missing")
	_expect(world.registry.records == registry_before, "Shared event logging changed the registry")
	overlay.toggle()
	var workers := [{"dispatchId": "dbg_0", "taskId": "task_0", "agent": "codex", "workerState": "ready",
		"dispatchStatus": "dispatched", "outcome": "in_progress", "activity": "unknown"}]
	world.agent_slots.on_orca_snapshot([{"id": "dbg_fixture", "tasks": [], "workers": workers}], "connected")
	var panel = world.monitor_panel
	var key := "orca:dbg_0"
	var slot: int = world.orca_slots[key]
	panel.show_agent(key)
	world.registry.records[key]["activitySource"] = {"event": "tool_started", "provider": "codex", "confidence": "heuristic"}
	world.registry.records[key]["taskTitle"] = "SECRET_PROMPT /Users/secret/path"
	world.registry.records[key]["taskProgress"]["latestTool"] = "SECRET_COMMAND rm -rf"
	panel.agent_list.grab_focus()

	# Opens on F2, closes on F2.
	_expect(not overlay.panel.visible, "Overlay should start closed")
	await _press(KEY_F2)
	_expect(overlay.panel.visible, "F2 did not open the overlay")
	var text: String = overlay.body.get_parsed_text()
	_expect(text.find(key) != -1 and text.find("orca") != -1, "Key or provider missing")
	_expect(text.find("confidence heuristic") != -1, "Confidence missing")
	_expect(text.find("행동") != -1 and text.find("구역") != -1 and text.find("지점") != -1, "Behavior state/zone/point missing")
	_expect(text.find("플레이스홀더 모션") != -1 and text.find("계약 클립") == -1, "Placeholder clip source missing")
	_expect(text.find("행동 원작 근거") != -1 and text.find("현재 클립 고증 미확인 · 승인 상태 미확인") != -1, "Behavior and playing clip provenance were not separated")
	_expect(text.contains("가상 마을 연출") and text.contains("chiikawa, hachiware"), "Shared events missing with a Live selection")
	_expect(text.find("SECRET") == -1 and text.find("/Users") == -1, "Prompt, command or path leaked")

	# A contract clip is named clip_<behavior>_<DIR>.
	var sprite: AnimatedSprite2D = world.agents[slot].sprite
	sprite.sprite_frames.add_animation("clip_hunting_S")
	sprite.sprite_frames.add_frame("clip_hunting_S", sprite.sprite_frames.get_frame_texture("idle_S", 0))
	sprite.play("clip_hunting_S")
	world.controllers[slot].current_action_type = "hunting"
	overlay.refresh()
	text = overlay.body.get_parsed_text()
	_expect(text.find("clip_hunting_S") != -1 and text.find("플레이스홀더 모션") != -1 and text.find("행동 원작 근거 verified (hunting)") != -1 and text.find("현재 클립 고증 미확인") != -1, "A synthetic clip was treated as a registered or verified clip")
	sprite.play("idle_S")

	# Timeline: Bridge records are real, module logs are staged; different colours.
	overlay.log_staged(key, "소셜 장면 인사 (게임 연출)")
	world.controllers[slot].play_alert()
	var staff: Dictionary = world.LAYOUT.staff[0]
	world.staff_npcs.on_arrival(String(staff.reacts_to[0]), String(staff.zone), key)
	var rows: Array = overlay.timeline(key)
	var real := rows.filter(func(row: Dictionary) -> bool: return not row.staged)
	var staged := rows.filter(func(row: Dictionary) -> bool: return row.staged)
	_expect(real.size() >= 1 and staged.size() == 3, "Timeline did not split real and staged events")
	_expect(staged.any(func(row: Dictionary) -> bool: return row.text.find("작업 실패 반응") != -1) and staged.any(func(row: Dictionary) -> bool: return row.text.find("손짓") != -1), "Controller or staff performance not routed to the shared log")
	overlay.refresh()
	var bbcode: String = overlay.body.text
	_expect(bbcode.find("[color=#%s]실제" % overlay.REAL_COLOR.to_html(false)) != -1 and bbcode.find("[color=#%s]연출" % overlay.STAGED_COLOR.to_html(false)) != -1, "Real and staged lines share a colour")
	_expect(overlay.REAL_COLOR != overlay.STAGED_COLOR, "Colours must differ")
	for _index in range(30):
		overlay.log_staged(key, "연출 %d" % _index)
	_expect(overlay.timeline(key).size() == 20, "Timeline is not capped at 20")

	for _index in range(30):
		overlay.log_village_event("E", "공부", ["shisa"], "시작")
	_expect(overlay.village_events.size() == overlay.MAX_ENTRIES and overlay.village_events[0].event_id == "E", "Shared events are not capped")

	await _press(KEY_F2)
	_expect(not overlay.panel.visible, "F2 did not close the overlay")

	# No shortcut while another control has focus.
	panel.filters.live_search.grab_focus()
	await _press(KEY_F2)
	_expect(not overlay.panel.visible, "F2 opened while the search field had focus")
	panel.filters.live_search.release_focus()
	await _press(KEY_F1)
	await _press(KEY_F2)
	_expect(not overlay.panel.visible, "F2 opened while the help was open")
	await _press(KEY_F1)

	if failures.is_empty():
		print("DEBUG OVERLAY TEST PASSED")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)


func _press(code: int) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event, true)
	await process_frame


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
