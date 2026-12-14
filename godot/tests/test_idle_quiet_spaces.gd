extends "res://tests/test_idle_armor_requests_world.gd"


func _run() -> void:
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	var w := _spawn()
	var original: int = w.materials
	w.materials = 0
	_check(w._next_shade_hint().contains("간식 바구니 재료 0/3개"), "first prop progress shows cost and current balance")
	var worker: Dictionary = w.resident_states[0]
	worker.merge({"action": "work", "phase": "act"}, true)
	_check(w._next_shade_hint().contains("풀 뽑는 중"), "show real field activity while waiting")
	worker.merge({"action": "labor_return", "phase": "travel"}, true)
	_check(w._next_shade_hint().contains("창구로 돌아오는 중"), "return progress precedes reward")
	worker.phase = "recover"
	w.materials = 3
	_check(w._next_shade_hint().contains("간식 바구니 놓기"), "an affordable prop gives an action")
	w.materials = original
	var state: Dictionary = w.resident_states[0]
	state.action = "rest"
	for mode in ["base", "east", "full"]:
		_check(w.set_map_mode(mode), "open " + mode)
		var graph: AStar2D = w.path_graph
		var table: Rect2 = w.workstation_bounds
		var stand: Rect2 = w.armor_hub.booth_rect("labor")
		_check(not w.has_node("PochettePajamaVisitor"), "no permanent costumed visitor")
		_check(not table.grow(16).intersects(stand), "day work and submissions have separate space")
		var cushion: Dictionary = w.content.activities.cushion
		var goal := graph.get_point_position(cushion.approaches[0])
		_check(goal.distance_to(w._point(cushion.prop_anchor)) <= 42 and not table.grow(125).has_point(goal), "cushion and feet share one quiet spot")
		w.environment_elapsed_offset = 535.0 - w.game_seconds
		var first: int = w._choose_goal_id(0, "rest", true)
		_check(first in w.content.activities.rest.sleep_bays, "night reserves a quiet stop")
		w.resident_states[1].goal_id = first
		var next: int = w._choose_goal_id(0, "rest", true)
		_check(first != next and next in w.content.activities.rest.sleep_bays, "never place a second mat over the first")
		for stop: int in w.content.activities.rest.sleep_bays:
			state.goal_id = stop
			var foot := graph.get_point_position(stop)
			var mat := Rect2(foot - Vector2(75, 68), Vector2(150, 90))
			_check(w._can_unroll_mat(state, foot) and not w._can_unroll_mat(state, table.get_center()), "only a physical arrival can unroll the mat")
			_check(graph.get_point_connections(stop).size() == 1 and not mat.grow(48).intersects(stand) and not mat.intersects(table), "no sleeping on a through lane or near the desk")
			w.environment_elapsed_offset = 180.0 - w.game_seconds
			_check(not w._can_unroll_mat(state, foot), "no night pose during the day")
			w.environment_elapsed_offset = 535.0 - w.game_seconds
		for stop: int in w.content.activities.rest.approaches:
			state.goal_id = stop
			_check(not w._can_unroll_mat(state, graph.get_point_position(stop)), "no mat at a daylight stop")
		w.resident_states[1].goal_id = -1
	for actor: Node2D in w.resident_nodes:
		if actor.character_id != "shisa":
			continue
		for action: String in ["leisure","live_planning","live_testing","bookbrowse"]:
			actor.play_action(action, Vector2.DOWN)
			_check("study" not in String(actor.sprite.animation), "Shisa only opens the textbook at the study spot")
	_dispose(w)
	print("QUIET SPACES ", checks, " checks, ", failures, " failures")
	quit(1 if failures else 0)
