extends SceneTree

# Reward greeting (docs/IDLE_GAME_DIRECTOR_REVIEW_2026-11-01.md proposal 4): a confirmed completion picking up
# its reward brings one strolling (or napping, with waking_up art) companion to the carrier's home to wave,
# then the companion goes back. One greeting at a time, cooldown, no real record change.
const Rules := preload("res://scripts/rules/reward_greeting_rules.gd")
const MINUTE := 60.0 * 1000.0
var failures := 0
var sequence := 0


func _initialize() -> void:
	call_deferred("_run")


func _now() -> float:
	return Time.get_unix_time_from_system() * 1000.0


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("REWARD GREETING FAIL: " + message)


func _frames(count: int) -> void:
	for _frame in range(count):
		await physics_frame


func _session(id: String, minutes_ago: float) -> Dictionary:
	sequence += 1
	return {"key": "claude:" + id, "provider": "claude", "sessionId": id, "agentId": "", "parentAgentId": "",
		"projectName": "office", "state": "idle", "currentActivity": "idle", "lifecycle": "waiting",
		"connected": true, "connectionStatus": "connected", "lastEvent": "session_idle", "eventSequence": sequence,
		"lastEventAt": _now() - minutes_ago * MINUTE,
		"taskProgress": {"projectName": "office", "taskTitle": "맞이 검사", "lifecycle": "waiting", "lastEventAt": _now() - minutes_ago * MINUTE}}


func _rules() -> void:
	var now := _now()
	_expect(Rules.task_ms({"taskProgress": {"startedAt": now - 20.0 * MINUTE}}, now) >= Rules.LONG_TASK_MS, "20 min task not long")
	_expect(Rules.task_ms({}, now) == 0.0, "Missing startedAt not 0")
	_expect(Rules.should_greet(Rules.LONG_TASK_MS, 999.0, 0.99), "Long task did not greet")
	_expect(not Rules.should_greet(Rules.LONG_TASK_MS, 10.0, 0.0), "Cooldown ignored")
	_expect(not Rules.should_greet(60000.0, 999.0, 0.5), "Short task greeted above the chance")
	_expect(Rules.should_greet(60000.0, 999.0, 0.1), "Short task never greets")
	var at := Vector2(100, 100)
	var candidates := [{"index": 1, "position": Vector2(500, 100), "kind": "roam"},
		{"index": 2, "position": Vector2(120, 100), "kind": "nap", "can_wake": false},
		{"index": 3, "position": Vector2(300, 100), "kind": "nap", "can_wake": true},
		{"index": 4, "position": Vector2(9000, 100), "kind": "roam"}]
	_expect(Rules.pick_greeter(candidates, at) == 3, "Nearest wakeable companion not chosen")
	_expect(Rules.pick_greeter([candidates[1], candidates[3]], at) == -1, "Napper without waking art or far companion chosen")


func _complete_worker(world, id: String) -> Dictionary:
	var worker := {"dispatchId": id, "taskId": id + "_task", "agent": "codex", "workerState": "ready", "dispatchStatus": "dispatched", "outcome": "in_progress", "activity": "coding"}
	var run := {"id": id + "_run", "objective": "fixture", "derivedStatus": "running", "tasks": [{"id": id + "_task", "title": "fixture", "status": "dispatched"}], "workers": [worker]}
	world.agent_slots.on_orca_snapshot([run], "connected")
	var key := "orca:" + id
	_expect(world.orca_slots.has(key), "Worker not assigned: " + id)
	worker.workerState = "succeeded"
	worker.dispatchStatus = "completed"
	worker.outcome = "succeeded"
	world.agent_slots.on_orca_snapshot([run], "connected")
	world.registry.records[key].taskProgress.startedAt = _now() - 30.0 * MINUTE
	var index: int = world.orca_slots[key]
	world.agents[index].global_position = world.controllers[index].action_point.action_position
	world.agents[index]._arrive()
	return {"key": key, "index": index}


func _await_phase(world, phase: String, limit: int = 3600) -> bool:
	for _frame in range(limit):
		await physics_frame
		if world.cast.reward_greeting.get("phase", "") == phase:
			return true
	return false


