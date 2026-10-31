extends SceneTree

const CANDIDATE := "res://assets/candidates/kurimanju_front_poc/front_reference_S.png"
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.guest_visitors.allow_legacy_guest_demo = true
	world.guest_visitors.setup_rest_guest()
	world.guest_visitors.allow_legacy_guest_demo = true
	world.guest_visitors.setup_rest_guest()
	# Disable external input before waiting; this test never supplies Live records.
	world.live_bridge.set_process(false)
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	for _frame in range(6):
		await physics_frame
	var guest: Node2D = world.get_node_or_null("KurimanjuGuest")
	if guest == null or guest is CharacterBody2D or guest.get_script() != null or not world.ZONE_INFO["rest"].bounds.has_point(guest.position):
		_fail("Expected a fixed, non-agent guest inside the rest zone")
		return
	_check(not guest.visible and is_zero_approx(guest.modulate.a), "initial daytime is absent")
	_verify_lifecycle(world, guest)
	world.day_night.set_phase(0.60)
	world.guest_visitors.update_rest_guest()
	var sprite: Sprite2D = guest.get_node("Sprite")
	var label: Label = guest.get_node("GuestLabel")
	var source := Image.load_from_file(ProjectSettings.globalize_path(CANDIDATE))
	if FileAccess.get_sha256(CANDIDATE) != "f4a97b2200a855eaf9047c4cd240d49f47c6d5c15c253c126921a8e2bf7a77c0" or sprite.texture.get_image().get_data() != source.get_data() or sprite.scale != Vector2.ONE or not is_zero_approx(sprite.position.y + 114 - 64):
		_fail("Guest must retain the exact candidate pixels, game scale and foot pivot")
		return
	if not label.text.contains("로컬 PoC 게스트 · 미승인") or label.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		_fail("Guest label must distinguish the local unapproved PoC and pass clicks through")
		return
	if world.agents.size() != 8 or world.controllers.size() != 8 or world.CHARACTER_CAST.size() != 8 or world.actor_keys.size() != 8:
		_fail("Guest changed the eight cast agent slots")
		return
	if world.input_router.select_actor_at(guest.global_position + sprite.position):
		_fail("Guest must not open an agent or Worker monitor")
		return
	var initial_position := guest.position
	for index in range(3):
		world.controllers[index].dwell_remaining = 0.0
		world.cast.assign_agent_state(index, "idle")
		if world.controllers[index].action_point == null or world.controllers[index].zone_name != "rest":
			_fail("Existing agent rest reservations stopped working")
			return
	for _frame in range(60):
		await physics_frame
	if guest.position != initial_position or world.interactions["rest"].size() != int(world.ZONE_INFO["rest"].interactionSlots):
		_fail("Guest moved or consumed an existing rest spot")
		return
	if world.registry.records.size() != 8 or world.registry.histories.size() != 8 or not world.agent_slots.live_records.is_empty() or not world.live_sessions.is_empty() or not world.agent_slots.orca_workers.is_empty() or not world.orca_slots.is_empty() or not world.resident_manager.orca_residents.is_empty():
		_fail("Guest created monitoring or Worker records")
		return
	for key in world.registry.records:
		if not key.begins_with("mock:") or world.registry.status(key) == "completed":
			_fail("Guest invented a Live session or task completion")
			return
	print("REST GUEST PASS: unchanged cup pixels, fixed rest-zone guest, local PoC label, eight agent slots, intact rest reservations, no invented monitoring records or completion")
	if DisplayServer.get_name() != "headless":
		# GUI-only framing; production camera, routes and dashboard are untouched.
		world.camera.position = world.ZONES["rest"] + Vector2(0, -65)
		world.camera.zoom = Vector2.ONE
		world.camera.force_update_scroll()
		world.status_label.text = "GUI 테스트 fixture · Mock 캐스트 8명 / Live 세션 없음\n쿠리만쥬는 로컬 PoC 게스트이며 Worker가 아닙니다."
		for sample in [["before", 0.50], ["visible", 0.60], ["after", 0.90]]:
			world.day_night.set_phase(sample[1])
			world.guest_visitors.update_rest_guest()
			world.status_label.text = "GUI 테스트 fixture · Mock 캐스트 8명 / Live 세션 없음\n쿠리만쥬 로컬 PoC · %s · 게임 위상 %.2f" % [sample[0], sample[1]]
			for _frame in range(3):
				await process_frame
			await RenderingServer.frame_post_draw
			var capture: String = "/private/tmp/kurimanju-lifecycle-%s.png" % sample[0]
			_check(root.get_texture().get_image().save_png(capture) == OK, "actual GUI capture " + capture)
			print("REST GUEST GUI CAPTURE: " + capture)
	var old_guest: WeakRef = weakref(guest)
	main.free()
	_check(old_guest.get_ref() == null, "scene teardown releases guest")
	var restarted: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(restarted)
	var restarted_world = restarted.get_node("World")
	restarted_world.guest_visitors.allow_legacy_guest_demo = true
	restarted_world.guest_visitors.setup_rest_guest()
	restarted_world.live_bridge.set_process(false)
	_check(restarted_world.find_children("KurimanjuGuest", "Node2D", false, false).size() == 1 and not restarted_world.guest_visitors.rest_guest.visible, "scene restart has one initially hidden guest")
	restarted.free()
	if failures == 0:
		print("REST GUEST LIFECYCLE PASS: initial phase, fades, wrap/reentry, phase jumps, zero/large delta, singleton/restart, missing candidate, unchanged agents and rest behavior")
	quit(1 if failures else 0)


