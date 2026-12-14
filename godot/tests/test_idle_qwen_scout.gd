extends "res://tests/test_idle_armor_requests_world.gd"

const Rules := preload("res://scripts/rules/idle_qwen_rules.gd")
const CAST := ["chiikawa", "hachiware", "usagi", "rakko", "shisa", "kani", "momonga"]


func _run() -> void:
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	OS.set_environment("CHIIKAWA_RESIDENT_QWEN", "0")
	for id: String in CAST + ["kurimanju"]:
		_outing(id)
	print("IDLE QWEN SCOUT %d/%d" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)


func _outing(id: String) -> void:
	var w := _spawn()
	w.set_map_mode("full")
	w.materials = 4
	var index: int = w.resident_states.find_custom(func(row: Dictionary) -> bool: return row.id == id)
	var state: Dictionary = w.resident_states[index]
	state.phase = "dwell"
	state.action = "rest"
	state.visits = 3
	state.last_meal_at = w.game_seconds
	state.last_rest_at = w.game_seconds
	var sky: Dictionary = w._environment_state()
	var candidates: Array[String] = w._routine_candidates(index, sky, "", {}, 0)
	var options := Rules.shortlist(state, w.content.residents[index], candidates, "", w.game_seconds, w.content.settings.work_cooldown)
	_check(candidates.count("labor_scout") == int(id in CAST), id + " has only its ordinary ticket roles")
	_check(options.count("labor_scout") == int(id in CAST) and options.size() <= 5, id + " shortlist respects the cast")
	for peer: Dictionary in w.resident_states:
		if not w.relationships.can_invite(id, peer.id, "friend"):
			continue
		var social := Rules.shortlist(state, w.content.residents[index], candidates, peer.id, w.game_seconds, w.content.settings.work_cooldown)
		_check("friend" in social and ("labor_scout" in social) == (id in CAST) and social.size() <= 5,
			id + " can meet " + peer.id + " without hiding an eligible ticket")
	var job: String = w.content.residents[index].get("field_job", "")
	_check(job.is_empty() or job in candidates, id + " keeps its personal job")
	if "labor_scout" not in options:
		_dispose(w)
		return
	_check("take a hunt ticket and meet a creature" in Rules.prompt(state, options, sky.period, "", 0, w.game_seconds), id + " sees the job in the prompt")
	if id == "usagi":
		_check("labor_scout" not in w._routine_candidates(index, sky, "meal", {}, 0), "urgent needs come first")
		_check("labor_scout" not in w._routine_candidates(index, {"period": "night"}, "", {}, 0), "night closes the desk")
		w.materials = 1
		_check("labor_scout" not in w._routine_candidates(index, sky, "", {}, 0), "low stock retains ordinary work")
		w.materials = 4
		state.visits = 1
		_check("labor_scout" not in w._routine_candidates(index, sky, "", {}, 0), "no ticket on first outing")
		state.visits = 3
	state.last_work_time = w.game_seconds
	_check("labor_scout" not in w._routine_candidates(index, sky, "", {}, 0), "respects work cooldown")
	state.last_work_time = -INF
	# Inject just the model's index. The normal scheduler must validate the reply,
	# accept the job, travel to the desk and let the event director pick the encounter.
	var client: RefCounted = w.resident_qwen
	client.ready = true
	client._inflight = {"id": id, "seq": 1, "actions": options, "sent": Time.get_ticks_msec(),
		"context": w._routine_context(index, sky, state.visits)}
	client._offers[id] = 1
	client._receive({"seq": 1, "index": options.find("labor_scout")})
	client.ready = false
	w._schedule_next_action(index)
	_check(state.action == "labor_scout" and client.accepted == 1, id + " can select its own ticket")
	var request: Dictionary = w.armor_requests.current(id)
	_check(request.get("action") == "labor_scout" and request.get("request_id") == state.get("armor_request_id"), id + " binds the request")
	if request.get("action") != "labor_scout":
		_dispose(w)
		return
	var peer := 0 if index != 0 else 1
	w.resident_states[peer].visits = 3
	_check("labor_scout" not in w._routine_candidates(peer, sky, "", {}, 0), "no second autonomous ticket in the same slot")
	w.resident_states[peer].visits = 0
	var delayed := false
	var receipt := false
	var visible := false
	var reported := false
	var finished: Array = []
	for i in 720:
		w.tick_game(STEP)
		if id == "chiikawa" and not delayed and w._waiting_for_ticket_encounter(state) and w.world_events.snapshot().is_empty():
			# A previous scene may occupy the slot longer than the 38 s field search.
			w.world_events.load_snapshot({"start_remaining": 45.0}, w.game_seconds)
			delayed = true
		receipt = receipt or state.phase == "labor_receipt"
		reported = reported or state.phase == "labor_handoff"
		if not visible and w.world_event_creatures.status("creature").get("visible", false):
			var event: Dictionary = w.world_events.snapshot()
			visible = event.get("id") in ["X26", "X27", "X29", "X30"] and id in event.resident_ids
		if w.armor_requests.current(id).get("request_id") != request.get("request_id"):
			finished = w.armor_requests.recent_entries().filter(func(row: Dictionary): return row.request_id == request.get("request_id"))
			break
	if id == "chiikawa":
		_check(delayed, "shared event cooldown overlaps a normal ticket")
	_check(receipt and visible and reported, id + " visits the counter, sees a live creature and returns")
	_check(finished.size() == 1 and finished[0].status == "completed", id + " completes only once")
	_check(w.materials == 4 + w.content.activities.labor_scout.material_reward, id + " gets one reward")
	_dispose(w)
