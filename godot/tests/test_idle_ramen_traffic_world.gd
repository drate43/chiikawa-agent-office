extends "res://tests/test_idle_exploration_world.gd"

const STEP := 1.0 / 60.0
const LIMIT_SECONDS := 20.0
const FOOT_CLEARANCE := 16.0
const ROAD_REENTRY := 36
const FIELD_REENTRY := 56
const EAST_REST := 50
const WEST_REST := 53


func _run() -> void:
	var previous_weather := OS.get_environment("CHIIKAWA_WEATHER")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	var village := _spawn(61)
	village.game_seconds = 660.25
	village.content.activities.rest.approaches = [EAST_REST, WEST_REST]
	# Limit this crossing fixture to the two opposing routes even after dark.
	village.content.activities.rest.sleep_bays = []
	var field_index: int = village.resident_states.find_custom(func(state: Dictionary): return state.id == "kurimanju")
	_check(field_index >= 0, "Kurimanju is present in the eight-resident fixture")
	if field_index < 0:
		_dispose(village)
		OS.set_environment("CHIIKAWA_WEATHER", previous_weather)
		quit(1)
		return

	# Positions match the first standoff in the natural full-map run, before
	# either resident's feet overlap and before the later queue arrives.
	var crossing := Vector2(894.7708, 680.0704)
	var returning := Vector2(907.9124, 667.2271)
	var graph: AStar2D = village.path_graph
	var east_goal := graph.get_point_position(EAST_REST)
	var west_goal := graph.get_point_position(WEST_REST)
	var field_entry := graph.get_point_position(FIELD_REENTRY)
	var road_actor: Node2D = village.resident_nodes[0]
	var field_actor: Node2D = village.resident_nodes[field_index]
	road_actor.position = crossing
	field_actor.position = returning
	var road: Dictionary = village.resident_states[0]
	var field: Dictionary = village.resident_states[field_index]
	road.merge({"phase": "travel", "action": "rest", "position": crossing, "goal_id": EAST_REST,
		"goal": east_goal, "route": graph.get_point_path(ROAD_REENTRY, EAST_REST), "route_index": 0,
		"last_rest_at": village.game_seconds, "last_meal_at": village.game_seconds}, true)
	field.merge({"phase": "field_return", "action": "field_roam", "position": returning, "goal_id": -1,
		"goal": field_entry, "route": PackedVector2Array(), "route_index": 0, "field_target": field_entry,
		"field_trail": PackedVector2Array([field_entry, field_entry]), "field_heading": Vector2.RIGHT,
		"field_next_action": "rest", "field_next_observation": village.game_seconds + 1.0,
		"last_rest_at": village.game_seconds, "last_meal_at": village.game_seconds}, true)
	road_actor.play_action("walk", crossing.direction_to(road.route[0]))
	field_actor.play_action("look", returning.direction_to(field_entry))
	var foot_clearance := _foot(road_actor).distance_to(_foot(field_actor))
	_check(foot_clearance > FOOT_CLEARANCE, "the reproduced standoff starts with separated feet")
	var before := [village.materials, village.discovered_scenes.duplicate(true), village.journal.entry_count()]
	var start: float = village.game_seconds
	var road_arrived := false
	var field_arrived := false
	var road_arrival_seconds := -1.0
	var field_arrival_seconds := -1.0
	var max_step := 0.0
	for frame in int(LIMIT_SECONDS / STEP):
		var road_before := _foot(road_actor)
		var field_before := _foot(field_actor)
		village.game_seconds += STEP
		if not road_arrived:
			village._tick_resident(0, STEP)
			foot_clearance = minf(foot_clearance, _foot(road_actor).distance_to(_foot(field_actor)))
		if not field_arrived:
			village._tick_resident(field_index, STEP)
			foot_clearance = minf(foot_clearance, _foot(road_actor).distance_to(_foot(field_actor)))
		max_step = maxf(max_step, maxf(road_before.distance_to(_foot(road_actor)), field_before.distance_to(_foot(field_actor))))
		road_arrived = road.phase == "act" and road.action == "rest" and road.goal_id == EAST_REST \
			and road_actor.position.distance_to(east_goal) <= 1.0
		field_arrived = field.phase == "act" and field.action == "rest" and field.goal_id == WEST_REST \
			and field_actor.position.distance_to(west_goal) <= 1.0 and not field.has("field_trail")
		if road_arrived and road_arrival_seconds < 0.0:
			road_arrival_seconds = village.game_seconds - start
		if field_arrived and field_arrival_seconds < 0.0:
			field_arrival_seconds = village.game_seconds - start
		if road_arrived and field_arrived:
			break
	var elapsed: float = village.game_seconds - start
	var max_speed: float = maxf(village.content.residents[0].speed, village.content.residents[field_index].speed)
	_check(road_arrived and field_arrived,
		"both residents reach their intended rest spots within %.0fs; road=%s field=%s" % [
			LIMIT_SECONDS, str(road_actor.position), str(field_actor.position)])
	_check(foot_clearance > FOOT_CLEARANCE, "passing keeps visible feet over 16px apart; minimum %.2fpx" % foot_clearance)
	_check(max_step <= max_speed * STEP + 0.01, "passing and reentry never teleport the two residents")
	_check([village.materials, village.discovered_scenes, village.journal.entry_count()] == before,
		"arriving at the intended activities creates no life completion or reward")
	_dispose(village)
	OS.set_environment("CHIIKAWA_WEATHER", previous_weather)
	var failures := checks.filter(func(row: Dictionary): return not row.ok)
	print("IDLE RAMEN TRAFFIC WORLD: %s (%d/%d), elapsed=%.2fs, arrivals=%.2fs/%.2fs, min_feet=%.2fpx, max_step=%.2fpx" % [
		"PASS" if failures.is_empty() else "FAIL", checks.size() - failures.size(), checks.size(), elapsed,
		road_arrival_seconds, field_arrival_seconds, foot_clearance, max_step])
	quit(0 if failures.is_empty() else 1)


func _foot(actor: Node2D) -> Vector2:
	return actor.position + actor.walking_lane_offset
