extends Node

# Decides which real agent drives which character: Live provider sessions and Orca Workers are
# matched to cast slots, released back to Mock, or identified as temporary residents
# (parentDispatchId / parentAgentId) and handed to resident_manager. Also derives the Worker
# lifecycle from Orca snapshots, starts Run social scenes and reacts to Bridge connection changes.
# `live_sessions`/`orca_slots`/`orca_runs`/`orca_connection` stay on the world because camera,
# social, resident, mock-demo and place modules read them.
const AssignmentRules := preload("res://scripts/rules/assignment_rules.gd")
const SessionRules := preload("res://scripts/rules/slot_session_rules.gd")
const BRIDGE_DISCONNECTED_STATUS := "브리지 연결 끊김 · Mock 조작은 계속 가능합니다."
const ROLE_PREFERENCES_PATH := "res://data/character_role_preferences.json"
var world: Node2D
var live_records := {}
var orca_workers := {}
var orca_completion_elapsed := {}
# Ended Live sessions finishing their reward before the character becomes a free villager.
var live_closing_elapsed := {}
var reward_return_targets := {}
var role_preferences := {}
var status_before_bridge_disconnect := ""
# Open Live sessions idle past AssignmentRules.LONG_REST_MS walk home and nap inside, every long rest.
# Game-only staging: nothing here touches registry lifecycle, task progress or restoration credit.
var long_resting := {}
# Long rests that already used their one extra walk home (after a give-up, event or greeting); cleared by exit_long_rest.
var long_rest_walked := {}
# Main sessions shown as delegating: key -> active child count (AssignmentRules.active_children).
var delegating := {}


func available_cast_index(agent_type: String = "") -> int:
	if role_preferences.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(ROLE_PREFERENCES_PATH))
		role_preferences = parsed if parsed is Dictionary else {}
	var cast_ids := []
	var available := []
	for index in range(mini(world.CHARACTER_CAST.size(), world.agents.size())):
		cast_ids.append(String(world.CHARACTER_CAST[index].profile.character_id))
		available.append(cast_index_available(index))
	return AssignmentRules.pick_index(cast_ids, available, AssignmentRules.preferred_characters(agent_type, role_preferences), role_preferences.get("appearance_order", []))


# Name label from the slot's current record: free villager, or project/task of the assigned session.
func refresh_label(index: int, suffix: String = "") -> void:
	# Project before the state suffix so a clipped tag still says which session it is.
	world.agent_labels[index].text = AssignmentRules.label(String(world.agents[index].behavior_profile.display_name), world.registry.records.get(world.actor_keys[index], {})) + suffix


func cast_index_available(index: int) -> bool:
	if world.live_sessions.values().has(index) or world.orca_slots.values().has(index):
		return false
	var walk = world.CHARACTER_CAST[index].get("walk")
	var actor_walk = world.agents[index].sprite.sprite_frames
	return walk is SpriteFrames and actor_walk is SpriteFrames and walk.has_animation("walk_S") and walk.get_frame_count("walk_S") > 0 and walk.get_frame_texture("walk_S", 0) != null and actor_walk.has_animation("walk_S") and actor_walk.get_frame_count("walk_S") > 0


func make_room_for_main() -> int:
	var holders := []
	var holder_keys := []
	for index in range(mini(world.CHARACTER_CAST.size(), world.agents.size())):
		holders.append("")
		holder_keys.append("")
	for slots in [world.orca_slots, world.live_sessions]:
		for key in slots:
			var index: int = slots[key]
			if index >= holders.size():
				continue
			var record: Dictionary = world.registry.records.get(key, {})
			holder_keys[index] = key
			holders[index] = "main"
			if not String(record.get("parentAgentId", "")).is_empty():
				var role_type = record.get("agentType", "")
				var preferred := AssignmentRules.preferred_characters(role_type if typeof(role_type) == TYPE_STRING else "", role_preferences)
				holders[index] = "sub_preferred" if preferred.has(String(world.CHARACTER_CAST[index].profile.character_id)) else "sub"
	var cast_ids := []
	for character in world.CHARACTER_CAST:
		cast_ids.append(String(character.profile.character_id))
	var victim := AssignmentRules.yield_index(holders, cast_ids, role_preferences.get("appearance_order", []))
	if victim < 0:
		return -1
	var key: String = holder_keys[victim]
	var position: Vector2 = world.agents[victim].position
	if world.orca_slots.has(key):
		release_orca_slot(key)
	else:
		release_live_session(key)
	world.registry.records[key]["worldRole"] = "resident"
	world.resident_manager.update_orca_resident(key, String(world.registry.records[key].get("lifecycle", "running")), String(world.registry.records[key].get("currentActivity", "unknown")))
	preserve_resident_position(key, position)
	return victim


