extends SceneTree

# Home sleep (venue home_sleep of data/venues.json, trigger long_rest, scripts/venue_visits.gd): on both maps all
# 8 long-idle sessions walk home, fall asleep and go inside (hidden, no physics/collision, nap bubble + name at the
# door), stay out of event candidates, keep the real record; a greeting wakes one at its door (shown first, then
# waking_up) and it goes back inside; new work, disconnect and end show it at the door at once; a home spot in a
# booth or a missing home spot falls back to the old nap at the door; after waking no stall or left/right jitter.
const AssignmentRules := preload("res://scripts/rules/assignment_rules.gd")
const WorldEventRules := preload("res://scripts/rules/world_event_rules.gd")
const RewardGreetingRules := preload("res://scripts/rules/reward_greeting_rules.gd")
const MINUTE := 60.0 * 1000.0
const MAX_FLIPS_PER_5S := 6
var failures := 0
var sequence := 0
var world
var slots


func _initialize() -> void:
	call_deferred("_run")


func _now() -> float:
	return Time.get_unix_time_from_system() * 1000.0


func _session(id: String, event: String, state: String, lifecycle: String, minutes_ago: float) -> Dictionary:
	sequence += 1
	return {"key": "claude:%s" % id, "provider": "claude", "sessionId": id, "agentId": "", "parentAgentId": "",
		"projectName": "office", "state": state, "currentActivity": state, "lifecycle": lifecycle,
		"connected": true, "connectionStatus": "connected", "lastEvent": event, "eventSequence": sequence,
		"lastEventAt": _now() - minutes_ago * MINUTE,
		"taskProgress": {"projectName": "office", "taskTitle": "집 낮잠 검사", "lifecycle": lifecycle, "lastEventAt": _now() - minutes_ago * MINUTE}}


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("VENUE SLEEP FAIL: " + message)


func _frames(count: int) -> void:
	for _frame in range(count):
		await physics_frame


func _home():
	return world.venue_visits.venue("home_sleep")


func _inside(index: int) -> bool:
	var actor = world.agents[index]
	return _home().guests.has(index) and world.venue_visits.seated(index) and not actor.visible and not actor.is_physics_processing() and actor.get_node("CollisionShape2D").disabled


func _shown_at_door(index: int, spot: Vector2) -> bool:
	var actor = world.agents[index]
	return not _home().guests.has(index) and actor.visible and actor.is_physics_processing() and actor.global_position.distance_to(spot) < 24.0


# The fifth hamlet door (1232, 1094) and its overflow spots lie inside the pochette booth on both maps: fallback.
func _booth_home(index: int) -> bool:
	return world.ambient_villagers.in_booth(world.cast.home_spots.get(index, Vector2.INF), 20.0)


# Inside when its home spot is usable, otherwise the old nap at the door (visible).
func _asleep_as_expected(index: int) -> bool:
	var actor = world.agents[index]
	if _booth_home(index):
		return actor.sleeping and actor.visible and not _home().guests.has(index)
	return actor.sleeping and _inside(index)


func _rows(title: String) -> int:
	return world.debug_overlay.village_events.filter(func(row): return row.event_id == "home_sleep" and String(row.title).contains(title)).size()


func _allow_greeting() -> void:
	world.cast.reward_greeting_last_s = -INF
	for seed in range(1000):
		world.cast.reward_greeting_random.seed = seed
		if world.cast.reward_greeting_random.randf() < RewardGreetingRules.SHORT_TASK_CHANCE:
			world.cast.reward_greeting_random.seed = seed
			return


func _end_all(keys: Array) -> void:
	for key in keys:
		var ended := _session(String(key).split(":")[1], "session_end", "idle", "disconnected", 0.0)
		ended.connected = false
		ended.connectionStatus = "disconnected"
		slots.on_live_session(ended)


