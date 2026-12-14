extends "res://tests/test_idle_armor_requests_world.gd"

const Client := preload("res://scripts/idle_game/idle_local_qwen.gd")
const Rules := preload("res://scripts/rules/idle_qwen_rules.gd")
const Settings := preload("res://scripts/idle_game/idle_settings.gd")
const Profiles := preload("res://scripts/idle_game/idle_resident_habit_catalog.gd")


func _reply(client: RefCounted, seq: int, index: Variant, age := 0) -> Dictionary:
	client._inflight = {"id": "a", "seq": seq, "actions": ["rest", "friend"], "sent": Time.get_ticks_msec() - age}
	client._offers.a = seq
	client._receive({"seq": seq, "index": index})
	return client.take("a")


func _protocol() -> void:
	var client := Client.new()
	client._receive({"ready": true})
	_check(client.ready and client.available("a"), "worker becomes available only after warm-up")
	_check(_reply(client, 1, 1.0).action == "friend" and client.take("a").is_empty(), "one valid reply per decision")
	for index in [-1, 2, 0.3, "0", null, true]:
		_check(_reply(client, 2, index).is_empty(), "invalid reply must not select an action")
	_check(_reply(client, 3, 0, Client.RESPONSE_MS + 1).is_empty(), "late response discarded")
	client._inflight = {"id": "a", "seq": 4, "actions": ["rest", "friend"], "sent": Time.get_ticks_msec()}
	client._offers.a = 4
	client._receive({"seq": 3, "index": 1})
	_check(not client.available("b") and client.take("a").is_empty(), "wrong sequence ignored, no waiting on deadline")
	client._receive({"seq": 4, "index": 0})
	_check(client.take("a").is_empty() and client.available("b"), "late result cannot cross into next trip")
	client.stop()
	_check(not client.available("a"), "disabled client keeps rules in control")


func _choices(w: Node) -> void:
	var options: Array[String] = ["rest", "meadow_rest", "eat", "friend", "work", "explore_walk",
		"east_walk", "field_roam", "event_walk", "invented"]
	for i in w.resident_states.size():
		var state: Dictionary = w.resident_states[i].duplicate(true)
		state.action = "rest"
		state.recent = ["east_walk", "PRIVATE_TASK"]
		state.last_work_time = 98.0
		state.last_meal_at = 99.0
		state.last_companion = "PRIVATE_TASK"
		state.session = "PRIVATE_TASK"
		var items := Rules.shortlist(state, w.content.residents[i], options, "", 100.0, 30.0)
		_check(items.size() >= 2 and items.size() <= 5, "roster has bounded options")
		for item in items:
			_check(item in ["explore_walk", "field_roam", "event_walk"], "no repeated rest, arbitrary meal, blocked work or absent friend")
		state.last_meal_at = 0.0
		var personality: String = Profiles.profiles[state.id].personality
		for peer: String in Profiles.profiles:
			var social := Rules.shortlist(state, w.content.residents[i], options, peer, 100.0, 30.0)
			var allowed: bool = w.relationships.can_invite(state.id, peer, "friend")
			var pair: String = state.id + " and " + peer
			_check("eat" in social and ("friend" in social) == allowed, pair + " obey visit permissions")
			if not allowed:
				_check(Rules.prompt(state, ["friend", "eat"], "day", peer, 4, 100.0).is_empty(),
					pair + " cannot receive an ineligible invitation")
				continue
			var line := Rules.prompt(state, social, "day", peer, 4, 100.0)
			_check(line.contains(personality) and line.contains(peer + ", 4") and not line.contains("PRIVATE_TASK"),
				pair + " see only game context")
			var roles := {"walk": "walking companion", "study": "study partner", "training": "training partner"}
			for tag in roles:
				_check(line.contains(roles[tag]) == w.relationships.can_invite(state.id, peer, tag), pair + " " + tag)


