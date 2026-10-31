extends SceneTree

const CAPTURE_DIR := "/private/tmp/chiikawa-task09-"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	Engine.time_scale = 4.0
	root.size = Vector2i(1280, 720)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	for _frame in range(6):
		await physics_frame
	if main.find_child("MockVillageDemo", true, false) == null:
		_fail("Mock demo button missing")
		return
	world.mock_demo.start_mock_village_demo()
	if world.control_panel.controls_host.visible or world.overview_panel.visible:
		_fail("Mock presentation panels still obscure the village")
		return
	var seen := {}
	var captured := {}
	var completion_visual_verified := false
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < 65000:
		await physics_frame
		var phase: String = world.mock_demo.mock_demo_phase
		if phase == "exam" and world.controllers[1].action_point == null and world.mock_demo.mock_demo_elapsed > 2.0:
			_fail("Hachi exam navigation lost: position=" + str(world.agents[1].global_position) + ", events=" + str(world.controllers[1].event_log))
			return
		if not phase.is_empty() and not seen.has(phase):
			seen[phase] = true
			if phase == "work":
				for index in range(3):
					var point = world.controllers[index].action_point
					var expected_activity: String = ["coding", "planning", "debugging"][index]
					if point == null and world.cast.active_manager_visits.get(index) == expected_activity:
						continue
					if point == null or point.kind != ["Weed", "StudyBook", "TrainingMonster"][index]:
						_fail("Distinct Mock work prop missing for actor %d" % index)
						return
			if phase == "exam_result":
				if world.agents[1].reaction_kind != "test_passed" or world.controllers[1].last_test_result_sequence < 0:
					_fail("Explicit Mock exam result did not reach Hachiware")
					return
		if phase == "completion" and world.controllers[1].behavior_state == "Working" and world.mock_demo.mock_demo_elapsed > 0.2:
			if world.agent_badges[1].text != "Mock 완료" or not world.status_label.text.begins_with("Mock 시연: 확인된 Mock 작업 완료"):
				_fail("Mock completion was not readable in the village")
				return
			completion_visual_verified = true
		if DisplayServer.get_name() != "headless" and phase in ["work", "greeting", "exam_result", "completion"] and not captured.has(phase):
			var ready: bool = phase != "work"
			if phase == "work":
				ready = true
				for index in range(3):
					ready = ready and world.controllers[index].action_point != null and world.controllers[index].action_point.animation_state == "working"
			ready = ready and (phase != "completion" or world.controllers[1].behavior_state == "Working")
			if ready:
				RenderingServer.force_draw()
				root.get_texture().get_image().save_png(CAPTURE_DIR + phase + ".png")
				captured[phase] = true
		if phase.is_empty() and seen.has("idle"):
			if DisplayServer.get_name() != "headless":
				RenderingServer.force_draw()
				root.get_texture().get_image().save_png(CAPTURE_DIR + "idle.png")
			break
	for required in ["work", "rest_for_greeting", "greeting", "clear_rest", "exam", "exam_result", "completion", "idle"]:
		if not seen.has(required):
			_fail("Mock sequence stopped before " + required + ": " + str(seen) + ", phase=" + world.mock_demo.mock_demo_phase + ", Hachi state=" + world.controllers[1].behavior_state + ", task=" + world.agents[1].task_state + ", route=" + str(world.agents[1].route_index) + "/" + str(world.agents[1].route.size()) + ", pos=" + str(world.agents[1].global_position) + ", others=" + str([world.agents[0].global_position, world.agents[2].global_position]) + ", point=" + str(world.controllers[1].action_point))
			return
	if not completion_visual_verified:
		_fail("Mock completion did not remain visible")
		return
	for index in range(3):
		if world.agents[index].task_state != "idle" or not world.agents[index].route.is_empty():
			_fail("Actor did not return to idle: %d" % index)
			return
	if not world.agents[0].controlled or not world.status_label.text.begins_with("Mock 시연 완료"):
		_fail("Mock sequence did not restore manual control or completion label")
		return
	if not world.control_panel.controls_host.visible or not world.overview_panel.visible:
		_fail("Mock presentation did not restore village controls")
		return
	world.mock_demo.start_mock_village_demo()
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	world._unhandled_input(escape)
	if not world.mock_demo.mock_demo_phase.is_empty() or not world.control_panel.controls_host.visible or not world.overview_panel.visible:
		_fail("Escape did not stop Mock presentation and restore controls")
		return
	print("MOCK VILLAGE DEMO PASS: work, greeting, explicit Mock exam result, completion, idle; phases=" + str(seen))
	quit(0)


func _fail(message: String) -> void:
	push_error("MOCK VILLAGE DEMO FAIL: " + message)
	quit(1)