func preserve_resident_position(key: String, position: Vector2) -> void:
	if not world.resident_manager.orca_residents.has(key):
		return
	var resident = world.resident_manager.orca_residents[key]
	resident.position = position
	var route: PackedVector2Array = world.resident_manager.resident_passage(position, false)
	if not route.is_empty():
		resident.passage_route = route
		resident.passage_phase = "arriving"


func tick_orca_completion(delta: float) -> void:
	for key in orca_completion_elapsed.keys():
		if not world.orca_slots.has(key):
			orca_completion_elapsed.erase(key)
			continue
		var index: int = world.orca_slots[key]
		var terminal_status: String = world.registry.status(key)
		if terminal_status == "completed":
			orca_completion_elapsed[key] += delta
			if _reward_return_finished(key, index) or orca_completion_elapsed[key] >= 35.0:
				release_orca_slot(key)
		elif terminal_status in ["failed", "interrupted"]:
			orca_completion_elapsed[key] += delta
			if orca_completion_elapsed[key] >= 2.5:
				release_orca_slot(key)
	for key in live_closing_elapsed.keys():
		if not world.live_sessions.has(key):
			live_closing_elapsed.erase(key)
			continue
		var live_index: int = world.live_sessions[key]
		live_closing_elapsed[key] += delta
		if _reward_return_finished(key, live_index) or live_closing_elapsed[key] >= 35.0:
			release_live_session(key)


func tick_long_rest() -> void:
	var now := Time.get_unix_time_from_system() * 1000.0
	for key in world.live_sessions.keys():
		if not live_closing_elapsed.has(key) and AssignmentRules.stale_completed(world.registry.records.get(key, {}), now) and _active_children(key) == 0:
			release_live_session(key)
	for key in world.live_sessions:
		var index: int = world.live_sessions[key]
		var actor = world.agents[index]
		# A napper woken to welcome a reward stays awake until cast_director ends the greeting.
		if world.cast.reward_greeting.get("index", -1) == index:
			continue
		if long_resting.has(key):
			if actor.route.is_empty():
				if not actor.sleeping:
					if not long_rest_walked.has(key) and _away_from_home(index):
						long_rest_walked[key] = true
						world.cast.walk_home(index)
						continue
					actor.set_sleeping(true)
					# At its home spot it goes inside (venue home_sleep); a second failed walk naps where it stopped (F2 폴백).
					world.venue_visits.sleep_at_home(index)
				if actor.reaction_kind != "nap":
					actor.show_reaction("nap")
			continue
		if live_closing_elapsed.has(key) or not AssignmentRules.long_rest(world.registry.records.get(key, {}), now) or _active_children(key) > 0:
			continue
		# A running village event or guest visit keeps the actor; retry on a later frame.
		if (world.world_events != null and world.world_events.has_actor(actor)) or world.guest_visitors.momonga_encounter.get("index", -1) == index:
			continue
		long_resting[key] = true
		world.riverside.cancel_key(key)
		world.district_rest.cancel_key(key)
		world.cast.stop_waiting_roam(index)
		world.controllers[index].clear_assignment()
		world.controllers[index].long_rest = true
		# Every long rest walks home, unless it already stands at its home spot.
		if _away_from_home(index):
			world.cast.walk_home(index)
		world.agent_labels[index].self_modulate.a = 0.5
		refresh_label(index, " · 쉬는 중")