func _prompts() -> void:
	var personalities := {}
	var styles := {}
	var outings := {}
	var options: Array[String] = ["right", "wait", "left"]
	var actions: Array[String] = ["eat", "rest", "explore_walk"]
	var state := {"action": "work", "recent": ["PRIVATE_TASK"], "session": "PRIVATE_TASK",
		"last_meal_at": 0.0, "last_rest_at": 160.0}
	for id: String in Profiles.profiles:
		var profile := Profiles.profiles[id]
		var peer := "kani" if id == "momonga" else "momonga"
		state.id = id
		var daily := Rules.prompt(state, actions, "day", "", 0, 160.0)
		_check(daily.begins_with("You are " + id + ".") and daily.contains(profile.outing_style)
			and not daily.contains(profile.traffic_style), id + " gets the correct instructions for an outing")
		outings[profile.outing_style] = true
		var traffic := Rules.traffic_prompt(id, peer, true, 3, options)
		_check(daily.contains(profile.personality) and daily.contains("Hunger 100%. Fatigue 0%.")
			and not daily.contains("PRIVATE_TASK"), id + " chooses from personal interests and current needs")
		_check(traffic.contains(profile.personality) and traffic.contains(profile.traffic_style)
			and traffic.contains(peer + " is walking") and traffic.contains("Nearby residents: 3"),
			id + " sees their own passing preference and the current encounter")
		_check(traffic.ends_with("A. Step to your right.\nB. Pause briefly to let the other resident pass.\nC. Step to your left."),
			id + " receives choices in submitted order")
		personalities[profile.personality] = true
		styles[profile.traffic_style] = true
	_check(Rules.prompt(state, ["friend", "rest"], "day", "PRIVATE_TASK", 0, 160.0).is_empty(),
		"only village companions can be included in outings")
	_check(personalities.size() == 8 and styles.size() == 8 and outings.size() == 8, "each resident has individual daily and passing prompts")
	var single_side := Rules.traffic_prompt("kani", "momonga", false, 1, ["wait", "left"])
	_check(single_side.contains("momonga is standing still") and single_side.contains("walking companion")
		and single_side.ends_with("B. Step to your left.") and not single_side.contains("Step to your right."),
		"the unavailable side is omitted without shifting the choice index")
	_check(Rules.traffic_prompt("PRIVATE_TASK", "kani", true, 2, options).is_empty()
		and Rules.traffic_prompt("kani", "PRIVATE_TASK", true, 2, options).is_empty()
		and Rules.traffic_prompt("kani", "momonga", true, 2, ["left", "PRIVATE_TASK"]).is_empty(),
		"unrecognized identifiers and arbitrary text cannot enter a passing prompt")
	_check(Rules.traffic_prompt("kani", "momonga", true, 2, ["left", "left"]).is_empty()
		and Rules.traffic_prompt("kani", "momonga", true, 2, ["wait"]).is_empty(),
		"one-way and duplicate choices require no inference")


func _guards(w: Node) -> void:
	var state: Dictionary = w.resident_states[0]
	state.phase = "act"
	state.recent = ["home"]
	w.materials = 10
	var sky := {"period": "day", "raining": false}
	var offer := {"context": w._routine_context(0, sky, state.visits), "action": "explore_walk", "partner": ""}
	var choices: Array[String] = ["rest", "explore_walk", "friend"]
	var choose := func() -> String: return w._suggested_routine(0, offer, "rest", choices, sky, {}, {})
	_check(choose.call() == "explore_walk", "valid choice replaces an ordinary routine")
	_check(w._suggested_routine(0, offer, "rest", choices, sky, {"explore_walk": 1}, {}) == "rest", "no reversing the route")
	_check(w._suggested_routine(0, offer, "rest", choices, sky, {}, {"explore_walk": 1.4}) == "rest", "no crowding")
	offer.action = "friend"
	_check(choose.call() == "rest", "no substitute invitation when a friend leaves")
	offer.action = "explore_walk"
	w.live_requests[0] = {}
	_check(choose.call() == "rest", "live work preempts suggestion")
	w.live_requests.erase(0)
	w.place_visit_requests[state.id] = "bookshop_visit"
	_check(choose.call() == "rest", "player request preempts suggestion")
	w.place_visit_requests.clear()
	sky.raining = true
	_check(choose.call() == "rest", "new rain invalidates outing")
	sky.raining = false
	state.last_meal_at = w.game_seconds - 500.0
	_check(choose.call() == "rest", "urgent meal bypasses free choice")
	state.last_meal_at = w.game_seconds
	state.visits += 1
	_check(choose.call() == "rest", "old visit invalidates recommendation")
	state.visits -= 1
	choices.erase("explore_walk")
	_check(choose.call() == "rest" and w.resident_qwen.accepted == 1, "goal still available at departure")


func _run() -> void:
	OS.set_environment("CHIIKAWA_RESIDENT_QWEN", "0")
	_protocol()
	_prompts()
	var w := _spawn()
	_choices(w)
	_guards(w)
	w.settings_qwen.button_pressed = true
	w.settings_qwen.button_pressed = false
	_check(not Settings.load_settings(w.settings_path).resident_qwen, "opt-out persists across restarts")
	w.resident_qwen.traffic_accepted = 3
	w._refresh_qwen_status()
	_check(w.settings_qwen.tooltip_text.contains("3회"), "shows the number of applied passing decisions")
	_dispose(w)
	print("IDLE RESIDENT QWEN %s (%d checks)" % ["PASS" if failures == 0 else "FAIL", checks])
	quit(0 if failures == 0 else 1)
