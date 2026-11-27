extends "res://tests/test_idle_exploration_world.gd"

func _run() -> void:
	var graph := preload("res://scripts/idle_game/idle_route_graph.gd")
	var origin := Vector2(260, 320)
	var end := Vector2(470, 320)
	var path := PackedVector2Array([end])
	var spots := {}
	for visit in 12:
		var marked := []
		var stops := []
		var planned := graph.meadow_stroll(origin, path, "base", {"blockers":[]}, hash(["hachiware",visit]), 26.0, marked, stops)
		_check(planned.size() == 2 and planned[-1] == end and marked == [0,1] and stops == [0], "both meadow legs use traffic protection and preserve destination")
		spots[planned[0]] = true
	_check(spots.size() > 5, "repeat trips select distinct coordinates on the same open ground")
	var unchanged := graph.meadow_stroll(origin, path, "base", {"blockers":[Rect2(300,160,130,320)]}, 1, 26, [], [])
	_check(unchanged == path, "obstructed grass is never inserted")
	var original_weather := OS.get_environment("CHIIKAWA_WEATHER")
	OS.set_environment("CHIIKAWA_WEATHER","clear")
	var v := _spawn(61)
	var state: Dictionary = v.resident_states[0]
	v.resident_nodes[0].position = v.path_graph.get_point_position(37)
	state.position = v.resident_nodes[0].position
	v.content.activities.explore_walk.approaches = [61]
	v._schedule_next_action(0, "explore_walk")
	var stopped := _until(v, func(): return state.has("field_pause"))
	_check(stopped, "ordinary outing pauses on open grass")
	if stopped:
		var spot: Vector2 = v.resident_nodes[0].position
		_tick(v,0.1)
		_check(spot == v.resident_nodes[0].position, "actor lingers at field stop")
		v.live_sessions.on_connection(true)
		v.live_sessions.on_snapshot([])
		v.live_sessions.on_session(_record(1,"running"))
		_tick(v,0.1)
		_check(not state.has("field_pause"), "actual AI request ends field observation immediately")
		_check(_until(v,func(): return state.phase.begins_with("live_")), "resident takes the safe leg back and reports for work")
	_dispose(v)
	OS.set_environment("CHIIKAWA_WEATHER", original_weather)
	var failed := checks.filter(func(row): return not row.ok)
	print("MEADOW STROLL ", checks.size()-failed.size(), "/", checks.size(), " different spots=", spots.size())
	quit(0 if failed.is_empty() else 1)
