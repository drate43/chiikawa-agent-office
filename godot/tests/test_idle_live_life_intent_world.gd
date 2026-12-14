extends "res://tests/test_idle_armor_requests_world.gd"

const ACTIVITY_BY_SCENARIO := {
	"meal": "eat", "helper": "ramen_help", "bookshop": "bookshop_visit",
	"study": "exam_study", "forest": "forest_observe",
}
const STAFF_BY_ACTION := {"eat": "ramen", "ramen_help": "ramen_help", "pochette_visit": "pochette"}
const FIRST_SESSION := "life-intent-first"
const SECOND_SESSION := "life-intent-second"


func _run() -> void:
	var previous_weather := OS.get_environment("CHIIKAWA_WEATHER")
	for scenario: String in ["clear", "travel", "queued", "night", "rain", "occupied",
			"hungry", "meal", "helper", "bookshop", "study", "forest"]:
		OS.set_environment("CHIIKAWA_WEATHER", "clear")
		_visit(scenario)
	OS.set_environment("CHIIKAWA_WEATHER", previous_weather)
	print("IDLE LIVE LIFE INTENT WORLD: %s (%d/%d)" % ["PASS" if failures == 0 else "FAIL", checks - failures, checks])
	quit(0 if failures == 0 else 1)


func _visit(scenario: String) -> void:
	var village := _spawn()
	village.environment_elapsed_offset = 200.0 - village.game_seconds
	var action: String = ACTIVITY_BY_SCENARIO.get(scenario, "pochette_visit")
	var staff: String = STAFF_BY_ACTION.get(action, "")
	var inside_venue := not staff.is_empty()
	var resident := "shisa" if action == "ramen_help" else "chiikawa"
	var index: int = village.resident_states.find_custom(func(row: Dictionary): return row.id == resident)
	var state: Dictionary = village.resident_states[index]
	if action == "forest_observe":
		village._apply_map_mode("full")
		state.goal_id = 2013
		state.position = village.path_graph.get_point_position(2013)
		village.resident_nodes[index].position = state.position
	var origin: Vector2 = village.resident_nodes[index].position
	state.last_meal_at = village.game_seconds - 95.0 if scenario == "hungry" else village.game_seconds
	state.last_rest_at = village.game_seconds
	var starting_meal := float(state.last_meal_at)
	var starting_materials := int(village.materials)
	var starting_album: Dictionary = village.discovered_scenes.duplicate()
	if inside_venue:
		_check(village.request_armor_visit(index, staff), scenario + " queues the original request")
	elif action != "forest_observe":
		_check(village.request_place_visit(index, action), scenario + " queues the original visit")
	village._schedule_next_action(index, action if action == "forest_observe" else "")
	var original_request: String = village.armor_requests.current(resident).get("request_id", "")
	var entrance_id := int(state.goal_id)
	if scenario == "travel":
		for frame in 4:
			_tick(village, index)
		_check(state.phase == "travel" and origin.distance_to(village.resident_nodes[index].position) > 1.0,
			"travel scenario interrupts a moving resident")
	else:
		var arrived := _arrive(village, index, action)
		_check(arrived and origin.distance_to(village.resident_nodes[index].position) > 30.0
			and _at_destination(village, index, inside_venue),
			scenario + " walks to the real place and enters any reserved room")
		if not arrived:
			_dispose(village)
			return
		_tick(village, index, 1.25)
	village.live_sessions.on_connection(true)
	village.live_sessions.on_snapshot([])
	village.live_sessions.preferences["codex:" + FIRST_SESSION] = index
	var interrupted_at: Vector2 = village.resident_nodes[index].position
	_session(village, FIRST_SESSION, false)
	if scenario != "travel":
		_check(String(state.phase).begins_with("live_") and village.resident_nodes[index].position == interrupted_at,
			scenario + " hands control to the live session at the resident's feet as soon as the signal arrives")
	_check(village.live_requests.get(index, {}).get("unfinished_outing") == action, scenario + " remembers the interrupted visit")
	_check(not village.venue_visits.snapshot().has(resident) and village.resident_nodes[index].visible,
		scenario + " releases the seat and restores the outdoor actor immediately")
	var ready := _advance_until(village, index, func(): return state.phase == "live_act")
	_check(ready, scenario + " resident walks to the actual workstation")
	if not ready:
		_dispose(village)
		return
	var history: Array = village.armor_requests.recent_entries()
	var cancellation := history.filter(func(entry: Dictionary): return entry.request_id == original_request)
	if inside_venue:
		_check(cancellation.size() == 1 and cancellation[0].status == "cancelled"
			and cancellation[0].reason == "actual_session" and _request_entries(village, original_request).is_empty(),
			scenario + " the original request is cancelled without a diary entry")
	_check(_activity_count(village, resident, action) == 0 and _diary_count(village, resident, action) == 0
		and state.last_meal_at == starting_meal and village.materials == starting_materials
		and village.discovered_scenes == starting_album,
		scenario + " cancelled visit creates no completion, diary, meal, materials or album entry")

	var other_ramen_place := ""
	var returning_ramen_place := ""
	match scenario:
		"meal", "helper":
			returning_ramen_place = "ramen_main" if action == "eat" else "ramen_helper"
			other_ramen_place = "ramen_helper" if action == "eat" else "ramen_main"
			var guest := "shisa" if action == "eat" else "hachiware"
			_check(village.venue_visits.reserve(guest, "ramen", other_ramen_place, 1) == 0
				and village.venue_visits.arrive(guest), scenario + " another resident occupies the other ramen place")
		"night":
			village.environment_elapsed_offset = 600.0 - village.game_seconds
			_check(village._environment_state().period == "night", "night fixture reaches a real night period")
		"rain":
			OS.set_environment("CHIIKAWA_WEATHER", "rain")
		"occupied":
			# Reserve the actual seat independently of the outdoor goal to exercise capacity.
			_check(village.venue_visits.reserve("hachiware", "pochette", "pochette_main", 1) == 0
				and village.venue_visits.arrive("hachiware"), "the only shop seat now belongs to another resident")
		"hungry":
			# Time at the workstation is elapsed game time, including for basic needs.
			village.game_seconds += 70.0
			_check(village._urgent_destination(index) == "eat", "the resident has an urgent meal before release")
		"queued":
			village.live_sessions.preferences["codex:" + SECOND_SESSION] = index
			_session(village, SECOND_SESSION, false)
			_check(village.live_sessions.queue.has("codex:" + SECOND_SESSION), "second live session queues")

	var workstation: Vector2 = village.resident_nodes[index].position
	_session(village, FIRST_SESSION, true)
	_check(state.phase == "live_react" and is_equal_approx(float(state.remaining), 2.0),
		scenario + " terminal signal starts the two-second reaction")
	_advance_until(village, index, func(): return false, 7)
	_check(state.phase == "live_react" and village.resident_nodes[index].position == workstation,
		scenario + " resident holds position for the reaction")
	if scenario == "queued":
		_check(_advance_until(village, index, func(): return village.live_requests.get(index, {}).get("key") == "codex:" + SECOND_SESSION \
			and village.resident_states[index].phase == "live_act"), "queued session takes control before any resumed outing")
		_check(village.live_requests.get(index, {}).get("unfinished_outing") == action
			and not village.venue_visits.snapshot().has(resident) and _activity_count(village, resident, action) == 0,
			"queued session carries the first visit's intention without completing it")
		workstation = village.resident_nodes[index].position
		_session(village, SECOND_SESSION, true)
	_check(_advance_until(village, index, func(): return not village.live_requests.has(index), 12), scenario + " live control releases")
	if scenario in ["night", "rain", "occupied", "hungry"]:
		_check(state.action != action and _activity_count(village, resident, action) == 0
			and not village.venue_visits.snapshot().has(resident), scenario + " prevents an immediate return to the shop")
		if scenario == "hungry":
			_check(state.action == "eat", "urgent hunger takes the resident to a meal")
		if scenario == "occupied":
			_check(village.venue_visits.snapshot().get("hachiware", {}).get("phase") == "staying",
				"the waiting resident does not take the occupant's seat")
		_dispose(village)
		return

	_check(state.action == action and state.phase == "travel" and state.goal_id == entrance_id
		and not state.route.is_empty() and village.resident_nodes[index].position == workstation,
		scenario + " starts a new route at the workstation to the original destination")
	var returned := _arrive(village, index, action)
	_check(returned and workstation.distance_to(village.resident_nodes[index].position) > 30.0
		and village.resident_nodes[index].position.distance_to(village.path_graph.get_point_position(entrance_id)) <= 1.0
		and _at_destination(village, index, inside_venue),
		scenario + " physically returns to the original place")
	if returned:
		if not other_ramen_place.is_empty():
			var visits: Dictionary = village.venue_visits.snapshot()
			var guest := "shisa" if action == "eat" else "hachiware"
			_check(visits.get(resident, {}).get("place_id") == returning_ramen_place
				and visits.get(guest, {}).get("place_id") == other_ramen_place,
				scenario + " both ramen places can be used without displacing the other resident")
		var duration: float = village.content.activities[action].duration
		_check(is_equal_approx(float(state.remaining), duration), scenario + " the new visit starts with its full duration")
		_tick(village, index, duration - STEP)
		_check(_activity_count(village, resident, action) == 0, scenario + " the return has not finished early")
		_tick(village, index)
		var new_history: Array = village.armor_requests.recent_entries()
		var completions := new_history.filter(func(entry: Dictionary): return entry.action == action and entry.status == "completed")
		if inside_venue:
			_check(completions.size() == 1 and completions[0].request_id != original_request
				and _request_entries(village, completions[0].request_id).size() == 1,
				scenario + " the completed return records one fresh request and diary entry")
		else:
			_check(_diary_count(village, resident, action) == 1, scenario + " completed return records one diary entry")
		_check(state.last_meal_at > starting_meal if action == "eat" else state.last_meal_at == starting_meal,
			scenario + " only the completed meal updates the hunger timestamp")
		_tick(village, index)
		_check(_activity_count(village, resident, action) == 1 and _request_entries(village, original_request).is_empty()
			and village.materials == starting_materials and not village.venue_visits.snapshot().has(resident),
			scenario + " completion is counted once and releases any reserved seat")
	_dispose(village)