# Direct calls reuse a released recipient (no record, so a short task): seed the roll under SHORT_TASK_CHANCE.
func _allow_next(cast) -> void:
	cast.reward_greeting_last_s = -INF
	for seed in range(1000):
		cast.reward_greeting_random.seed = seed
		if cast.reward_greeting_random.randf() < Rules.SHORT_TASK_CHANCE:
			cast.reward_greeting_random.seed = seed
			return


func _run() -> void:
	_rules()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	await _frames(8)
	var cast = world.cast

	# A strolling Live session welcomes a long completed Worker.
	var stroller := _session("stroller", 1.0)
	world.agent_slots.on_live_session(stroller.duplicate(true))
	var stroller_index: int = world.live_sessions[stroller.key]
	await _frames(4)
	_expect(cast.waiting_roam.has(stroller_index), "Stroller not roaming")
	world.social_effects[stroller_index].text = ""
	_expect(world.input_router.tap_actor_at(world.agents[stroller_index].global_position + Vector2(0, -48)), "Double-click tap on roaming character did not react")
	var stroller_cid := String(world.agents[stroller_index].behavior_profile.character_id)
	_expect(world.social_effects[stroller_index].text == String(cast.TAP_REACT_LINES.get(stroller_cid, "!")) and world.agents[stroller_index].reaction_kind.is_empty(), "Tap reaction line or state neutrality wrong")
	world.social_effects[stroller_index].text = ""
	var working := stroller.duplicate(true)
	working.eventSequence = sequence + 1
	sequence += 1
	working.state = "coding"
	working.currentActivity = "coding"
	working.lifecycle = "running"
	working.lastEvent = "tool_start"
	world.agent_slots.on_live_session(working)
	var finished_turn := working.duplicate(true)
	finished_turn.eventSequence = sequence + 1
	sequence += 1
	finished_turn.state = "idle"
	finished_turn.currentActivity = "completed"
	finished_turn.lifecycle = "completed"
	finished_turn.lastEvent = "turn_completed"
	world.agent_slots.on_live_session(finished_turn)
	_expect(world.social_effects[stroller_index].text == String(cast.TURN_DONE_LINES.get(stroller_cid, "!")) and world.agents[stroller_index].reaction_kind.is_empty() and cast.waiting_roam.has(stroller_index), "Turn-done moment missing or broke roaming")
	world.social_effects[stroller_index].text = ""
	cast.reward_greeting_last_s = -INF
	var done := _complete_worker(world, "greet_worker")
	for _frame in range(240):
		await physics_frame
		if not cast.reward_greeting.is_empty():
			break
	# Fixed protagonists may roam too; the nearest strolling companion is chosen.
	_expect(cast.reward_greeting.get("kind", "") == "roam", "No strolling companion was sent to greet: %s" % cast.reward_greeting)
	var greeter_index: int = cast.reward_greeting.get("index", stroller_index)
	var greeter_key: String = world.actor_keys[greeter_index]
	var record_before: Dictionary = world.registry.records.get(greeter_key, {}).duplicate(true)
	_expect(not cast.waiting_roam.has(greeter_index), "Greeter kept roaming")
	# Guard: a second completion while one greeting runs does not start another, and cooldown blocks a retry.
	_expect(not cast.try_reward_greeting(done.index, Vector2.ZERO), "A second greeting started during the first")
	var greeted: bool = await _await_phase(world, "greet")
	_expect(greeted, "Greeter never waved, phase: %s" % cast.reward_greeting.get("phase", "<ended>"))
	if greeted:
		_expect(world.agents[greeter_index].reaction_kind == "social_greet" and world.social_effects[greeter_index].text == String(cast.REWARD_GREET_LINES.get(String(world.agents[greeter_index].behavior_profile.character_id), cast.REWARD_GREET_DEFAULT)), "Wave marker/label missing or still tagged")
		# The staged mark moves out of the bubble into F2's shared staged section (greeter may have no key).
		_expect(world.debug_overlay.village_events.any(func(entry): return entry.event_id == "reward_greeting" and entry.status == "반김"), "F2 staged log lost the greeting")
		var meet_at: Vector2 = cast.reward_greeting.meet_at
		_expect(world.agents[greeter_index].global_position.distance_to(meet_at) < 120.0, "Greeter did not reach the carrier's home")
	for _frame in range(240):
		await physics_frame
		if cast.reward_greeting.is_empty():
			break
	_expect(cast.reward_greeting.is_empty() and cast.waiting_roam.has(greeter_index) and world.agents[greeter_index].reaction_kind != "social_greet", "Greeter did not go back to roaming")
	_expect(world.registry.records.get(greeter_key, {}) == record_before, "Greeting changed the greeter's real record")
	_expect(not cast.try_reward_greeting(done.index, Vector2(400, 400)), "Cooldown did not block the next greeting")

	# A real state change during a greeting hands the greeter back at once.
	_allow_next(cast)
	_expect(cast.try_reward_greeting(done.index, world.ZONE_INFO.hamlet.interactionPositions[0] + Vector2(0, -24)), "Direct greeting did not start")
	if not cast.reward_greeting.is_empty():
		cast.assign_agent_state(cast.reward_greeting.index, "coding")
		_expect(cast.reward_greeting.is_empty(), "Real activity did not end the greeting")

	# A napper wakes only when its character has waking_up art.
	var sleeper := _session("sleeper", 16.0)
	world.agent_slots.on_live_session(sleeper.duplicate(true))
	var sleeper_index: int = world.live_sessions[sleeper.key]
	for _frame in range(4800):
		await physics_frame
		if world.agents[sleeper_index].sleeping:
			break
	_expect(world.agents[sleeper_index].sleeping, "Long idle session did not nap")
	var actor = world.agents[sleeper_index]
	var clip: String = actor.clips.animation_for("waking_up", actor.facing) if actor.clips != null else ""
	var wakeable: bool = not clip.is_empty() and actor.sprite.sprite_frames.has_animation(clip)
	# The Worker's released slot may now be the sleeper's; greet on behalf of another slot.
	var recipient: int = (sleeper_index + 1) % world.agents.size()
	# Only the napper is a candidate: stop every stroll this frame.
	for roaming in cast.waiting_roam.keys():
		cast.stop_waiting_roam(roaming)
	_allow_next(cast)
	if not wakeable:
		# Probe only without art: a successful probe would wake the napper before the real attempt below.
		_expect(not cast.try_reward_greeting(recipient, actor.global_position), "Napper without waking_up art was woken")
		cast.end_reward_greeting(false)
	if not wakeable and actor.clips != null:
		# This napper's character has no waking_up clip; stand one in (existing idle_S frames) to drive the nap path.
		actor.clips.by_variant["waking_up"] = [{"id": "test", "required_props": [], "directions": {"S": "idle_S"}}]
		wakeable = actor.sprite.sprite_frames.has_animation("idle_S")
	for roaming in cast.waiting_roam.keys():
		cast.stop_waiting_roam(roaming)
	_allow_next(cast)
	var started: bool = cast.try_reward_greeting(recipient, world.ZONE_INFO.hamlet.interactionPositions[0] + Vector2(0, -24))
	_expect(started == wakeable, "Napper greeting %s but waking art %s" % [started, wakeable])
	if started:
		_expect(cast.reward_greeting.kind == "nap" and not actor.sleeping, "Napper did not wake")
		await _frames(30)
		_expect(not actor.sleeping, "tick_long_rest put the woken greeter back to sleep")
		cast.end_reward_greeting(true)
		_expect(not actor.route.is_empty(), "Woken greeter did not walk back home")
		for _frame in range(4800):
			await physics_frame
			if actor.sleeping:
				break
		_expect(actor.sleeping, "Greeter did not resume its nap at home")
	print("REWARD GREETING character=%s wakeable=%s" % [actor.behavior_profile.character_id if actor.behavior_profile != null else "?", wakeable])
	if failures == 0:
		print("REWARD GREETING PASS")
	quit(1 if failures > 0 else 0)