# Any real change (new event, disconnect, end) ends the nap before the normal handling runs.
func exit_long_rest(key: String) -> void:
	if not long_resting.has(key):
		return
	long_resting.erase(key)
	long_rest_walked.erase(key)
	if not world.live_sessions.has(key):
		return
	var index: int = world.live_sessions[key]
	world.controllers[index].long_rest = false
	world.venue_visits.release(index) # back out at the door before the normal handling moves it
	if world.agents[index].reaction_kind == "nap":
		world.agents[index].clear_reaction()
	world.agent_labels[index].self_modulate.a = 1.0


# Farther than venue home_sleep's ARRIVE_DISTANCE (24px) from its walk_home spot, or no spot yet.
func _away_from_home(index: int) -> bool:
	return world.agents[index].global_position.distance_to(world.cast.home_spots.get(index, Vector2.INF)) > 24.0


func _reward_return_finished(key: String, index: int) -> bool:
	if not reward_return_targets.has(key):
		var point = world.controllers[index].action_point
		if point != null and point.animation_state == "reward_picked":
			reward_return_targets[key] = world.cast.start_reward_return(index)
			world.cast.try_reward_greeting(index, reward_return_targets[key])
		return false
	var destination: Vector2 = reward_return_targets[key]
	return destination != Vector2.INF and world.agents[index].route.is_empty() and world.agents[index].global_position.distance_to(destination) < 20.0


func on_orca_history(history: Dictionary) -> void:
	world.monitor_panel.set_orca_history(history)


