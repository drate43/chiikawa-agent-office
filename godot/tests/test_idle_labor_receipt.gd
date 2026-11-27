extends "res://tests/test_idle_armor_requests_world.gd"


func _run() -> void:
	for condition in ["complete", "return_provider", "user", "provider"]:
		var village := _spawn()
		var state: Dictionary = village.resident_states[0]
		var stock: int = village.materials
		_check(village.request_armor_visit(0, "labor"), "queues an ordinary labor request")
		var ticket: String = village.armor_requests.current(String(state.id)).request_id
		village._schedule_next_action(0)
		for step in 700:
			if state.phase == "labor_receipt": break
			_tick(village, 0)
		var counter: int = state.get("labor_counter", -1)
		_check(state.phase == "labor_receipt" and village.content.activities.work.ticket_approaches.any(func(id): return int(id) == counter)
			and village.resident_nodes[0].position.distance_to(village.path_graph.get_point_position(counter)) <= 1.0,
			"resident reaches the ticket board before taking an assignment")
		_check(state.get("armor_request_id") == ticket and village.materials == stock
			and _request_entries(village, ticket).is_empty(), "the counter keeps the ticket open without awarding work")
		if condition in ["complete", "return_provider"]:
			_tick(village, 0, village.LABOR_RECEIPT_SECONDS / 2)
			_check(state.phase == "labor_receipt", "resident stays at the board during ticket pickup")
			_check(_arrive(village, 0, "work") and village.resident_nodes[0].position.distance_to(
				village.path_graph.get_point_position(int(state.goal_id))) <= 1.0, "resident walks from the ticket board to the reserved work plot")
			_check(village.materials == stock and village.armor_requests.current(String(state.id)).request_id == ticket,
				"arrival at the work plot still creates no reward")
			_tick(village, 0, float(state.remaining))
			_check(village.materials == stock and _request_entries(village, ticket).is_empty(), "picking weeds alone does not credit the ticket")
			_check(not village.content.live_manager.approaches.any(func(id): return int(id) == counter),
				"job tickets are separate from the AI coordination counter")
			var depot := int(village.content.activities.work.get("return_node", -1))
			_check(village.path_graph.get_point_position(depot).distance_to(village.armor_hub.anchors.labor.staff) < 100.0,
				"dropoff is within reach of the armored clerk")
			_check(state.action == "labor_return" and state.goal_id == depot and village.resident_nodes[0].carrying_material,
				"finished work carries the sack to the staffed counter")
			if condition == "return_provider":
				village.live_sessions.on_connection(true)
				village.live_sessions.on_snapshot([])
				village.live_sessions.on_session({"key":"codex:return","provider":"codex","sessionId":"return","eventSequence":1,
					"lastEvent":"turn_started","lifecycle":"running","currentActivity":"coding","connected":true,"taskProgress":{"startedAt":1}})
			for step in 700:
				if state.action != "labor_return" or state.phase == "labor_handoff": break
				_tick(village, 0)
			if condition == "complete":
				_check(village.resident_nodes[0].position.distance_to(village.path_graph.get_point_position(depot)) <= 1.0,
					"the physical hand-in reaches the staffed counter before normal life resumes")
			else:
				_check(state.action == "live" and not village.resident_nodes[0].carrying_material,
					"a real session interrupts the hand-in and clears the carried material")
			_check(village.materials == stock + (1 if condition == "complete" else 0)
				and _request_entries(village, ticket).size() == (1 if condition == "complete" else 0),
				"only a delivered sack awards materials and journals the job")

		else:
			if condition == "user":
				village.cancel_armor_request(0, "user")
			else:
				village.live_sessions.on_connection(true)
				village.live_sessions.on_snapshot([])
				village.live_sessions.on_session({"key":"codex:counter","provider":"codex","sessionId":"counter","eventSequence":1,
					"lastEvent":"turn_started","lifecycle":"running","currentActivity":"coding","connected":true,"taskProgress":{"startedAt":1}})
			_tick(village, 0)
			_check(not state.has("labor_counter") and not state.has("armor_request_id")
				and state.phase != "labor_receipt" and village.materials == stock and _request_entries(village,ticket).is_empty(),
				"interruption during receipt clears the ticket without a reward: " + condition)
		_dispose(village)
	print("IDLE LABOR RECEIPT %s (%d checks)" % ["PASS" if failures == 0 else "FAIL", checks])
	quit(0 if failures == 0 else 1)
