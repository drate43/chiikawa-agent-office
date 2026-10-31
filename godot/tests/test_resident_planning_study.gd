extends SceneTree

var _cast_fixture_filled := false

const KEY := "orca:plan_child"
var world
var resident
var gui := false
var checks := 0
var child := {"dispatchId": "plan_child", "parentDispatchId": "plan_parent", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"}
var workers := [
	{"dispatchId": "plan_parent", "workerState": "ready", "activity": "planning"},
	{"dispatchId": "plan_two", "workerState": "ready", "activity": "planning"},
	{"dispatchId": "plan_three", "workerState": "ready", "activity": "planning"}]
var run: Dictionary
var fixture_label: Label
var markers: Array[String] = []

func on_marker(_id: String, marker: String) -> void:
	markers.append(marker)

func _initialize() -> void:
	gui = "--gui" in OS.get_cmdline_user_args()
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		push_error("TASK76 FAIL: " + message)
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
		if not gui and is_instance_valid(resident):
			resident._process(1.0 / 60.0)
		if gui and is_instance_valid(resident):
			world.camera.global_position = resident.position + Vector2(0, -40)
			world.camera.force_update_scroll()
		await physics_frame

func walk_until_work() -> void:
	for _tick in range(600):
		if resident.forage_tween != null:
			check(resident.position.distance_to(resident.foraging_point.action_position) < 0.1, "work starts only at reserved desk")
			return
		var before: Vector2 = resident.position
		await advance(0.1)
		check(resident.position.distance_to(before) <= 10.6, "natural walking speed")
	check(false, "arrival and study within 60 seconds")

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
	fixture_label.text = "Fixture · Task76 · " + phase + " · Live NOT_TESTED"
	await process_frame
	await process_frame
	var frame = root.get_texture().get_image()
	check(frame.get_size() == Vector2i(900, 600) and DisplayServer.window_get_size() == Vector2i(900, 600), "actual GUI and viewport 900x600")
	check(frame.save_png("res://../docs/images/captures/activities/study/task76-fixture-" + phase + ".png") == OK, "save capture")

func _run() -> void:
	root.size = Vector2i(900, 600)
	var main = load("res://scenes/main.tscn").instantiate()
	main.get_node("World").map_settings_path = "user://task76_fixture_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	world = main.get_node("World")
	world.live_bridge.set_process(false)
	for _frame in range(5):
		await physics_frame
	# Keep observed Fixture state stable; actor navigation and animation still run.
	world.set_process(false)
	world.map_switcher.set_map_comparison("--expanded" in OS.get_cmdline_user_args())
	check(world.world_size.x == (2304 if "--expanded" in OS.get_cmdline_user_args() else 2048), "requested map size preserved")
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
	run = {"id": "task76_plan_fixture", "workers": workers}
	snapshot()
	# This resource fixture begins after the separately tested manager waypoint.
	for index in range(3):
		var actor = world.agents[index]
		if world.cast.active_manager_visits.has(index):
			actor.global_position = actor.route[-1]
			actor.route_index = actor.route.size() - 1
			actor._arrive()
	resident = world.resident_manager.orca_residents[KEY]
	resident.set_process(gui)
	# Entry uses the existing road passage without teleporting.
	await capture("before")
	for _tick in range(1000):
		if resident.passage_phase.is_empty():
			break
		await advance(0.1)
	check(resident.passage_phase.is_empty(), "road arrival")
	check(not resident.foraging_enabled and world.registry.records[KEY].currentActivity == "unknown", "generic ready/in_progress does not infer planning")
	child.activity = "planning"
	child.activityEvidence = {"source": "official_worker_transcript", "tool": "todowrite"}
	snapshot()
	var seat = resident.foraging_point
	check(seat != null and seat.kind == "StudyBook", "confirmed child planning reserves existing study desk")
	check(resident.route[-1] == seat.action_position, "route ends at actual free seat")
	var owners := []
	for index in range(3):
		var point = world.controllers[index].action_point
		check(point.kind == "StudyBook" and point.reserved_by == index, "three main actors retain study seats")
		check(point != seat, "resident cannot steal cast seat")
		owners.append(point)
	check(not seat.reserve(0, "planning"), "resident reservation excludes others")
	await advance(2.0)
	await capture("walking")
	seat.action_marker.connect(on_marker)
	await walk_until_work()
	await advance(0.1)
	await capture("reading")
	var observed: Dictionary = world.registry.records[KEY].duplicate(true)
	var tween = resident.forage_tween
	var sequence: int = seat.cycle_sequence
	await advance(4.0)
	check(seat.cycle_sequence >= sequence + 2 and seat.animation_state == "working", "reading repeats existing desk animation")
	check(resident.foraging_point == seat and seat.reserved_by == resident.get_instance_id(), "repeat retains same seat")
	check(world.registry.records[KEY] == observed, "visual cycles do not mutate worker state or plan progress")
	snapshot()
	check(resident.forage_tween == tween and resident.foraging_point == seat, "duplicate snapshot preserves animation")
	# Main actors walk the rebuilt plaza -> meadow -> forest -> study lanes (village_layout.tres links).
	for _tick in range(600):
		if range(3).all(func(index): return world.controllers[index].current_action_type == "studying"):
			break
		await advance(0.1)
	for index in range(3):
		check(owners[index].reserved_by == index and world.controllers[index].current_action_type == "studying", "main study behavior preserved")
	check(markers.has("open_book") and markers.has("page_turn") and markers.has("think"), "existing open/read/page markers observed")
	await capture("page")
	# A second confirmed child shares the same pool without double reservation.
	var sibling := {"dispatchId": "plan_sibling", "parentDispatchId": "plan_parent", "workerState": "ready", "activity": "planning"}
	workers.append(sibling)
	snapshot()
	var other = world.resident_manager.orca_residents["orca:plan_sibling"]
	other.set_process(false)
	for _tick in range(1000):
		if other.passage_phase.is_empty():
			break
		other._process(0.1)
	check(other.foraging_point != null and other.foraging_point != seat and not owners.has(other.foraging_point), "two residents and three cast use separate seats")
	world.resident_manager.remove_resident("orca:plan_sibling")
	workers.erase(sibling)
	# Activity interruption returns along the existing home route.
	child.activity = "unknown"
	snapshot()
	check(seat.reserved_by == -1 and seat.work_tween == null and resident.forage_tween == null, "activity change releases seat and props")
	for _tick in range(1000):
		if resident.strolling:
			break
		await advance(0.1)
	check(resident.position.distance_to(resident.stroll_anchor) <= 70.0 and resident.strolling, "natural home return resumes strolling")
	await capture("home-return")
	for cancel in ["approval", "disconnect", "bridge", "coding", "researching", "testing", "debugging"]:
		child.activity = "planning"
		child.requiresAction = false
		child.attentionCategories = []
		snapshot()
		await walk_until_work()
		seat = resident.foraging_point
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
		check(seat.reserved_by == -1 and seat.work_tween == null, cancel + " releases study prop")
		if cancel in ["disconnect", "bridge"]:
			var frozen: Vector2 = resident.position
			await advance(2.0)
			check(resident.position == frozen and resident.forage_tween == null, "disconnected resident stays frozen")
			await capture("frozen-" + cancel)
	# Saturation waits, retries, and never displaces an existing owner.
	resident.set_foraging(false)
	var held := []
	for point in world.interactions.study:
		if point.reserve(900, "planning"):
			held.append(point)
	child.activity = "planning"
	snapshot()
	await advance(1.2)
	check(resident.foraging_point == null and resident.foraging_enabled, "all seats busy waits while planning remains observed")
	for point in held:
		check(point.reserved_by == 900, "busy owner unchanged")
	held[0].release(900)
	await advance(1.2)
	check(resident.foraging_point == held[0], "free seat reused after wait")
	for point in held:
		point.release(900)
	await walk_until_work()
	seat = resident.foraging_point
	var next_expanded: bool = not world.expanded_map
	world.map_switcher.set_map_comparison(next_expanded)
	check(seat.reserved_by == -1 and seat.work_tween == null and resident.forage_tween == null, "map switch releases study and body animation")
	for _tick in range(1500):
		if resident.passage_phase.is_empty():
			break
		await advance(0.1)
	if world.pending_existing_map:
		check(world.map_switcher.actors_inside_existing(), "shrinking map waits for natural home relocation")
		world._process(0.0)
	check(world.expanded_map == next_expanded and not world.pending_existing_map, "map switch finishes through existing world tick")
	await walk_until_work()
	check((resident.home_index >= 0) == next_expanded, "map relocation preserves home assignment")
	seat = resident.foraging_point
	check(seat != null and world.interactions.study.has(seat), "map relocation uses current shared study pool")
	child.outcome = "succeeded"
	snapshot()
	check(seat.reserved_by == -1 and seat.work_tween == null and resident.forage_tween == null, "worker success releases without fictional plan progress")
	await until_departing(KEY)
	check(resident.passage_phase == "departing" and world.registry.records[KEY].currentActivity == "planning", "success uses existing exit and retains observed activity")
	await capture("exit")
	for _tick in range(1000):
		if not world.resident_manager.orca_residents.has(KEY):
			break
		await advance(0.1)
	check(not world.resident_manager.orca_residents.has(KEY), "completion walks out and removes resident")
	for terminal in ["failed", "cancelled", "remove"]:
		child.dispatchId = "plan_" + terminal
		child.outcome = "in_progress"
		snapshot()
		var key: String = "orca:" + child.dispatchId
		resident = world.resident_manager.orca_residents[key]
		resident.set_process(false)
		for _tick in range(1000):
			if resident.passage_phase.is_empty():
				break
			resident._process(0.1)
		seat = resident.foraging_point
		check(seat != null, "terminal fixture reserves")
		if terminal == "remove":
			world.resident_manager.remove_resident(key)
		else:
			child.outcome = terminal
			snapshot()
		await process_frame
		check(not world.resident_manager.orca_residents.has(key) and seat.reserved_by == -1 and seat.work_tween == null, "terminal/removal releases seat")
	print("TASK76 " + ("GUI" if gui else "HEADLESS") + " PASS checks=" + str(checks) + " Fixture; nested Orca Live NOT_TESTED")
	quit(0)