func _fail(message: String) -> void:
	push_error("REST GUEST FAIL: " + message)
	quit(1)


func _verify_lifecycle(world: Node, guest: Node2D) -> void:
	var cycle = world.day_night
	var sprite: Sprite2D = guest.get_node("Sprite")
	var anchor := guest.position
	for sample in [[0.55, 0.0], [0.55 + 1.0 / 720.0, 0.5], [0.60, 1.0], [0.85 - 1.0 / 720.0, 0.5], [0.85, 0.0], [0.99, 0.0], [0.0, 0.0], [0.60, 1.0]]:
		cycle.set_phase(sample[0])
		world.guest_visitors.update_rest_guest()
		_check(is_equal_approx(guest.modulate.a, sample[1]), "phase envelope %.6f" % sample[0])
	cycle.set_phase(0.601)
	world.guest_visitors.update_rest_guest()
	_check(absf(sprite.position.y + 50.0) > 0.01 and absf(sprite.position.y + 50.0) <= 0.35 and sprite.scale == Vector2.ONE and sprite.rotation == 0.0 and guest.position == anchor, "subtle whole-sprite drift preserves fixed anchor/scale/rotation")
	var still_position := sprite.position
	cycle._process(0.0)
	world.guest_visitors.update_rest_guest()
	_check(sprite.position == still_position, "zero delta holds pose")
	cycle.cycling = true
	cycle._process(cycle.CYCLE_SECONDS * 100.0)
	world.guest_visitors.update_rest_guest()
	_check(is_equal_approx(cycle.phase, 0.601) and is_equal_approx(guest.modulate.a, 1.0), "large delta resolves current phase")
	cycle._process(cycle.CYCLE_SECONDS * 0.30)
	world.guest_visitors.update_rest_guest()
	_check(not guest.visible, "large jump outside visit hides guest")
	cycle.set_phase(0.54)
	cycle.cycling = true
	cycle._process(cycle.CYCLE_SECONDS * 0.06)
	world.guest_visitors.update_rest_guest()
	_check(guest.visible and is_equal_approx(guest.modulate.a, 1.0), "elapsed game time enters visit")
	cycle._process(cycle.CYCLE_SECONDS * 0.26)
	world.guest_visitors.update_rest_guest()
	_check(not guest.visible, "elapsed game time exits visit")
	cycle._process(cycle.CYCLE_SECONDS * 0.74)
	world.guest_visitors.update_rest_guest()
	_check(guest.visible and is_equal_approx(guest.modulate.a, 1.0), "next game cycle reenters visit")
	world.guest_visitors.rest_guest_start_phase = 0.90
	world.guest_visitors.rest_guest_end_phase = 0.10
	for sample in [[0.95, true], [0.0, true], [0.05, true], [0.10, false], [0.50, false]]:
		cycle.set_phase(sample[0])
		world.guest_visitors.update_rest_guest()
		_check(guest.visible == sample[1], "configurable window across midnight %.2f" % sample[0])
	world.guest_visitors.rest_guest_start_phase = 0.55
	world.guest_visitors.rest_guest_end_phase = 0.85
	for index in range(40):
		cycle.set_phase(0.60 if index % 2 == 0 else 0.90)
		world.guest_visitors.setup_rest_guest()
		_check(world.guest_visitors.rest_guest == guest and world.find_children("KurimanjuGuest", "Node2D", false, false).size() == 1, "rapid phases retain singleton")
	var isolated = load("res://scripts/village_world.gd").new()
	isolated.day_night = load("res://scripts/village_day_night.gd").new()
	isolated.guest_visitors = load("res://scripts/guest_visitors.gd").new()
	isolated.guest_visitors.world = isolated
	isolated.guest_visitors.allow_legacy_guest_demo = true
	isolated.guest_visitors.setup_rest_guest("res://assets/candidates/missing-guest.png")
	isolated.guest_visitors.update_rest_guest()
	_check(isolated.guest_visitors.rest_guest == null and isolated.get_child_count() == 0, "missing candidate gracefully absent")
	isolated.day_night.set_phase(0.60)
	isolated.guest_visitors.setup_rest_guest()
	_check(isolated.guest_visitors.rest_guest.visible and is_equal_approx(isolated.guest_visitors.rest_guest.modulate.a, 1.0), "initial inside-window setup resolves immediately")
	isolated.day_night.free()
	isolated.guest_visitors.free()
	isolated.free()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("REST GUEST FAIL: " + message)
