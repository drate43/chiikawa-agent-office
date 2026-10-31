extends SceneTree

const CANDIDATE := "res://assets/candidates/momonga_front_poc/front_reference_S.png"
const HASH := "ad68e53a6ec839668c6f033c9531fdd5d607b55679d2eac5492322ab6acc3a3e"
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(900, 600)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.guest_visitors.allow_legacy_guest_demo = true
	world.guest_visitors.setup_rest_guest()
	world.guest_visitors.allow_legacy_guest_demo = true
	world.guest_visitors.setup_rest_guest()
	world.live_bridge.set_process(false)
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	for _frame in range(6):
		await physics_frame
	_check(world.WORLD_SIZE == Vector2i(2048, 1152), "existing map dimensions")
	_check(world.guest_visitors.momonga_guest == null and world.get_node_or_null("MomongaGuest") == null, "ordinary startup has no Momonga")
	_check(not ResourceLoader.has_cached(CANDIDATE), "ordinary runtime has not loaded candidate resource")
	_check(main.find_child("MomongaGuestDemo", true, false) != null, "debug demo button")
	# Capture fixture only: put the existing cast in the same frame without changing runtime slots/routes.
	for index in range(3):
		world.cast.assign_agent_state(index, "idle")
		world.controllers[index].set_physics_process(false)
		world.controllers[index].set_process(false)
		world.agents[index].set_physics_process(false)
		world.agents[index].position = world.ZONES["rest"] + Vector2(-180 + index * 140, -25)
	world.village_view_mode = true
	world.control_panel.update_village_panels()
	world.camera.position = world.ZONES["rest"] + Vector2(0, -65)
	world.camera.zoom = Vector2.ONE
	world.camera.force_update_scroll()
	world.day_night.set_phase(0.50)
	world.guest_visitors.update_rest_guest()
	var record_keys: Array = world.registry.records.keys()
	await _capture(world, "before")
	world.guest_visitors.start_momonga_guest_demo()
	var guest: Node2D = world.guest_visitors.momonga_guest
	_check(guest != null and not guest is CharacterBody2D and guest.get_script() == null, "fixed non-agent visitor")
	if guest == null:
		main.free()
		quit(1)
		return
	var sprite: Sprite2D = guest.get_node("Sprite")
	var label: Label = guest.get_node("GuestLabel")
	var source := Image.load_from_file(ProjectSettings.globalize_path(CANDIDATE))
	_check(FileAccess.get_sha256(CANDIDATE) == HASH and sprite.texture.get_image().get_data() == source.get_data(), "exact unchanged source pixels")
	_check(sprite.scale == Vector2.ONE and sprite.rotation == 0.0 and guest.scale == Vector2.ONE, "1:1 whole sprite")
	_check(world.ZONE_INFO["rest"].bounds.has_point(guest.position) and world.guest_visitors.rest_guest.visible, "both guests visible in rest zone")
	_check(label.text.contains("미승인") and label.mouse_filter == Control.MOUSE_FILTER_IGNORE, "unapproved click-through label")
	_check(not world.input_router.select_actor_at(guest.global_position + sprite.position), "no agent/Worker selection")
	var anchor := guest.position
	world.guest_visitors.update_guest_bob(guest, 1.5)
	_check(is_equal_approx(sprite.position.y, -49.65) and sprite.position.x == 0.0, "vertical bob amplitude 0.35 pixels")
	world.guest_visitors.update_guest_bob(guest, 4.5)
	_check(is_equal_approx(sprite.position.y, -50.35), "opposite bob phase")
	var bob_start: float = world.guest_visitors.momonga_demo_elapsed
	for _frame in range(12):
		await process_frame
	_check(world.guest_visitors.momonga_demo_elapsed > bob_start and absf(sprite.position.y + 50.0) <= 0.35 and guest.position == anchor, "actual process advances bob at fixed anchor")
	world.guest_visitors.start_momonga_guest_demo()
	_check(world.guest_visitors.momonga_guest == guest and world.find_children("MomongaGuest", "Node2D", false, false).size() == 1, "repeated start keeps singleton")
	_check(world.agents.size() == 8 and world.controllers.size() == 8 and world.CHARACTER_CAST.size() == 8 and world.actor_keys.size() == 8, "eight cast slots unchanged")
	_check(world.interactions["rest"].size() == int(world.ZONE_INFO["rest"].interactionSlots), "rest reservations unchanged")
	_check(world.registry.records.keys() == record_keys and world.registry.histories.size() == 8 and world.agent_slots.live_records.is_empty() and world.live_sessions.is_empty() and world.agent_slots.orca_workers.is_empty() and world.orca_slots.is_empty() and world.resident_manager.orca_residents.is_empty(), "no new bridge/Worker/monitor records")
	await _capture(world, "visible")
	var old_guest: WeakRef = weakref(guest)
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	world._unhandled_input(escape)
	await process_frame
	_check(world.guest_visitors.momonga_guest == null and old_guest.get_ref() == null and not world.guest_visitors.rest_guest.visible, "Escape removes Momonga and restores Kurimanju lifecycle")
	await _capture(world, "after")
	for _repeat in range(3):
		world.guest_visitors.start_momonga_guest_demo()
		world.guest_visitors.stop_momonga_guest_demo()
		await process_frame
	_check(world.get_node_or_null("MomongaGuest") == null, "repeated demo exits remove nodes")
	world.guest_visitors.start_momonga_guest_demo()
	var teardown_guest: WeakRef = weakref(world.guest_visitors.momonga_guest)
	main.free()
	_check(teardown_guest.get_ref() == null, "scene teardown removes visitor")
	_check(FileAccess.get_sha256(CANDIDATE) == HASH, "source hash unchanged after tests")
	print("MOMONGA GUEST %s: 900x600; startup isolation, exact pixels, fixed anchor, 0.35px bob, eight cast slots, Kurimanju coexistence, no Worker records, singleton, Escape/repeated exit/teardown" % ("PASS" if failures == 0 else "FAIL"))
	quit(1 if failures else 0)


func _capture(world: Node, phase: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	world.status_label.text = "개발용 방문 데모 · Mock 캐스트 8명 + 쿠리만쥬 + 모몽가\n미승인 정면 후보 · %s · Live 세션 없음" % phase
	for _frame in range(3):
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := "/private/tmp/momonga-guest-%s.png" % phase
	_check(image.get_size() == Vector2i(900, 600) and DisplayServer.window_get_size() == Vector2i(900, 600), "actual GUI and capture 900x600")
	_check(image.save_png(path) == OK, "GUI capture " + path)
	print("MOMONGA GUI CAPTURE: " + path)


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("MOMONGA GUEST FAIL: " + message)
