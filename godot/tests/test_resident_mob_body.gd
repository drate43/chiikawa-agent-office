extends SceneTree
# Temporary residents wear the background resident body (ambient_villager_actor.gd): eight-direction
# walk clips that follow real movement, booth-free stroll stops, a short prop reaction, an optional
# event-audience role through ambient_villagers.claim_observer, and the sub-session rules unchanged.
const DIRECTIONS := {"E": Vector2(1, 0), "SE": Vector2(1, 1), "S": Vector2(0, 1), "SW": Vector2(-1, 1),
	"W": Vector2(-1, 0), "NW": Vector2(-1, -1), "N": Vector2(0, -1), "NE": Vector2(1, -1)}
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("RESIDENT MOB BODY FAIL: " + message)


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	var world = main.get_node("World")
	world.map_settings_path = "/private/tmp/resident-mob-body-%d.cfg" % OS.get_process_id()
	root.add_child(main)
	world.live_bridge.set_process(false)
	world.map_switcher.apply_map_comparison(true, false)
	for _frame in range(10):
		await physics_frame
	var run := {"id": "run_mob_body", "workers": [
		{"dispatchId": "mob_parent", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"},
		{"dispatchId": "mob_child", "parentDispatchId": "mob_parent", "workerState": "ready", "outcome": "in_progress", "activity": "unknown"}]}
	for filler in range(1, world.CHARACTER_CAST.size()):
		run.workers.append({"dispatchId": "mob_filler_%d" % filler, "workerState": "ready", "outcome": "in_progress", "activity": "unknown"})
	world.agent_slots.on_orca_snapshot([run], "connected")
	var key := "orca:mob_child"
	_check(world.resident_manager.orca_residents.has(key), "full cast did not make the child a temporary resident")
	if failures > 0:
		quit(1)
		return
	var resident = world.resident_manager.orca_residents[key]
	var ambient = world.ambient_villagers
	resident.set_process(false)
	for _tick in range(2000):
		if resident.passage_phase.is_empty():
			break
		resident._process(0.1)
	_check(resident.passage_phase.is_empty(), "arrival passage did not finish")
	_check(resident.directional_frames_available and resident.collision_layer == 0, "resident lacks the 8-direction body or became a blocking body")
	_check(resident.status_label.visible and resident.status_label.text.begins_with("임시 주민"), "session marker label missing: " + resident.status_label.text)

	# 1. Every heading plays its own walk clip, then the matching idle when it stops.
	resident.set_strolling(false)
	for direction in DIRECTIONS:
		resident.route = PackedVector2Array([resident.position + DIRECTIONS[direction].normalized() * 40.0])
		resident._process(0.1)
		_check(resident.facing == direction and resident.sprite.animation == "walk_" + direction and resident.sprite.visible, "heading %s showed %s/%s" % [direction, resident.facing, resident.sprite.animation])
		for _tick in range(10):
			resident._process(0.1)
		_check(resident.route.is_empty() and resident.sprite.animation == "idle_" + direction, "stop after %s showed %s" % [direction, resident.sprite.animation])

	# 2. Stroll stops never land inside a shop booth (+20 px), even when home sits beside one.
	var staff: Vector2 = world.world_events._staff_position("ramen_armor")
	var saved_anchor: Vector2 = resident.stroll_anchor
	var saved_bounds: Rect2 = resident.stroll_bounds
	var saved_position: Vector2 = resident.position
	var booth_rect := Rect2()
	for booth in world.get_node("DistrictScenery").booths:
		if booth.rect.has_point(staff + Vector2(30, -40)):
			booth_rect = booth.rect
	# Home on the booth's left wall: about half of the 70 px stroll circle lies under the booth art.
	resident.stroll_anchor = Vector2(booth_rect.position.x - 10.0, booth_rect.get_center().y)
	resident.stroll_bounds = Rect2(resident.stroll_anchor - Vector2(90, 90), Vector2(180, 180))
	resident.position = resident.stroll_anchor
	_check(booth_rect.has_area() and ambient.in_booth(resident.stroll_anchor, 20.0), "fixture anchor is not against the ramen booth")
	var picked := 0
	for _attempt in range(300):
		var destination: Vector2 = resident._stroll_destination()
		if destination != Vector2.INF:
			picked += 1
			_check(not ambient.in_booth(destination, 20.0), "stroll stop %s inside a booth" % destination)
	_check(picked > 0, "no stroll stop outside the booth was found")
	resident.stroll_anchor = saved_anchor
	resident.stroll_bounds = saved_bounds
	resident.position = saved_position

	# 3. A stroll leg that ends at a prop approach poses toward it for the usual 2-4 s stop.
	var prop_node: Node2D
	for child in world.get_children():
		if child.get_script() == preload("res://scripts/village_prop.gd") and child.has_method("react_to_ambient"):
			prop_node = child
			break
	resident.set_strolling(true)
	resident.route = PackedVector2Array([resident.position + Vector2(30, 0)])
	resident.interaction_target = resident.position + Vector2(30, -60)
	resident.interaction_kind = "bush"
	resident.interaction_prop = prop_node
	for _tick in range(10):
		resident._process(0.1)
		if resident.interacting:
			break
	_check(resident.interacting and resident.pause_remaining >= 1.8 and resident.pause_remaining <= 4.0 and resident.facing == "N", "prop reaction missing or too long: %s %.1f %s" % [resident.interacting, resident.pause_remaining, resident.facing])
	resident.pause_remaining = 0.05
	resident._process(0.1)
	_check(not resident.interacting, "prop pose outlived the stop")

	# 4. A strolling resident can be an event audience: it stands and faces the origin.
	resident.route.clear()
	resident.pause_remaining = 3.0
	var origin: Vector2 = resident.global_position + Vector2(-50, 0)
	var observer = ambient.claim_observer(resident.global_position, 1.0)
	_check(observer == resident and resident.observing, "strolling resident was not claimable as audience")
	resident.observer_origin = origin
	var watched_from: Vector2 = resident.position
	for _tick in range(80):
		resident._process(0.1)
	_check(resident.position == watched_from and resident.facing == "W", "audience resident walked away or did not face the origin")
	# 5. Real work wins: the observed activity releases the audience and keeps the sub rules.
	var working := run.duplicate(true)
	working.workers[1].activity = "coding"
	working.workers[1].workerState = "running"
	world.agent_slots.on_orca_snapshot([working], "connected")
	_check(not resident.observing and not ambient.claimed.has(resident), "work did not release the audience resident")
	_check(resident.foraging_enabled and resident.zone_name == "meadow" and not resident.strolling, "coding resident did not go weeding as before")
	ambient.release_observer(resident)
	resident.set_foraging(false)
	resident.route.clear()
	# A resident at work is never offered to an event.
	_check(ambient.claim_observer(resident.global_position, 1.0) != resident, "working resident was claimed as audience")
	ambient.claimed.clear()
	if failures == 0:
		print("RESIDENT MOB BODY PASS: 8-direction walk/idle clips, booth-free stroll stops, short prop reaction, event audience release on work, coding rule kept")
	quit(0 if failures == 0 else 1)
