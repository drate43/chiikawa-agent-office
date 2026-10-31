extends SceneTree

var _cast_fixture_filled := false

const KEY := "orca:hunt_child"
var world
var resident
var gui := false
var checks := 0
var child := {"dispatchId": "hunt_child", "parentDispatchId": "hunt_parent", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"}
var workers := [
	{"dispatchId": "hunt_parent", "workerState": "ready", "activity": "unknown"},
	{"dispatchId": "hunt_two", "workerState": "ready", "activity": "unknown"},
	{"dispatchId": "hunt_three", "workerState": "ready", "activity": "unknown"}]
var run: Dictionary
var fixture_label: Label
var markers: Array[String] = []

func _initialize() -> void:
	gui = "--gui" in OS.get_cmdline_user_args()
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		push_error("TASK75 FAIL: " + message)
		quit(1)
		assert(ok, message)

func snapshot() -> void:
	if not _cast_fixture_filled:
		# Occupy the current cast before testing overflow residents.
		var fixture_ids: Array = run.workers.map(func(worker): return worker.dispatchId)
		var fixture_mains: int = run.workers.filter(func(worker): return not fixture_ids.has(worker.get("parentDispatchId", ""))).size()
		for filler in range(fixture_mains, world.CHARACTER_CAST.size()):
			run.workers.append({"dispatchId": "cast_filler_%d" % filler, "workerState": "ready", "outcome": "in_progress", "activity": "unknown"})
		_cast_fixture_filled = true
	world.agent_slots.on_orca_snapshot([run], "connected")

func advance(seconds: float) -> void:
	for _tick in range(int(ceil(seconds * 60.0))):
		if is_instance_valid(resident):
			if not gui:
				resident._process(1.0 / 60.0)
			world.camera.global_position = resident.position + Vector2(0, -40)
			world.camera.force_update_scroll()
		await physics_frame

func until_attack() -> void:
	for _tick in range(1000):
		if resident.forage_tween != null:
			check(resident.position.distance_to(resident.foraging_point.action_position) < 0.1, "attack only at reserved target position")
			return
		var before: Vector2 = resident.position
		await advance(0.1)
		check(resident.position.distance_to(before) <= 10.6, "existing natural walking speed")
	check(false, "target reached within 100 seconds")

# Confirmed success visits the reward counter before leaving (docs/D4_ACTIVITY_MAPPING.md).
func until_departing(key: String) -> void:
	check(world.resident_manager.resident_rewards.has(key), "confirmed success queues a reward visit")
	var received := false
	for _tick in range(1200):
		if resident.passage_phase == "departing":
			check(received, "reward received before leaving")
			return
		world.resident_manager.tick_resident_completion(0.1)
		received = received or world.resident_manager.resident_rewards.get(key, {}).get("phase") == "receiving"
		var before: Vector2 = resident.position
		await advance(0.1)
		check(resident.position.distance_to(before) <= 10.6, "reward trip uses natural walking speed")
	check(false, "reward visit finished within 120 seconds")

func capture(phase: String) -> void:
	if not gui:
		return
	fixture_label.text = "Fixture · Task75 · " + phase + " · Live NOT_TESTED"
	await process_frame
	await process_frame
	var frame = root.get_texture().get_image()
	check(frame.get_size() == Vector2i(900, 600) and DisplayServer.window_get_size() == Vector2i(900, 600), "actual separate GUI and viewport 900x600")
	check(frame.save_png("res://../docs/images/captures/activities/hunting/task75-fixture-" + phase + ".png") == OK, "capture saved")

func _run() -> void:
	root.size = Vector2i(900, 600)
	var main = load("res://scenes/main.tscn").instantiate()
	main.get_node("World").map_settings_path = "user://task75_fixture_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	world = main.get_node("World")
	world.live_bridge.set_process(false)
	for _frame in range(5):
		await physics_frame
	world.set_process(false)
	world.map_switcher.set_map_comparison("--expanded" in OS.get_cmdline_user_args())
	check(world.world_size.x == (2304 if "--expanded" in OS.get_cmdline_user_args() else 2048), "map size preserved")
	world.control_panel.controls_panel.hide()
	world.monitor_panel.hide()
	world.status_label.hide()
	world.camera.zoom = Vector2.ONE * 1.4
	var overlay := CanvasLayer.new()
	root.add_child(overlay)
	fixture_label = Label.new()
	fixture_label.position = Vector2(12, 12)
	fixture_label.add_theme_color_override("font_color", Color.BLACK)
	overlay.add_child(fixture_label)
	workers.append(child)
	run = {"id": "task75_hunt_fixture", "workers": workers}
	snapshot()
	resident = world.resident_manager.orca_residents[KEY]
	resident.set_process(gui)
	await capture("before-road-entry")
	for _tick in range(1000):
		if resident.passage_phase.is_empty():
			break
		await advance(0.1)
	check(resident.passage_phase.is_empty(), "continuous road arrival")
	check(not resident.foraging_enabled and world.registry.records[KEY].currentActivity == "unknown", "ready/in_progress cannot infer debugging")
	var target = world.interactions.battle[0]
	target.action_marker.connect(func(_id: String, marker: String) -> void: markers.append(marker))
	for index in range(3):
		workers[index].activity = "debugging"
	snapshot()
	check(target.reserved_by == 0, "main actor owns original respawn target")
	child.activity = "debugging"
	child.activityEvidence = {"source": "official_worker_transcript", "tool": "exec_command"}
	snapshot()
	check(resident.foraging_enabled and resident.foraging_point == null, "confirmed resident waits for main target without taking static points")
	check(world.orca_slots.size() == world.CHARACTER_CAST.size() and not world.orca_slots.has(KEY), "all three main slots preserved")
	check(target.reserved_by == 0, "busy main target cannot be stolen")
	# The solo cycle leaves the second cooperative position unreserved.
	workers[1].activity = "unknown"
	workers[0].activity = "unknown"
	snapshot()
	await advance(1.2)
	check(resident.foraging_point == target and target.reserved_by == resident.get_instance_id(), "free shared respawn target reserved")
	check(resident.route[-1] == target.action_position, "existing path ends at actual target interaction point")
	check(not target.reserve(0, "debugging"), "main actor cannot steal resident target")
	await capture("mid-walking")
	await until_attack()
	var sequence: int = target.cycle_sequence
	var observed: Dictionary = world.registry.records[KEY].duplicate(true)
	var tween = resident.forage_tween
	snapshot()
	check(resident.forage_tween == tween, "duplicate snapshot retains attack")
	await advance(0.4)
	check(resident.body_offset != Vector2.ZERO and markers.has("attack") and target.visible, "existing body attacks before target leaves")
	await capture("mid-attack")
	await advance(0.5)
	check(markers.has("react") and target.visible and target.cycle_sequence == sequence, "target hit reaction precedes departure")
	await capture("mid-hit")
	await advance(0.5)
	check(target.cycle_sequence == sequence + 1 and not target.visible and target.reserved_by == -1, "one bounded hit hides and releases target")
	check(resident.forage_tween == null and resident.body_offset == Vector2.ZERO, "resident attack stops after cycle")
	check(world.registry.records[KEY] == observed and world.registry.records[KEY].currentActivity == "debugging", "game hunting never resolves real bug or changes worker state")
	for index in [2]:
		check(world.controllers[index].action_point != null and world.controllers[index].action_point.kind == "TrainingMonster" and world.controllers[index].agent_activity == "debugging", "other main hunting points preserved")
	await capture("after-target-exit")
	await advance(2.4)
	check(not target.visible and target.cycle_sequence == sequence + 1, "target cannot be hit twice during three-second respawn")
	await advance(0.8)
	print("RESPAWN observed visible=", target.visible, " state=", target.reservation_state, " owner=", target.reserved_by, " cooldown=", resident.forage_cooldown, " remaining=", target.regrow_remaining)
	check(target.visible and target.regrow_remaining == 0.0, "original target returns after three seconds")
	await advance(1.0)
	check(target.reserved_by == resident.get_instance_id(), "resident retries available target after polling interval")
	await capture("after-respawn")
	await until_attack()
	# A sibling reserves the second real position on the same target.
	var sibling := {"dispatchId": "hunt_sibling", "parentDispatchId": "hunt_parent", "workerState": "ready", "activity": "debugging"}
	workers.append(sibling)
	snapshot()
	var other = world.resident_manager.orca_residents["orca:hunt_sibling"]
	other.set_process(false)
	for _tick in range(1000):
		if other.passage_phase.is_empty():
			break
		other._process(0.1)
	check(other.foraging_enabled and other.foraging_point != null and other.foraging_point != target and target.reserved_by == resident.get_instance_id(), "two residents reserve distinct positions on one target")
	await advance(1.5)
	check(target.hunting_finished and target.cycle_sequence == sequence + 1, "first position waits for its travelling partner")
	check(resident.forage_tween == null and resident.body_offset == Vector2.ZERO, "waiting resident stops its completed body attack")
	other.position = other.foraging_point.action_position
	other.route.clear()
	other._process(0.01)
	resident._process(0.01)
	check(not target.hunting_finished and resident.forage_tween != null, "partner arrival resumes resident body without restarting prop")
	world.resident_manager.remove_resident("orca:hunt_sibling")
	workers.erase(sibling)
	# Cancellation during attack kills both body and prop timelines before a hit completes.
	for cancel in ["approval", "disconnect", "bridge", "coding", "researching", "testing", "unknown"]:
		child.activity = "debugging"
		child.requiresAction = false
		child.attentionCategories = []
		snapshot()
		await until_attack()
		sequence = target.cycle_sequence
		if cancel == "approval":
			child.requiresAction = true
			child.attentionCategories = ["approval"]
			snapshot()
		elif cancel == "disconnect":
			world.agent_slots.on_orca_snapshot([], "disconnected")
		elif cancel == "bridge":
			world.agent_slots.on_bridge_connection(false)
		else:
			child.activity = cancel
			snapshot()
		check(target.reserved_by != resident.get_instance_id() and target.work_tween == null and resident.body_offset == Vector2.ZERO, cancel + " stops attack and releases target")
		var frozen: Vector2 = resident.position
		await advance(1.5)
		check(target.cycle_sequence == sequence and target.visible, cancel + " never completes cancelled attack")
		if cancel in ["disconnect", "bridge"]:
			check(resident.position == frozen and resident.forage_tween == null, "disconnected resident freezes")
			await capture("after-frozen-" + cancel)
		elif cancel in ["coding", "researching", "testing"]:
			check(resident.foraging_enabled and resident.resource_activity == cancel, "existing work activity preserved")
	for _tick in range(1000):
		if resident.strolling:
			break
		await advance(0.1)
	check(resident.strolling and resident.position.distance_to(resident.stroll_anchor) <= 70.0, "unknown returns naturally to own home")
	await capture("after-home-return")
	child.activity = "debugging"
	snapshot()
	await until_attack()
	sequence = target.cycle_sequence
	child.outcome = "succeeded"
	snapshot()
	check(target.reserved_by == -1 and target.work_tween == null and resident.forage_tween == null, "completion stops attack")
	await until_departing(KEY)
	check(resident.passage_phase == "departing" and world.registry.records[KEY].currentActivity == "debugging", "completion retains observed activity and uses exit policy")
	await capture("after-exit")
	for _tick in range(1000):
		if not world.resident_manager.orca_residents.has(KEY):
			break
		await advance(0.1)
	check(not world.resident_manager.orca_residents.has(KEY) and target.cycle_sequence == sequence, "completion exits without delayed hit")
	for terminal in ["failed", "cancelled", "remove"]:
		child.dispatchId = "hunt_" + terminal
		child.outcome = "in_progress"
		snapshot()
		var key: String = "orca:" + child.dispatchId
		resident = world.resident_manager.orca_residents[key]
		resident.set_process(gui)
		await until_attack()
		sequence = target.cycle_sequence
		if terminal == "remove":
			world.resident_manager.remove_resident(key)
		else:
			child.outcome = terminal
			snapshot()
		await advance(1.5)
		check(not world.resident_manager.orca_residents.has(key) and target.reserved_by == -1 and target.work_tween == null and target.cycle_sequence == sequence, "terminal/removal stops and releases attack")
	print("TASK75 " + ("GUI" if gui else "HEADLESS") + " PASS checks=" + str(checks) + " Fixture; nested Orca Live NOT_TESTED")
	quit(0)