func on_orca_snapshot(runs: Array, connection: String, live_input: bool = false) -> void:
	if connection != "connected":
		world.restoration.observed.clear()
		world.riverside.cancel()
		world.district_rest.cancel()
	world.orca_connection = connection
	if connection != "connected":
		world.guest_visitors.end_momonga_encounter()
		world.resident_manager.end_resident_greeting()
		world.social_director.end_social()
		for key in orca_workers:
			world.registry.mark_disconnected(key)
		for key in world.orca_slots:
			var index: int = world.orca_slots[key]
			world.cast.stop_waiting_roam(index)
			world.controllers[index].clear_assignment()
			refresh_label(index)
		for key in world.resident_manager.orca_residents:
			if orca_workers.has(key):
				_pause_disconnected_resident(key)
		world.monitor_panel.set_orca_runs(world.orca_runs, connection)
		world.overview.refresh_monitor()
		return
	world.orca_runs = runs
	if live_input != world.restoration_fixture_mode:
		world.restoration.retain_present(runs)
	for run in runs:
		if typeof(run) != TYPE_DICTIONARY:
			continue
		var task_titles := SessionRules.task_titles(run)
		var run_worker_ids := SessionRules.worker_ids(run.get("workers", []))
		for worker in SessionRules.ordered_workers(run.get("workers", []), run_worker_ids):
			var dispatch_id := String(worker.get("dispatchId", ""))
			if dispatch_id.is_empty():
				continue
			var key := "orca:" + dispatch_id
			var previous: Dictionary = world.registry.records.get(key, {})
			var view := SessionRules.orca_worker_session(worker, run, previous, key, world.orca_slots.has(key), world.STATE_ZONES, task_titles, run_worker_ids)
			if view.is_empty():
				continue
			var session: Dictionary = view.session
			var lifecycle: String = session.lifecycle
			var activity: String = session.currentActivity
			var needs_user: bool = view.needs_user
			var changed: bool = view.changed
			var confirmed_child: bool = not String(session.parentAgentId).is_empty()
			world.registry.upsert_live(session)
			if changed and world.live_mode == 0 and live_input != world.restoration_fixture_mode:
				world.restoration.observe(worker)
				world.district_rest.rest_point.visible = world.restoration.is_open()
				world.district_rest.queue_redraw()
			if world.riverside.owns(key) and not world.riverside.eligible(key):
				world.riverside.cancel_key(key)
			if world.district_rest.owns(key) and not world.district_rest.eligible(key):
				world.district_rest.cancel_key(key)
			if key in [world.resident_manager.resident_greeting.get("child", ""), world.resident_manager.resident_greeting.get("parent", "")] and not world.resident_manager.resident_greeting_neutral(key):
				world.resident_manager.end_resident_greeting()
			if view.waiting:
				world.registry.records[key]["taskProgress"]["blockedReason"] = "Orca 조치 필요: " + str(worker.get("attentionCategories", []))
			orca_workers[key] = worker
			if world.live_mode == 1:
				continue
			if confirmed_child:
				if not world.orca_slots.has(key) and lifecycle == "running":
					var role_type = worker.get("agentType", worker.get("role", ""))
					var child_index := available_cast_index(role_type if typeof(role_type) == TYPE_STRING else "")
					if child_index >= 0:
						world.registry.records[key]["worldRole"] = "cast_child"
						if world.resident_manager.orca_residents.has(key):
							world.resident_manager.remove_resident(key)
						assign_orca_slot(key, child_index, activity)
						continue
				if not world.orca_slots.has(key):
					world.registry.records[key]["worldRole"] = "resident"
					world.resident_manager.update_orca_resident(key, lifecycle, activity)
					continue
			if world.orca_slots.has(key):
				var index: int = world.orca_slots[key]
				refresh_label(index)
				if lifecycle == "completed" and previous.get("lifecycle") != "completed":
					world.social_director.social_success_pending[String(run.get("id", ""))] = true
					if world.social_director.social_scene.get("run_id", "") == String(run.get("id", "")):
						world.social_director.social_scene.success = true
				if lifecycle == "completed" and previous.get("lifecycle") != "completed":
					orca_completion_elapsed[key] = 0.0
					world.cast.assign_agent_state(index, "completed")
				elif lifecycle in ["failed", "interrupted"]:
					if previous.get("lifecycle") != lifecycle:
						orca_completion_elapsed[key] = 0.0
						world.cast.stop_waiting_roam(index)
						world.controllers[index].clear_assignment()
						if lifecycle == "failed":
							world.controllers[index].play_alert()
				elif lifecycle == "waiting":
					# A confirmed question/approval/input wait goes to the request board; a plain block rests.
					var wait_state := "waiting_approval" if needs_user else "idle"
					if world.controllers[index].zone_name != world.STATE_ZONES[wait_state]:
						world.controllers[index].clear_assignment()
					if wait_state == "idle":
						world.cast.start_waiting_roam(index)
					else:
						world.cast.assign_agent_state(index, wait_state)
				elif lifecycle == "running" and activity in ["unknown", "idle"]:
					if not world.cast.waiting_roam.has(index):
						world.cast.start_waiting_roam(index)
				elif lifecycle == "running" and world.controllers[index].agent_activity != (activity if activity != "unknown" else "idle"):
					world.cast.assign_agent_state(index, activity if activity != "unknown" else "idle")
				elif lifecycle == "running" and activity in ["unknown", "idle", "waiting_approval"] and world.controllers[index].zone_name != world.STATE_ZONES["idle" if activity == "unknown" else activity]:
					world.controllers[index].clear_assignment()
					world.cast.assign_agent_state(index, "idle" if activity == "unknown" else activity)
				continue
			if lifecycle != "running":
				continue
			var index := available_cast_index()
			if index < 0:
				index = make_room_for_main()
			if index < 0:
				continue
			assign_orca_slot(key, index, activity)
	# Run membership proves only the social group, never a Provider session or activity.
	if world.social_director.social_scene.is_empty() and world.social_director.social_cooldown <= 0.0:
		for run in runs:
			var run_id := String(run.get("id", ""))
			if run_id.is_empty() or world.social_director.social_seen_runs.has(run_id):
				continue
			var idle_indices := []
			for key in world.orca_slots:
				var index: int = world.orca_slots[key]
				if world.registry.records.get(key, {}).get("runId", "") == run_id and world.social_director.social_available(index):
					idle_indices.append(index)
			if idle_indices.size() >= 2:
				world.social_director.social_seen_runs[run_id] = true
				world.social_director.start_social(idle_indices.slice(0, 3), run_id)
				break
	world.resident_manager.tick_resident_greeting(0.0, false)
	world.monitor_panel.set_orca_runs(world.orca_runs, connection)
	refresh_live_list()
	world.overview.refresh_monitor()
	world.camera_director.update_companion_indicators()