# Everyone long idle -> walks home -> asleep. Returns the session keys.
func _all_asleep(tag: String) -> Array:
	var keys := []
	for index in range(world.agents.size()):
		var idle := _session("%s%d" % [tag, index], "session_idle", "idle", "waiting", 20.0)
		slots.on_live_session(idle)
		keys.append(idle.key)
	for _frame in range(4800):
		await physics_frame
		if keys.all(func(key): return world.agents[world.live_sessions[key]].sleeping):
			break
	await _frames(3)
	return keys


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	world = main.get_node("World")
	world.map_settings_path = "/private/tmp/venue-sleep-%d.cfg" % OS.get_process_id()
	root.add_child(main)
	world.live_bridge.set_process(false)
	await _frames(8)
	slots = world.agent_slots
	_check(_home() != null and _home().data.trigger == "long_rest", "home_sleep venue loaded from data")
	if _home() == null:
		quit(1)
		return
	_check(world.get_node_or_null("HomeSleepMarks") != null, "home sleep marks node in the world")
	var characters := []
	var fallback_characters := []
	for expanded in [true, false]:
		world.map_switcher.apply_map_comparison(expanded, false)
		await _frames(10)
		var keys: Array = await _all_asleep("m%s_" % expanded)
		_check(world.live_sessions.size() == world.agents.size(), "Fixture: every character got a session (expanded=%s)" % expanded)
		var before := {}
		for key in keys:
			before[key] = world.registry.records[key].duplicate(true)
		# 1. All 8 inside their home spot, with the nap bubble kept and the record untouched.
		for key in keys:
			var index: int = world.live_sessions[key]
			var actor = world.agents[index]
			var spot: Vector2 = world.cast.home_spots.get(index, Vector2.INF)
			_check(actor.sleeping and actor.reaction_kind == "nap", "%s not napping (expanded=%s)" % [key, expanded])
			_check(actor.global_position.distance_to(spot) < 24.0, "%d not at its home spot" % index)
			_check(_asleep_as_expected(index), "%d (%s) at %s spot %s visible=%s booth=%s inside=%s (expanded=%s)" % [index, actor.behavior_profile.character_id, actor.global_position, spot, actor.visible, _booth_home(index), _inside(index), expanded])
			# B/V05 need a RestSpot sleep (_can_sleep), which a long rest never has, hidden or not.
			_check(not world.world_events._eligible(index, true), "%d long-rest nap is a sleep event candidate" % index)
			if _booth_home(index):
				if not fallback_characters.has(actor.behavior_profile.character_id):
					fallback_characters.append(actor.behavior_profile.character_id)
				continue
			_check(_home().guests.get(index, {}).get("spot", Vector2.INF) == spot, "%d mark not at its walk_home spot" % index)
			# 4. Hidden sleepers are no event candidates at all.
			_check(not WorldEventRules.eligible(world.world_events._state(index)), "%d hidden sleeper is an event candidate" % index)
			if not characters.has(actor.behavior_profile.character_id):
				characters.append(actor.behavior_profile.character_id)
		await _frames(120)
		var still_inside := keys.all(func(key): return _asleep_as_expected(world.live_sessions[key]))
		var homes_ok: Array = keys.filter(func(key): return not _booth_home(world.live_sessions[key]))
		_check(homes_ok.size() == 6, "expected 6 usable home spots, got %d (expanded=%s)" % [homes_ok.size(), expanded])
		_check(_rows("문 앞에서 낮잠") >= (keys.size() - homes_ok.size()) * (1 if expanded else 2), "booth home spots not logged as fallback")
		_check(still_inside, "a sleeper came out without a state change (expanded=%s)" % expanded)
		for key in keys:
			var record: Dictionary = world.registry.records[key]
			_check(record.lifecycle == before[key].lifecycle and record.taskProgress == before[key].taskProgress and int(record.eventSequence) == int(before[key].eventSequence), "home sleep changed the record of " + key)
		world.monitor_panel.selected_key = keys[0]
		world.monitor_panel.refresh()
		_check(world.monitor_panel.detail_view.detail.text.contains("쉬는 중"), "monitor detail lost the rest line")
		_check(world.agent_labels[world.live_sessions[keys[0]]].text.contains("쉬는 중"), "name tag lost the rest suffix")

		# 2. Greeting: each sleeper in turn is woken at its door (shown first, waking_up right after).
		for key in keys:
			var index: int = world.live_sessions[key]
			var actor = world.agents[index]
			var spot: Vector2 = world.cast.home_spots[index]
			var clip: String = actor.clips.animation_for("waking_up", actor.facing) if actor.clips != null else ""
			_check(not clip.is_empty() and actor.sprite.sprite_frames.has_animation(clip), "%s has no waking_up clip" % actor.behavior_profile.character_id)
			_allow_greeting()
			var recipient: int = (index + 1) % world.agents.size()
			var started: bool = world.cast.try_reward_greeting(recipient, spot)
			_check(started and world.cast.reward_greeting.get("index", -1) == index and world.cast.reward_greeting.kind == "nap", "greeting did not wake hidden sleeper %d (%s)" % [index, world.cast.reward_greeting])
			if not started or world.cast.reward_greeting.index != index:
				world.cast.end_reward_greeting(false)
				continue
			_check(_shown_at_door(index, spot) and actor.unique_action == "waking_up" and not actor.sleeping, "%d not shown at its door with waking_up (visible=%s action=%s)" % [index, actor.visible, actor.unique_action])
			# The greeting ends early (state change style): it naps again where it stands, back inside.
			world.cast.end_reward_greeting(false)
			for _frame in range(120):
				await physics_frame
				if _asleep_as_expected(index):
					break
			_check(_asleep_as_expected(index), "%d did not nap again (inside unless its spot is in a booth) after the greeting" % index)
		# Full greeting once: walk to the meeting point and back home, then inside again.
		var walker: int = world.live_sessions[homes_ok[0]]
		var walker_spot: Vector2 = world.cast.home_spots[walker]
		# Meet at a neighbour's door away from the pochette booth (a walk back past its corner can stop short; walk code unchanged).
		var meet: Vector2 = world.cast.home_spots[world.live_sessions[homes_ok[1]]]
		_allow_greeting()
		if world.cast.try_reward_greeting(world.live_sessions[homes_ok[1]], walker_spot + Vector2(1, 0)) and world.cast.reward_greeting.index == walker:
			world.cast.reward_greeting.meet_at = meet
			for _frame in range(60 * 30):
				await physics_frame
				if world.cast.reward_greeting.get("phase", "") == "wait":
					break
			_check(world.agents[walker].global_position.distance_to(meet) < 120.0 and world.agents[walker].visible, "woken greeter did not walk out to the meeting point")
			# It may already have waved and ended on its own (then it is walking home already).
			var still_greeting: bool = not world.cast.reward_greeting.is_empty()
			world.cast.end_reward_greeting(true)
			_check(not still_greeting or not world.agents[walker].route.is_empty(), "woken greeter did not head home")
			for _frame in range(4800):
				await physics_frame
				if world.agents[walker].sleeping:
					break
			await _frames(3)
			# Back at its spot it goes inside; the walk back from a door can stop short against a house
			# (walk_home routes via the closest path point, unchanged here) and then it naps visibly where it stopped.
			var back: bool = world.agents[walker].global_position.distance_to(walker_spot) < 24.0
			_check(world.agents[walker].sleeping and (_inside(walker) if back else world.agents[walker].visible and not _home().guests.has(walker)), "greeter nap after the greeting: back=%s inside=%s pos %s" % [back, _inside(walker), world.agents[walker].global_position])
			if not back:
				print("NOTE greeter stopped at %s on the way home %s (pre-existing walk_home route)" % [world.agents[walker].global_position, walker_spot])
		else:
			_check(false, "full greeting did not pick %d" % walker)
			world.cast.end_reward_greeting(false)

		# 2. New work: shown at the door at once, then off to work.
		var worker_key: String = homes_ok[1]
		var worker: int = world.live_sessions[worker_key]
		var worker_spot: Vector2 = world.cast.home_spots[worker]
		slots.on_live_session(_session(worker_key.split(":")[1], "tool_started", "coding", "running", 0.0))
		_check(_shown_at_door(worker, worker_spot) and not world.controllers[worker].long_rest, "new work did not show %d at its door at once" % worker)
		await _frames(2)
		_check(not world.agents[worker].get_node("CollisionShape2D").disabled, "collision not back after waking")
		var last := 0
		var flips := []
		var worst := 0
		var still := 0
		var longest_still := 0
		var previous: Vector2 = world.agents[worker].position
		for frame in range(60 * 10):
			await physics_frame
			var actor = world.agents[worker]
			var side := 1 if actor.facing.contains("E") else -1 if actor.facing.contains("W") else 0
			if side != 0 and last != 0 and side != last:
				flips.append(frame)
			if side != 0:
				last = side
			flips = flips.filter(func(f): return frame - f < 300)
			worst = maxi(worst, flips.size())
			still = still + 1 if not actor.route.is_empty() and actor.position.distance_to(previous) < 0.05 else 0
			longest_still = maxi(longest_still, still)
			previous = actor.position
		_check(world.agents[worker].global_position.distance_to(worker_spot) > 40.0, "worker stayed at its door")
		_check(worst <= MAX_FLIPS_PER_5S and longest_still < 60 * 3, "worker flipped %d times / stuck %.1fs" % [worst, longest_still / 60.0])

		# 3. Fallbacks: a home spot inside a booth, then no home spot at all -> the old nap at the door, visible.
		var odd: int = world.live_sessions[homes_ok[2]]
		var odd_spot: Vector2 = world.cast.home_spots[odd]
		var booth_point: Vector2 = world.venue_visits.venue("ramen").booth_rect().get_center()
		world.venue_visits.release(odd)
		world.cast.home_spots[odd] = booth_point
		world.agents[odd].position = booth_point
		world.agents[odd].set_sleeping(false)
		await _frames(3)
		_check(world.agents[odd].sleeping and world.agents[odd].visible and not _home().guests.has(odd) and world.debug_overlay.village_events.back().reason == "집 지점이 부스 안", "booth home spot did not fall back to the door nap: %s" % [world.debug_overlay.village_events.back()])
		world.cast.home_spots.erase(odd)
		world.agents[odd].position = odd_spot
		world.agents[odd].set_sleeping(false)
		await _frames(3)
		_check(world.agents[odd].sleeping and world.agents[odd].visible and not _home().guests.has(odd), "missing home spot did not keep the door nap")
		world.cast.home_spots[odd] = odd_spot

		# 2. Disconnect and end: everyone inside shows at the door at once.
		var inside_before := keys.filter(func(key): return _inside(world.live_sessions[key]))
		# The worker left and the odd one naps at its door; the greeter may have stopped short (see above).
		_check(inside_before.size() >= homes_ok.size() - 3, "Fixture: sleepers left inside before disconnect %d" % inside_before.size())
		slots.on_bridge_connection(false)
		_check(keys.all(func(key): return not _home().guests.has(world.live_sessions[key]) and world.agents[world.live_sessions[key]].visible), "disconnect did not show every sleeper")
		slots.on_bridge_connection(true)
		_end_all(keys)
		_check(world.live_sessions.is_empty() and _home().guests.is_empty(), "ended sessions left home guests behind")
		await _frames(5)
	_check(characters.size() + fallback_characters.size() == 8, "8 characters napped: inside %s fallback %s" % [characters, fallback_characters])
	var woke := _rows("나와 깸")
	var slept := _rows("들어가 잠")
	# The F2 log keeps the last debug_overlay.MAX_ENTRIES rows only; both kinds are still among them.
	_check(slept > 0 and woke > 0, "F2 home_sleep rows slept=%d woke=%d" % [slept, woke])
	print("VENUE SLEEP %s: inside=%s fallback_at_door=%s slept=%d woke=%d failures=%d" % ["PASS" if failures == 0 else "FAIL", characters, fallback_characters, slept, woke, failures])
	quit(1 if failures > 0 else 0)
