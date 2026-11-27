extends "res://tests/test_idle_exploration_world.gd"


func _place_resident(village: Node, position: Vector2) -> void:
	village.resident_nodes[0].position = position
	village.resident_states[0].position = position


func _run() -> void:
	var previous_weather := OS.get_environment("CHIIKAWA_WEATHER")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	var village := _spawn(61)
	var state: Dictionary = village.resident_states[0]
	for resident: Dictionary in village.resident_states:
		resident.goal_id = -1
	village.game_seconds = 250.0
	state.last_meal_at = village.game_seconds
	state.last_rest_at = village.game_seconds
	var need_rhythm := float(state.need_rhythm)
	var work: Dictionary = village.content.activities.work
	var work_approach: Vector2 = village.path_graph.get_point_position(int(work.approaches[0]))
	var meal_approach: Vector2 = village.path_graph.get_point_position(int(village.content.activities.eat.approaches[0]))
	var rest_approach: Vector2 = village.path_graph.get_point_position(int(village.content.activities.rest.approaches[0]))
	var stocked := maxi(int(village.content.garden.shared_meal_cost),
		int(village.content.restoration.stage_costs[village.restoration_stage]))
	var journal_entries: int = village.journal.entry_count()
	var work_position := work_approach + Vector2(-10.0, -28.0)
	_place_resident(village, work_position)
	village.materials = stocked - 1
	_check(village._observe_field_opportunity(0) == "work", "low supplies make nearby weeds worth collecting")
	_check(village.materials == stocked - 1 and village.journal.entry_count() == journal_entries,
		"spotting work creates neither materials nor a journal entry")
	_place_resident(village, Vector2(2040.0, 675.0))
	_check(village._observe_field_opportunity(0).is_empty(), "low supplies do not reveal a distant work spot")
	var other: Dictionary = village.resident_states[1]
	other.goal_id = int(work.approaches[0])
	_place_resident(village, work_approach + Vector2(-90.0, -40.0))
	_check(village._choose_goal_id(0, "work", true) == int(work.approaches[1])
		and village._observe_field_opportunity(0).is_empty(),
		"an occupied nearby work spot does not expose a distant free spot")
	other.goal_id = -1
	_place_resident(village, work_position)
	village.materials = stocked
	_check(village._observe_field_opportunity(0).is_empty(), "sufficient supplies leave nearby weeds alone")

	state.last_meal_at = village.game_seconds - 160.0 * need_rhythm * 0.6
	_place_resident(village, meal_approach + Vector2(-24.0, 0.0))
	_check(village._exploration_exit_reason(state, false).is_empty() and village._observe_field_opportunity(0) == "eat",
		"nearby ramen is attractive before hunger is urgent")
	_place_resident(village, Vector2(2040.0, 675.0))
	_check(village._observe_field_opportunity(0).is_empty(), "the same hunger does not reveal distant ramen")
	state.last_meal_at = village.game_seconds
	state.last_rest_at = village.game_seconds - 210.0 * need_rhythm * 0.6
	_place_resident(village, rest_approach + Vector2(0.0, -24.0))
	_check(village._exploration_exit_reason(state, false).is_empty() and village._observe_field_opportunity(0) == "rest",
		"nearby seating is attractive before fatigue is urgent")
	_place_resident(village, Vector2(2040.0, 675.0))
	_check(village._observe_field_opportunity(0).is_empty(), "the same fatigue does not reveal distant seating")
	state.last_rest_at = village.game_seconds

	# Start on the neighboring meadow outside the protected work surface.
	# The same work approach is still within the resident's observation range.
	var walk_start := work_approach + Vector2(-50.0, -45.0)
	_place_resident(village, walk_start)
	state.action = "rest"
	state.phase = "recover"
	state.recent_goal_ids.clear()
	var safe_start: bool = walk_start.distance_to(work_approach) < 160.0 and village._can_field_roam(0)
	village._schedule_next_action(0, "field_roam")
	var walked := _until(village, func() -> bool:
		return state.phase == "field_walk" and village.resident_nodes[0].position.distance_to(walk_start) > 5.0, 20)
	_check(safe_start and walked and village.materials == stocked,
		"the resident walks from a safe point within sight of work while supplies are sufficient")

	village.materials = 0
	var work_visits := int(state.work_visits)
	var return_seen := false
	var work_arrival := false
	var awarded_before_completion := false
	var largest_step := 0.0
	var actor: Node2D = village.resident_nodes[0]
	for _step in 700:
		var before := actor.position
		_tick(village)
		largest_step = maxf(largest_step, before.distance_to(actor.position))
		return_seen = return_seen or (state.phase == "field_return" and state.field_next_action == "work")
		work_arrival = work_arrival or (state.action == "work" and state.phase == "act"
			and actor.position.distance_to(work_approach) <= 1.0)
		awarded_before_completion = awarded_before_completion or (int(state.work_visits) == work_visits and village.materials != 0)
		if int(state.work_visits) > work_visits:
			break
	_check(return_seen and work_arrival, "a walking resident notices weeds, then reaches the normal work approach")
	_check(largest_step <= float(village.content.residents[0].speed) * 0.1 + 0.01,
		"the handoff from free roaming to work keeps continuous movement")
	_check(not awarded_before_completion and int(state.work_visits) == work_visits + 1
		and village.materials == int(work.material_reward) and village.work_trace_until.has(int(work.approaches[0])),
		"only completed work earns materials and leaves a visible work trace")

	_dispose(village)
	OS.set_environment("CHIIKAWA_WEATHER", previous_weather)
	var failures := checks.filter(func(row): return not row.ok)
	print("IDLE FIELD OPPORTUNITY WORLD: %s (%d/%d)" % ["PASS" if failures.is_empty() else "FAIL", checks.size() - failures.size(), checks.size()])
	quit(0 if failures.is_empty() else 1)