# Hands the character at index from its previous holder (Mock or nobody) to key in slots (orca_slots/live_sessions).
func _claim_slot(slots: Dictionary, key: String, index: int) -> void:
	if world.monitor_panel != null and world.monitor_panel.selected_key == world.actor_keys[index]:
		world.monitor_panel.selected_key = key
	world.riverside.cancel_key(world.actor_keys[index])
	world.district_rest.cancel_key(world.actor_keys[index])
	world.registry.records.erase(world.actor_keys[index])
	slots[key] = index
	world.actor_keys[index] = key
	world.controllers[index].clear_assignment()
	world.agents[index].controlled = false
	world.cast.set_actor_presence(index, true)


# The freed character goes back to Mock control (live_mode 1) or leaves the village.
func _return_slot(index: int) -> void:
	if world.live_mode == 1:
		world.actor_keys[index] = world.registry.upsert_mock(index)
	else:
		world.actor_keys[index] = ""
		world.cast.set_actor_presence(index, false)
	refresh_label(index)
	world.agents[index].controlled = world.live_mode == 1 and index == 0
	if world.live_mode == 1:
		world.cast.assign_agent_state(index, "idle")


func assign_orca_slot(key: String, index: int, activity: String) -> void:
	_claim_slot(world.orca_slots, key, index)
	world.registry.records[key]["characterName"] = String(world.agents[index].behavior_profile.display_name)
	refresh_label(index)
	if activity in ["unknown", "idle"]:
		world.cast.start_waiting_roam(index)
	else:
		world.cast.assign_agent_state(index, activity, true)


func release_orca_slot(key: String) -> void:
	reward_return_targets.erase(key)
	world.riverside.cancel_key(key)
	world.district_rest.cancel_key(key)
	if not world.orca_slots.has(key):
		return
	if world.resident_manager.resident_greeting.get("parent", "") == key:
		world.resident_manager.end_resident_greeting()
	var index: int = world.orca_slots[key]
	world.cast.stop_waiting_roam(index)
	if world.guest_visitors.momonga_encounter.get("index", -1) == index:
		world.guest_visitors.end_momonga_encounter()
	world.camera_director.forget_slot(key)
	world.orca_slots.erase(key)
	orca_completion_elapsed.erase(key)
	world.controllers[index].clear_assignment()
	_return_slot(index)


func on_live_session(session: Dictionary) -> void:
	_apply_live_session(session)
	# A child's start, work or end can begin or end its main session's delegation.
	var parent_id := String(session.get("parentAgentId", "")).strip_edges()
	if not parent_id.is_empty():
		refresh_delegation("%s:%s" % [session.get("provider", ""), parent_id])


func _active_children(key: String) -> int:
	return AssignmentRules.active_children(world.registry.records, world.registry.records.get(key, {}))


func _live_waiting(session: Dictionary) -> bool:
	return SessionRules.live_waiting(session, world.STATE_ZONES)


# A waiting main session with open children is still working: it stays at the existing 검토
# (reviewing) spot, checking on the work it handed out, instead of strolling or napping.
# Game-only: the registry record (lifecycle, completion, diary) is left exactly as observed.
func _show_delegating(key: String, index: int, count: int) -> void:
	delegating[key] = count
	world.cast.stop_waiting_roam(index)
	refresh_label(index, " · 서브 %d개 작업 중" % count)
	world.controllers[index].request_activity("reviewing", world.agents[index].task_state == "idle" and world.controllers[index].action_point == null)


