extends Node

# Owns the Mock demos started from the control panel: the three-friend social demo,
# the Mock village work demo, and the automatic Mock scenario rotation.
# World state is read through `world`.
var world: Node2D
var mock_scenario: Array[String] = ["coding", "researching", "planning", "testing", "debugging", "idle"]
var scenario_index := 0
var scenario_remaining := -1.0
var mock_demo_phase := ""
var mock_demo_elapsed := 0.0
var mock_demo_completion_shown := false


# Called by the world at the original rotation point in _process.
func tick_scenario(delta: float) -> void:
	if scenario_remaining >= 0.0:
		scenario_remaining -= delta
		if scenario_remaining < 0.0:
			for index in range(world.agents.size()):
				if not world.live_sessions.values().has(index) and not world.orca_slots.values().has(index):
					world.controllers[index].request_activity(mock_scenario[(scenario_index + index) % mock_scenario.size()])
			scenario_index += 1
			scenario_remaining = 9.0


# Esc stops a running Mock village demo. Returns true when the event was consumed.
func handle_unhandled_input(event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE and not mock_demo_phase.is_empty():
		stop_mock_village_demo()
		world.get_viewport().set_input_as_handled()
		return true
	return false


func start_mock_social_demo() -> void:
	if world.agents.size() < 3 or not world.social_director.social_scene.is_empty() or world.social_director.social_cooldown > 0.0:
		return
	for index in range(3):
		if world.live_sessions.values().has(index) or world.orca_slots.values().has(index):
			return
	scenario_remaining = -1.0
	for index in range(3):
		world.agents[index].controlled = false
		world.controllers[index].clear_assignment()
		world.controllers[index].agent_activity = "idle"
		world.registry.upsert_mock(index, "idle")
	world.social_director.start_social([0, 1, 2], "mock-demo", true)
	world.status_label.text = "Mock 소셜 데모: 인사 → 모임 → 확인된 Mock 성공 → 휴식"


func start_mock_village_demo() -> void:
	if not mock_demo_phase.is_empty():
		stop_mock_village_demo()
		return
	if world.agents.size() < 3:
		return
	for index in range(3):
		if world.live_sessions.values().has(index) or world.orca_slots.values().has(index):
			return
	scenario_remaining = -1.0
	mock_demo_phase = "work"
	world.control_panel.update_village_panels()
	world.social_director.end_social()
	world.social_director.social_cooldown = 0.0
	for index in range(3):
		world.agents[index].controlled = false
		world.controllers[index].clear_assignment()
		world.controllers[index].agent_activity = "idle"
		world.registry.upsert_mock(index, "idle")
	mock_demo_elapsed = 0.0
	for index in range(3):
		world.cast.assign_agent_state(index, ["coding", "planning", "debugging"][index], true)
	world.status_label.text = "Mock 시연: 치이카와 잡초 뽑기 · 하치와레 공부 · 우사기 토벌 (Esc 중단)"


func stop_mock_village_demo() -> void:
	mock_demo_phase = ""
	world.social_director.end_social()
	world.agents[0].controlled = true
	world.control_panel.update_village_panels()
	world.status_label.text = "Mock 마을 작업 시연 정지"


# Called by the world at the original Mock demo point in _process (set_process(false) on this node).
func _process(delta: float) -> void:
	if mock_demo_phase.is_empty():
		return
	mock_demo_elapsed += delta
	if mock_demo_phase == "work":
		var all_working := true
		for index in range(3):
			all_working = all_working and world.controllers[index].behavior_state in ["Working", "Reacting"] and world.agents[index].route.is_empty()
		if not all_working or mock_demo_elapsed < 2.0:
			return
		mock_demo_phase = "rest_for_greeting"
		mock_demo_elapsed = 0.0
		for index in range(3):
			world.controllers[index].dwell_remaining = 0.0
			world.cast.assign_agent_state(index, "idle")
		world.status_label.text = "Mock 시연: 세 친구가 인사하러 이동합니다."
	elif mock_demo_phase == "rest_for_greeting":
		for index in range(3):
			if not world.social_director.social_available(index):
				return
		world.social_director.social_cooldown = 0.0
		world.social_director.start_social([0, 1, 2], "mock-village-demo")
		if not world.social_director.social_scene.is_empty():
			mock_demo_phase = "greeting"
			world.status_label.text = "Mock 시연: 세 친구가 인사하고 응원합니다."
	elif mock_demo_phase == "greeting":
		if not world.social_director.social_scene.is_empty():
			return
		mock_demo_phase = "clear_rest"
		mock_demo_elapsed = 0.0
		world.controllers[0].dwell_remaining = 0.0
		world.cast.assign_agent_state(0, "coding")
		world.status_label.text = "Mock 시연: 치이카와가 다시 풀밭으로 향합니다."
	elif mock_demo_phase == "clear_rest":
		if world.agents[0].global_position.distance_to(world.agents[1].global_position) < 160.0:
			return
		mock_demo_phase = "exam"
		mock_demo_elapsed = 0.0
		world.controllers[1].dwell_remaining = 0.0
		world.cast.assign_agent_state(1, "testing")
		world.status_label.text = "Mock 시연: 하치와레 검정시험 연출"
	elif mock_demo_phase == "exam":
		if world.controllers[1].behavior_state != "Working" or world.agents[1].task_state != "testing":
			return
		world.controllers[1].apply_verified_test_result("passed", world.controllers[1].last_test_result_sequence + 1)
		mock_demo_phase = "exam_result"
		mock_demo_elapsed = 0.0
		world.status_label.text = "Mock 시연: 확인된 Mock 시험 통과"
	elif mock_demo_phase == "exam_result" and mock_demo_elapsed >= 1.0:
		mock_demo_phase = "completion"
		mock_demo_elapsed = 0.0
		mock_demo_completion_shown = false
		world.controllers[1].dwell_remaining = 0.0
		world.cast.assign_agent_state(1, "completed")
		world.status_label.text = "Mock 시연: 확인된 Mock 작업 완료"
	elif mock_demo_phase == "completion" and world.agents[1].task_state == "completed" and world.controllers[1].behavior_state == "Working":
		if not mock_demo_completion_shown:
			mock_demo_completion_shown = true
			mock_demo_elapsed = 0.0
		elif mock_demo_elapsed >= 2.0:
			mock_demo_phase = "idle"
			mock_demo_elapsed = 0.0
			for index in range(3):
				world.controllers[index].dwell_remaining = 0.0
				world.cast.assign_agent_state(index, "idle")
			world.status_label.text = "Mock 시연: 세 친구가 휴식 공간으로 돌아갑니다."
	elif mock_demo_phase == "idle":
		for index in range(3):
			if world.agents[index].task_state != "idle" or not world.agents[index].route.is_empty() or world.controllers[index].behavior_state != "Resting":
				return
		mock_demo_phase = ""
		world.agents[0].controlled = true
		world.control_panel.update_village_panels()
		world.status_label.text = "Mock 시연 완료: 세 친구가 휴식 중입니다."
