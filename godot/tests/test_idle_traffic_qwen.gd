extends "res://tests/test_idle_resident_road_encounters.gd"


class Choices extends "res://scripts/idle_game/idle_local_qwen.gd":
	var first := "left"

	func submit(id: String, context: Array, actions: Array[String], partner: String, _prompt: String) -> void:
		submitted += 1
		_inflight = {"id": id, "seq": submitted, "context": context, "actions": actions,
			"partner": partner, "sent": Time.get_ticks_msec()}
		_offers[id] = submitted
		if first in actions:
			_receive({"seq": submitted, "index": actions.find(first)})


func _run() -> void:
	OS.set_environment("CHIIKAWA_RESIDENT_QWEN", "0")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	var world := _world(["chiikawa", "hachiware"], Vector2(880, 815))
	var q := Choices.new()
	world.resident_qwen = q
	world.settings.resident_qwen = true
	q.ready = true
	var from := Vector2(810, 815)
	var to := Vector2(960, 815)
	var first := _place(world, "chiikawa", from, PackedVector2Array([to]), "work")
	var second := _place(world, "hachiware", to, PackedVector2Array([from]), "rest")
	var a: Node2D = world.resident_nodes[first]
	var b: Node2D = world.resident_nodes[second]
	var choice = world.traffic_choice
	var own := "pass/chiikawa"
	q._offers.chiikawa = null
	var one: Dictionary = choice.approach(world, first, to)
	_check(one.get("choice") == "left" and q._offers.has("chiikawa"), "walking has its own inference slot")
	q.first = "right"
	choice.approach(world, second, from)
	_check(q.submitted == 2 and q._inflight.get("id") == "pass/hachiware"
		and "right" not in q._inflight.actions, "two residents do not choose the same physical lane")
	choice.clear(q, "hachiware")
	q._receive({"seq": q.submitted, "index": 0})
	_check(q.take("pass/hachiware").is_empty(), "a cancelled response cannot steer a later walk")
	choice.clear(q, "chiikawa")
	q.first = ""
	choice.approach(world, first, to)
	var late := q.submitted
	world.game_seconds += 1.0
	q._receive({"seq": late, "index": 0})
	_check(choice.approach(world, first, to).is_empty() and not q.has_reply(own), "late response discarded")
	choice.clear(q, "chiikawa")
	choice.approach(world, first, to)
	b.visible = false
	q._receive({"seq": q.submitted, "index": 0})
	_check(choice.approach(world, first, to).is_empty() and not q.has_reply(own), "no ghost peer")
	b.visible = true
	b.position = from + Vector2(84, 0)
	q.first = "wait"
	for tick in 4:
		world.game_seconds += DT
		world._tick_resident(first, DT)
	_check(a.position == from and q.traffic_accepted == 1, "one wait counted once, not once per tick")
	world.game_seconds += 1.0
	world._tick_resident(first, DT)
	_check(a.position != from and q.traffic_accepted == 1, "wait expires and original goal remains")
	q.first = "right"
	choice.clear(q, "chiikawa")
	world.live_requests[first] = {}
	var requests := q.submitted
	_check(choice.approach(world, first, to).is_empty() and q.submitted == requests, "live work preempts walking AI")
	world.live_requests.clear()
	world.settings.resident_qwen = false
	_check(choice.approach(world, first, to).is_empty() and q.submitted == requests, "opt-out preserves ordinary traffic")
	_dispose(world)
	_check_board_bend()
	print("TRAFFIC QWEN: %d/%d" % [checks - failures, checks])
	quit(1 if failures else 0)


func _check_board_bend() -> void:
	var w := _world(["kani", "momonga"], Vector2(720, 625))
	w.set_map_mode("full")
	var graph: AStar2D = w.path_graph
	var from := graph.get_point_position(52)
	var to := graph.get_point_position(51)
	var i := _place(w, "kani", from, PackedVector2Array([to]), "home")
	var actor: Node2D = w.resident_nodes[i]
	actor.set_walking_lane(Vector2(0, 80))
	_check(w.street.y_sort_enabled and w.job_board.get_parent() == w.street
		and actor.y_sort_enabled and actor.sprite.get_parent().global_position.is_equal_approx(
			w.CharacterEngine.foot_position(actor)), "sort by the actual foot on a passing lane")
	actor.set_walking_lane(Vector2.ZERO)
	var j := _place(w, "momonga", from.move_toward(to, 20.0), PackedVector2Array([from]), "rest")
	w.resident_states[j].phase = "act"
	var board: Rect2 = w.armor_hub.board_with_posts().grow(w.EXPLORE_RADIUS)
	var clear := true
	for n in 40:
		var foot: Vector2 = w.CharacterEngine.foot_position(actor)
		w.game_seconds += STEP
		if n == 3:
			w.resident_nodes[j].visible = false
		w._tick_resident(i, STEP)
		var end: Vector2 = w.CharacterEngine.foot_position(actor)
		clear = clear and not w.IdlePropLayout.segment_intersects_rect(foot, end, board)
		if w.resident_states[i].phase != "travel":
			break
	_check(clear and actor.position.distance_to(to) <= 1.0, "sidestep and return both clear the board")
	_dispose(w)