func refresh_delegation(key: String) -> void:
	if world.live_mode == 1 or not world.live_sessions.has(key) or live_closing_elapsed.has(key) or world.registry.status(key) == "disconnected":
		return
	var record: Dictionary = live_records.get(key, {})
	# A main session doing its own work is driven by its own events.
	if record.is_empty() or not _live_waiting(record):
		delegating.erase(key)
		return
	var index: int = world.live_sessions[key]
	var count := _active_children(key)
	if count > 0:
		if delegating.get(key, 0) == count:
			return
		exit_long_rest(key)
		_show_delegating(key, index, count)
	elif delegating.has(key):
		# Back to the plain waiting judgment (stroll, later the long-rest nap).
		delegating.erase(key)
		world.cast.start_waiting_roam(index)
		refresh_label(index, " · 세션 대기 · 산책")
	world.overview.refresh_monitor()


func _apply_live_session(session: Dictionary) -> void:
	var key := String(session.get("key", ""))
	if key.is_empty():
		return
	if live_records.has(key):
		if live_records[key].get("lastEvent") == "session_end":
			return
		var sequence := int(session.get("eventSequence", 0))
		var previous_sequence := int(live_records[key].get("eventSequence", 0))
		if sequence < previous_sequence or (sequence == previous_sequence and world.registry.status(key) != "disconnected"):
			return
	exit_long_rest(key)
	var is_child := SessionRules.live_is_child(session)
	if is_child:
		session = session.duplicate(true)
		session["worldRole"] = "cast_child" if world.live_sessions.has(key) else "resident"
	world.registry.upsert_live(session)
	var ended: bool = session.get("lastEvent") == "session_end"
	if ended:
		var completed: bool = live_records.get(key, {}).get("lifecycle") == "completed" or session.get("taskProgress", {}).get("lifecycle") == "completed"
		live_records[key] = session
		if world.live_sessions.has(key) and completed:
			# Closing behavior: collect the reward first; tick_orca_completion then frees the character.
			live_closing_elapsed[key] = 0.0
			world.cast.assign_agent_state(world.live_sessions[key], "completed")
		elif world.live_sessions.has(key):
			release_live_session(key)
		elif is_child and world.resident_manager.orca_residents.has(key):
			world.resident_manager.update_orca_resident(key, String(session.get("lifecycle", "running")), String(session.get("currentActivity", "unknown")))
		refresh_live_list()
		world.overview.refresh_monitor()
		return
	if AssignmentRules.stale_completed(session, Time.get_unix_time_from_system() * 1000.0):
		# Long-finished turn: listed in the overview summary only, no cast slot or resident body.
		live_records[key] = session
		release_live_session(key)
		if world.resident_manager.orca_residents.has(key):
			world.resident_manager.remove_resident(key)
		refresh_live_list()
		world.overview.refresh_monitor()
		return
	if world.riverside.owns(key):
		if world.riverside.eligible(key):
			live_records[key] = session
			return
		world.riverside.cancel_key(key)
	if world.district_rest.owns(key):
		if world.district_rest.eligible(key):
			live_records[key] = session
			return
		world.district_rest.cancel_key(key)
	if world.guest_visitors.momonga_encounter.get("key", "") == key and not world._confirmed_live_npc_idle(int(world.guest_visitors.momonga_encounter.index)):
		world.guest_visitors.end_momonga_encounter()
	var pending_child_index := -1
	if is_child:
		if world.live_mode != 1 and not world.live_sessions.has(key):
			var role_type = session.get("agentType", "")
			pending_child_index = available_cast_index(role_type if typeof(role_type) == TYPE_STRING else "") if bool(session.get("connected", false)) else -1
			if pending_child_index >= 0:
				if world.resident_manager.orca_residents.has(key):
					world.resident_manager.remove_resident(key)
				session["worldRole"] = "cast_child"
				world.registry.records[key]["worldRole"] = "cast_child"
			else:
				live_records[key] = session
				world.registry.records[key]["worldRole"] = "resident"
				var lifecycle := String(session.get("lifecycle", "running"))
				var activity := SessionRules.zone_activity(String(session.get("currentActivity", session.get("state", "unknown"))), world.STATE_ZONES)
				if bool(session.get("connected", false)):
					world.resident_manager.update_orca_resident(key, lifecycle, activity)
				else:
					world.resident_manager.disconnect_live_resident(key)
				refresh_live_list()
				world.overview.refresh_monitor()
				return
		if world.live_mode == 1:
			live_records[key] = session
			return
	if not bool(session.get("connected", false)):
		live_records[key] = session
		if world.live_sessions.has(key):
			var ended_index: int = world.live_sessions[key]
			world.cast.stop_waiting_roam(ended_index)
			world.controllers[ended_index].clear_assignment()
			refresh_label(ended_index, " · Live 연결 끊김")
		refresh_live_list()
		world.overview.refresh_monitor()
		return
	var previous: Dictionary = live_records.get(key, {})
	var failed_now := SessionRules.live_failed_now(previous, session, live_records.has(key))
	var previous_activity := String(previous.get("state", "unknown"))
	var turn_done_now := SessionRules.live_turn_done_now(previous, session, live_records.has(key), world.STATE_ZONES)
	live_records[key] = session
	refresh_live_list()
	if world.live_mode == 1:
		return
	var new_assignment: bool = not world.live_sessions.has(key)
	var index: int
	if world.live_sessions.has(key):
		index = world.live_sessions[key]
	else:
		index = pending_child_index if is_child else available_cast_index()
		if index < 0 and not is_child:
			index = make_room_for_main()
		if index < 0:
			world.overview.refresh_monitor()
			return
		_claim_slot(world.live_sessions, key, index)
		world.registry.records[key]["characterName"] = "%s Agent %d" % [world.agents[index].behavior_profile.display_name, index + 1]
		refresh_label(index, " · 서브 에이전트" if is_child else " · Live")
	var state := String(session.get("state", "idle"))
	if _live_waiting(session):
		var children := _active_children(key)
		if children > 0:
			_show_delegating(key, index, children)
			world.overview.refresh_monitor()
			return
		delegating.erase(key)
		world.cast.start_waiting_roam(index)
		if turn_done_now:
			world.cast.show_turn_done(index)
		refresh_label(index, " · 세션 대기 · 산책")
		world.overview.refresh_monitor()
		return
	delegating.erase(key)
	world.cast.stop_waiting_roam(index)
	if String(session.get("lifecycle", "running")) == "failed":
		state = "idle"
	refresh_label(index, " · 서브 에이전트 · %s" % state if is_child else " · Live %s" % state)
	if failed_now:
		if world.cast.active_manager_visits.has(index):
			world.controllers[index].clear_assignment()
		world.controllers[index].play_alert()
	if String(session.get("lifecycle", "running")) == "running" and (new_assignment or previous_activity in ["idle", "unknown"]) and state in world.cast.MANAGER_VISIT_ACTIVITIES:
		world.cast.request_manager_visit(index, state)
	world.controllers[index].request_activity(state, not failed_now and world.agents[index].task_state == "idle" and world.controllers[index].action_point == null)
	if String(session.get("testResult", "")) in ["passed", "failed"]:
		world.controllers[index].apply_verified_test_result(String(session.testResult), int(session.get("eventSequence", 0)))
	world.overview.refresh_monitor()


