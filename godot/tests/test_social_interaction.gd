extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	for _frame in range(5):
		await physics_frame
	var workers := []
	for index in range(3):
		workers.append({"dispatchId": "ctx_social_%d" % index, "taskId": "task_social", "agent": "codex",
			"workerState": "ready", "dispatchStatus": "dispatched", "outcome": "in_progress", "activity": "unknown",
			"requiresAction": true, "attentionCategories": ["unverifiable"]})
	var run := {"id": "run_social", "tasks": [], "workers": workers}
	world.agent_slots.on_orca_snapshot([run], "connected")
	for index in range(3):
		world.controllers[index].clear_assignment()
	world.agent_slots.on_orca_snapshot([run], "connected")
	if world.social_director.social_scene.get("phase") != "greet" or world.social_director.social_scene.get("indices", []).size() != 3:
		_fail("Same Run did not start a three-actor greeting")
		return
	if world.controllers[0].agent_activity != "idle" or world.registry.records["orca:ctx_social_0"].currentActivity != "unknown":
		_fail("Social grouping inferred Provider activity")
		return
	world.input_router.select_agent(1)
	if world.monitor_panel.detail_view.detail.text.find("소셜 연출 (게임 효과)") == -1:
		_fail("Click detail omitted the separate game effect")
		return
	for expected in ["acknowledge", "gather", "encourage", "relax"]:
		world.social_director.tick_social(3.0)
		if world.social_director.social_scene.get("phase") != expected:
			_fail("Social sequence skipped " + expected)
			return
	if world.social_director.social_scene.get("phase") == "celebrate":
		_fail("Unconfirmed completion played celebration")
		return
	world.social_director.tick_social(3.0)
	if not world.social_director.social_scene.is_empty() or not world.social_director.social_seen_runs.has("run_social"):
		_fail("Social sequence did not end and dedupe")
		return
	world.agent_slots.on_orca_snapshot([run], "connected")
	if not world.social_director.social_scene.is_empty():
		_fail("Duplicate snapshot restarted greeting")
		return
	workers[0].activity = "coding"
	world.agent_slots.on_orca_snapshot([run], "connected")
	if world.controllers[0].agent_activity != "coding":
		_fail("New work did not take priority")
		return
	workers[0].workerState = "succeeded"
	workers[0].dispatchStatus = "completed"
	workers[0].outcome = "succeeded"
	world.agent_slots.on_orca_snapshot([run], "connected")
	world.social_director.tick_social(9.0)
	if world.social_director.social_scene.get("phase") != "celebrate" or world.social_director.social_scene.get("indices", []).has(0):
		_fail("Confirmed success did not celebrate with available peers only")
		return
	world.cast.assign_agent_state(1, "testing")
	if not world.social_director.social_scene.is_empty() or world.agents[1].social_destination != Vector2.INF:
		_fail("New work did not cancel the social action")
		return
	workers[2].requiresAction = true
	workers[2].attentionCategories = ["question"]
	world.agent_slots.on_orca_snapshot([run], "connected")
	if world.social_director.social_available(2):
		_fail("Attention state remained eligible for social activity")
		return
	print("SOCIAL INTERACTION PASS: Run grouping, neutral activity, finite phases, no premature celebration, dedupe, confirmed success, work and attention priority")
	quit(0)


func _fail(message: String) -> void:
	push_error("SOCIAL INTERACTION FAIL: " + message)
	quit(1)