func _session(village: Node, id: String, completed: bool) -> void:
	# Inject an isolated Bridge record through the real session signal path.
	village.live_sessions.on_session({"key": "codex:" + id, "provider": "codex", "sessionId": id,
		"eventSequence": 2 if completed else 1, "lastEvent": "turn_completed" if completed else "turn_started",
		"lifecycle": "completed" if completed else "running", "currentActivity": "coding", "connected": true,
		"taskProgress": {"startedAt": 1}})


func _advance_until(village: Node, index: int, condition: Callable, steps: int = 600) -> bool:
	for frame in steps:
		if condition.call():
			return true
		village.live_sessions.tick(STEP)
		_tick(village, index)
	return condition.call()


func _activity_count(village: Node, resident: String, action: String) -> int:
	return village.activity_log.filter(func(row: Dictionary): return row.resident == resident and row.action == action).size()


func _diary_count(village: Node, resident: String, action: String) -> int:
	return village.journal.recent_entries().filter(func(row: Dictionary): return row.action == action and row.resident_ids == [resident]).size()


func _at_destination(village: Node, index: int, inside_venue: bool) -> bool:
	var actor: Node2D = village.resident_nodes[index]
	var resident: String = village.resident_states[index].id
	if inside_venue:
		var visit: Dictionary = village.venue_visits.snapshot().get(resident, {})
		# The open-air pajama stall keeps its visitor in the world. Indoors, only the room shows them.
		return visit.get("phase") == "staying" and visit.get("venue_id") == STAFF_BY_ACTION[village.resident_states[index].action].trim_suffix("_help") \
			and actor.visible == (visit.venue_id == "pochette")
	return actor.visible and not village.venue_visits.snapshot().has(resident)
