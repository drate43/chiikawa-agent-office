extends "res://tests/test_idle_armor_requests_world.gd"


func _run() -> void:
	var village := _spawn()
	var slots: Array = village.content.activities.work.approaches
	var counters: Array = village.content.activities.work.ticket_approaches
	var count: int = village.resident_states.size()
	_check(count == 8 and slots.size() >= count and counters.size() == 2, "eight residents share two ticket slots and eight distinct plots")
	if slots.size() < count:
		_dispose(village)
		quit(1)
		return
	village.resident_states[1].phase = "act"
	village._request_pair(0, "friend")
	village._schedule_next_action(0, "work")
	_check(village.resident_states[0].phase == "pair_wait" and village.labor_queue.is_empty()
		and not village.resident_states[0].has("labor_counter"), "a ready companion does not concurrently take a labor ticket")
	village._cancel_pair()
	_check(village.resident_states[0].phase == "recover", "a cancelled invitation releases its waiting companion")
	var reserved := {}
	for index in count:
		village.request_armor_visit(index, "labor")
		village._schedule_next_action(index, "work")
		var state: Dictionary = village.resident_states[index]
		reserved[state.goal_id] = true
	_check(reserved.size() == count and village.labor_queue.size() == count - counters.size(), "every worker reserves a plot but only two approach intake")
	var live_taken: Dictionary = village._live_destination_reservations(2)
	_check(counters.all(func(id): return live_taken.has(int(id))), "real sessions and temporary visitors see both virtual intake reservations")
	var waiting: Dictionary = village.resident_states[2]
	_check(waiting.phase == "labor_wait" and village.cancel_armor_request(2) and not village.labor_queue.has(String(waiting.id)),
		"a cancelled waiting resident releases queue and plot")
	village.request_armor_visit(2, "labor")
	village._schedule_next_action(2, "work")
	_check(village.labor_queue.back() == waiting.id, "a new ticket rejoins at the tail")
	var received := {}
	var active := {}
	var conflicts := false
	var queue_skips := false
	for tick in 1800:
		village.game_seconds += 0.1
		var held := {}
		for index in count:
			if active.has(index):
				continue
			var state: Dictionary = village.resident_states[index]
			var queued: bool = state.phase == "labor_wait"
			var first: String = "" if village.labor_queue.is_empty() else village.labor_queue.front()
			village._tick_resident(index, 0.1)
			if queued and state.has("labor_counter") and first != state.id:
				queue_skips = true
			if state.phase == "labor_receipt":
				received[index] = true
			if state.phase == "act" and state.action == "work":
				active[index] = true
			if state.has("labor_counter"):
				if held.has(state.labor_counter):
					conflicts = true
				held[state.labor_counter] = true
		if active.size() == count:
			break
	_check(not conflicts and not queue_skips, "no intake is shared and tickets start in FIFO order")
	_check(received.size() == count and active.size() == count,
		"all workers walk through receipt to their actual plot (%d received, %d at work)" % [received.size(), active.size()])
	for i in count:
		var pos: Vector2 = village.resident_nodes[i].position
		_check(pos.distance_to(village.path_graph.get_point_position(int(village.resident_states[i].goal_id))) <= 1.0, "resident occupies assigned plot %d" % i)
	if failures:
		for state: Dictionary in village.resident_states:
			print([state.id, state.phase, state.goal_id, state.position, state.get("labor_counter", -1)])
	_dispose(village)
	print("IDLE LABOR CAPACITY %s (%d checks)" % ["PASS" if failures == 0 else "FAIL", checks])
	quit(0 if failures == 0 else 1)