func on_bridge_connection(connected: bool) -> void:
	if not connected:
		world.restoration.observed.clear()
		world.riverside.cancel()
		world.district_rest.cancel()
	world.bridge_status_label.text = "브리지 연결됨" if connected else "연결 실패: 로컬 브리지 %s" % world.LIVE_BRIDGE.bridge_endpoint()
	if connected and world.status_label.text == BRIDGE_DISCONNECTED_STATUS:
		world.status_label.text = status_before_bridge_disconnect
		status_before_bridge_disconnect = ""
	if not connected:
		world.guest_visitors.end_momonga_encounter()
		world.resident_manager.end_resident_greeting()
		if world.status_label.text != BRIDGE_DISCONNECTED_STATUS:
			status_before_bridge_disconnect = world.status_label.text
		world.orca_connection = "disconnected"
		for key in orca_workers:
			world.registry.mark_disconnected(key)
		for key in world.orca_slots:
			var orca_index: int = world.orca_slots[key]
			world.controllers[orca_index].clear_assignment()
			refresh_label(orca_index)
		for key in world.resident_manager.orca_residents:
			_pause_disconnected_resident(key)
		world.monitor_panel.set_orca_runs(world.orca_runs, world.orca_connection)
		for key in live_records:
			world.registry.mark_disconnected(key)
		# The end was already confirmed; an outage only cuts the reward short.
		for key in live_closing_elapsed.keys():
			release_live_session(key)
		delegating.clear()
		for key in world.live_sessions:
			exit_long_rest(key)
			var index: int = world.live_sessions[key]
			world.cast.stop_waiting_roam(index)
			world.registry.mark_disconnected(key)
			world.controllers[index].clear_assignment()
			refresh_label(index, " · Live 연결 끊김")
		world.status_label.text = BRIDGE_DISCONNECTED_STATUS
	refresh_live_list()
	world.overview.refresh_monitor()


