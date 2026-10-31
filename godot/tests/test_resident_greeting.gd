extends SceneTree

var world
var main: Node
var run: Dictionary
var child: Dictionary
var parent: Dictionary
const CHILD := "orca:ctx_greeting_child"
const PARENT := "orca:ctx_greeting_parent"


func _initialize() -> void:
	call_deferred("_run")


func _fixture() -> void:
	if main != null:
		main.free()
	main = load("res://scenes/main.tscn").instantiate()
	main.get_node("World").map_settings_path = "user://task79_headless_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	world = main.get_node("World")
	world.live_bridge.set_process(false)
	# Allow the world's deferred startup to finish before synthetic input.
	for _frame in range(5):
		await physics_frame
	world.set_process(false)
	world.riverside.set_process(false)
	world.district_rest.set_process(false)
	if "--expanded" in OS.get_cmdline_user_args():
		world.map_switcher.set_map_comparison(true)
	parent = {"dispatchId": "ctx_greeting_parent", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"}
	child = {"dispatchId": "ctx_greeting_child", "parentDispatchId": "ctx_greeting_parent", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"}
	run = {"id": "run_greeting", "workers": [parent, child,
		{"dispatchId": "ctx_greeting_main_a", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"},
		{"dispatchId": "ctx_greeting_main_b", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"}]}
	# Occupy the current cast before testing overflow residents.
	var fixture_ids: Array = run.workers.map(func(worker): return worker.dispatchId)
	var fixture_mains: int = run.workers.filter(func(worker): return not fixture_ids.has(worker.get("parentDispatchId", ""))).size()
	for filler in range(fixture_mains, world.CHARACTER_CAST.size()):
		run.workers.append({"dispatchId": "cast_filler_%d" % filler, "workerState": "ready", "outcome": "in_progress", "activity": "unknown"})
	# Paused waiting-roam mains are social-available (ROADMAP D17); the Run gathering is test_social_interaction's, and world processing is off so it would never end.
	world.social_director.social_seen_runs[run.id] = true
	world.agent_slots.on_orca_snapshot([run], "connected")
	for controller in world.controllers:
		controller.set_process(false)
	for actor in world.agents:
		actor.set_physics_process(false)
	# The fixture supplies a settled neutral parent; no worker activity is inferred.
	var index: int = world.orca_slots[PARENT]
	world.controllers[index].clear_assignment()
	world.agents[index].clear_reaction()
	world.agents[index].position = world.ZONES["rest"]
	world.agents[index].controlled = false
	var resident = world.resident_manager.orca_residents[CHILD]
	resident.set_process(false)
	world.resident_manager.tick_resident_greeting(0.1)
	if not world.resident_manager.resident_greeting.is_empty():
		_fail("Greeting interrupted arrival")
		return
	# Task68 arrival owns passage_route; an empty stroll route is not arrival.
	for _tick in range(1000):
		if resident.passage_phase.is_empty():
			break
		var before: Vector2 = resident.position
		resident._process(0.1)
		if resident.position.distance_to(before) > 10.51:
			_fail("Arrival teleported")
			return
	if not resident.passage_phase.is_empty() or not resident.strolling:
		_fail("Arrival did not finish before greeting eligibility")


func _advance(delta: float = 0.1) -> void:
	if world.resident_manager.orca_residents.has(CHILD):
		world.resident_manager.orca_residents[CHILD]._process(delta)
	world.resident_manager.tick_resident_greeting(delta)


func _run() -> void:
	await _fixture()
	var resident = world.resident_manager.orca_residents[CHILD]
	# Never replace an in-flight stroll segment or its pause on a snapshot.
	resident.pause_remaining = 0.0
	resident._process(0.1)
	var original_route: PackedVector2Array = resident.route.duplicate()
	world.resident_manager.tick_resident_greeting(0.1)
	if not world.resident_manager.resident_greeting.is_empty() or resident.route != original_route:
		_fail("Greeting interrupted an existing stroll segment")
		return
	for _tick in range(100):
		resident._process(0.1)
		if resident.route.is_empty():
			break
	world.resident_manager.tick_resident_greeting(0.1)
	if world.resident_manager.resident_greeting.get("phase") != "approach" or not resident.greeting_active:
		_fail("Confirmed same-Run child failed to start a game-only approach")
		return
	var sequence: int = world.registry.records[CHILD].eventSequence
	var moving_ticks := 0
	for _tick in range(1200):
		var before: Vector2 = resident.position
		var route_before: PackedVector2Array = resident.greeting_route.duplicate()
		world.agent_slots.on_orca_snapshot([run], "connected")
		if resident.greeting_route != route_before or world.registry.records[CHILD].eventSequence != sequence:
			_fail("Duplicate snapshot restarted greeting or invented worker events")
			return
		_advance()
		var distance: float = resident.position.distance_to(before)
		if distance > 0.01:
			moving_ticks += 1
		if distance > 5.51:
			_fail("Greeting approach teleported or exceeded natural speed")
			return
		if world.resident_manager.resident_greeting.get("phase") == "greet":
			break
	if world.resident_manager.resident_greeting.get("phase") != "greet" or moving_ticks < 2 or not resident.greeting_label.text.contains("게임 연출") or world.agents[world.orca_slots[PARENT]].reaction_kind != "social_acknowledge":
		_fail("Child did not walk near its parent and receive a safe social reply")
		return
	if world.agents.size() != world.CHARACTER_CAST.size() or world.registry.records[CHILD].currentActivity != "unknown" or world.registry.records[PARENT].currentActivity != "unknown":
		_fail("Greeting changed the cast or unknown worker semantics")
		return
	for _tick in range(20):
		_advance()
	if not world.resident_manager.resident_greeting.is_empty() or resident.greeting_active or not resident.greeting_label.text.is_empty() or not world.social_effects[world.orca_slots[PARENT]].text.is_empty():
		_fail("Brief greeting did not end cleanly")
		return
	for _tick in range(1200):
		var before: Vector2 = resident.position
		_advance()
		if resident.position.distance_to(before) > 10.51:
			_fail("Hamlet return teleported")
			return
		if resident.strolling:
			break
	if not resident.strolling or not resident.stroll_bounds.has_point(resident.position):
		_fail("Greeting did not return to the hamlet stroll")
		return
	for _tick in range(300):
		world.agent_slots.on_orca_snapshot([run], "connected")
		_advance()
		if not world.resident_manager.resident_greeting.is_empty():
			_fail("Duplicate snapshots retriggered the same dispatch greeting")
			return
	# Each fixture interrupts an actual approach, independent of previous seen state.
	for interruption in ["child_work", "parent_work", "child_action", "parent_action", "orca_disconnect", "bridge_disconnect", "child_succeeded", "child_failed", "child_cancelled", "parent_succeeded", "slot_release", "mock_only", "parent_absent", "foreign_run", "unrelated_parent", "social_scene", "parent_route", "parent_pending", "parent_reaction"]:
		for phase in ["approach", "greet"]:
			await _fixture()
			resident = world.resident_manager.orca_residents[CHILD]
			world.resident_manager.tick_resident_greeting(0.1)
			if world.resident_manager.resident_greeting.is_empty():
				_fail("Interruption fixture did not start: " + interruption)
				return
			if phase == "greet":
				for _tick in range(1200):
					_advance()
					if world.resident_manager.resident_greeting.get("phase") == "greet":
						break
				if world.resident_manager.resident_greeting.get("phase") != "greet":
					_fail("Interruption fixture did not reach greeting: " + interruption)
					return
			var before: Vector2 = resident.position
			match interruption:
				"child_work", "parent_work":
					var worker: Dictionary = child if interruption == "child_work" else parent
					worker["activity"] = "coding"
					worker["activityEvidence"] = {"source": "official_worker_transcript", "tool": "apply_patch"}
				"child_action", "parent_action":
					var worker: Dictionary = child if interruption == "child_action" else parent
					worker["requiresAction"] = true
					worker["attentionCategories"] = ["question"]
				"orca_disconnect":
					world.agent_slots.on_orca_snapshot([run], "disconnected")
				"bridge_disconnect":
					world.agent_slots.on_bridge_connection(false)
				"child_succeeded", "child_failed", "child_cancelled":
					child["outcome"] = interruption.trim_prefix("child_")
				"parent_succeeded":
					parent["outcome"] = "succeeded"
				"slot_release":
					world.agent_slots.release_orca_slot(PARENT)
				"mock_only":
					world.live_mode = 1
				"parent_absent":
					run["workers"] = [child]
				"foreign_run":
					world.registry.records[PARENT]["runId"] = "another_run"
				"unrelated_parent":
					world.registry.records[CHILD]["parentAgentId"] = "ctx_someone_else"
				"social_scene":
					world.social_director.start_social([world.orca_slots[PARENT]], "run_greeting")
				"parent_route":
					world.agents[world.orca_slots[PARENT]].route.append(Vector2(100, 100))
				"parent_pending":
					world.controllers[world.orca_slots[PARENT]].pending_activity = "coding"
				"parent_reaction":
					world.agents[world.orca_slots[PARENT]].show_reaction("notice")
			if interruption in ["child_work", "parent_work", "child_action", "parent_action", "child_succeeded", "child_failed", "child_cancelled", "parent_succeeded", "parent_absent"]:
				world.agent_slots.on_orca_snapshot([run], "connected")
			world.resident_manager.tick_resident_greeting(0.1)
			if not world.resident_manager.resident_greeting.is_empty() or resident.position != before or resident.greeting_active or not resident.greeting_route.is_empty():
				_fail("Interruption failed or teleported: " + interruption)
				return
			if interruption == "child_work" and (resident.zone_name != "meadow" or resident.route.is_empty() or resident.strolling):
				_fail("Verified work lost its existing activity route")
				return
			if interruption == "child_work":
				var point = resident.foraging_point
				if point == null or point.reserved_by != resident.get_instance_id():
					_fail("Work interruption lost resource ownership")
					return
				child["outcome"] = "cancelled"
				world.agent_slots.on_orca_snapshot([run], "connected")
				if point.reserved_by != -1 or world.resident_manager.orca_residents.has(CHILD):
					_fail("Cancelled work retained resource or home reservation")
					return
			if interruption == "child_succeeded":
				var home: int = resident.home_index
				# Confirmed success visits the reward counter before leaving (docs/D4_ACTIVITY_MAPPING.md).
				var received := false
				for _tick in range(1200):
					if resident.passage_phase == "departing":
						break
					world.resident_manager.tick_resident_completion(0.1)
					received = received or world.resident_manager.resident_rewards.get(CHILD, {}).get("phase") == "receiving"
					var reward_before: Vector2 = resident.position
					resident._process(0.1)
					if resident.position.distance_to(reward_before) > 10.51:
						_fail("Reward trip teleported")
						return
				if not received:
					_fail("Greeting cancellation left without receiving the reward")
					return
				if resident.passage_phase != "departing":
					_fail("Greeting cancellation skipped departure walking")
					return
				for _tick in range(2000):
					if not world.resident_manager.orca_residents.has(CHILD):
						break
					var previous: Vector2 = resident.position
					resident._process(0.1)
					if resident.position.distance_to(previous) > 10.51 or resident.home_index != home:
						_fail("Departure teleported or released home early")
						return
				if world.resident_manager.orca_residents.has(CHILD):
					_fail("Departure retained resident home reservation")
					return
			if interruption.ends_with("disconnect"):
				for _tick in range(100):
					resident._process(0.1)
				if resident.position != before:
					_fail("Disconnected child kept walking")
					return
	# A similar nearby worker without a verified relation cannot receive an approach.
	await _fixture()
	child["parentDispatchId"] = "ctx_missing"
	world.agent_slots.on_orca_snapshot([run], "connected")
	world.resident_manager.tick_resident_greeting(0.1)
	if not world.resident_manager.resident_greeting.is_empty():
		_fail("Unrelated worker was inferred as a parent")
		return
	print("RESIDENT GREETING PASS: verified same-Run approach/reply/hamlet return, natural movement, unchanged unknown/event/cast semantics, dedup, unrelated/foreign/absent parent rejection, work/action/disconnect/terminal/slot/Mock/social/route/pending/reaction interruptions; synthetic input/time only")
	quit(0)


func _fail(message: String) -> void:
	var resident = world.resident_manager.orca_residents.get(CHILD)
	print("GREETING_FAILURE frame=", Engine.get_process_frames(), " greeting=", world.resident_manager.resident_greeting, " child=", world.registry.records.get(CHILD), " resident=", {"position": resident.position, "passage": resident.passage_phase, "route": resident.route, "greeting_route": resident.greeting_route, "reservation": resident.foraging_point} if is_instance_valid(resident) else {})
	push_error("RESIDENT GREETING FAIL: " + message)
	quit(1)