# Bridge or Orca connection lost: the resident stops where it is until the next snapshot.
func _pause_disconnected_resident(key: String) -> void:
	world.house_interior.exit(key)
	var resident = world.resident_manager.orca_residents[key]
	resident.passage_paused = true
	resident.set_foraging(false)
	resident.set_strolling(false)
	resident.route = PackedVector2Array()
	resident.status_label.text = "임시 주민 · 연결 끊김"


func on_live_snapshot(active_keys: Array) -> void:
	for key in live_records.keys():
		if not active_keys.has(key):
			world.registry.mark_disconnected(key)
			world.resident_manager.disconnect_live_resident(key)
	for key in world.live_sessions.keys():
		if not active_keys.has(key) and not live_closing_elapsed.has(key):
			exit_long_rest(key)
			var index: int = world.live_sessions[key]
			world.cast.stop_waiting_roam(index)
			world.controllers[index].clear_assignment()
			refresh_label(index, " · Live 연결 끊김")
	# Children that vanished from the snapshot no longer hold their main session at work.
	for key in delegating.keys():
		refresh_delegation(key)
	refresh_live_list()
	world.overview.refresh_monitor()


func refresh_live_list() -> void:
	if world.live_list_label == null:
		return
	if live_records.is_empty():
		world.live_list_label.text = "실제 세션 없음"
		return
	var lines := PackedStringArray()
	for key in live_records:
		var session: Dictionary = live_records[key]
		lines.append("%s · %s · %s\n마지막: %s" % [String(session.get("provider", "")), String(session.get("currentActivity", session.get("state", "unknown"))), world.registry.status(key), String(session.get("lastEvent", ""))])
	world.live_list_label.text = "\n".join(lines)


func release_live_session(key: String) -> void:
	exit_long_rest(key)
	delegating.erase(key)
	reward_return_targets.erase(key)
	world.riverside.cancel_key(key)
	world.district_rest.cancel_key(key)
	if not world.live_sessions.has(key):
		return
	var index: int = world.live_sessions[key]
	world.cast.stop_waiting_roam(index)
	if world.guest_visitors.momonga_encounter.get("index", -1) == index:
		world.guest_visitors.end_momonga_encounter()
	world.live_sessions.erase(key)
	world.controllers[index].clear_assignment()
	if world.monitor_panel != null and world.monitor_panel.selected_key == key:
		world.monitor_panel.selected_key = "mock:%d" % index if world.live_mode == 1 else ""
	_return_slot(index)
