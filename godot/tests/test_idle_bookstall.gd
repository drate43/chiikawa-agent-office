extends "res://tests/test_idle_canon_places_world.gd"

const SHOP := "bookshop_visit"


func _run() -> void:
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	var world := _spawn("full")
	var owner: int = world.resident_states.find_custom(func(state): return state.id == "kani")
	var buyer: int = world.resident_states.find_custom(func(state): return state.id == "hachiware")
	world.venue_selector.select(world.resident_states.size() + 3)
	world._open_venue_panel()
	_check(world.request_place_visit(owner, SHOP) and world.request_place_visit(buyer, SHOP),
		"selling and buying requests can coexist")
	world._schedule_next_action(owner)
	world._schedule_next_action(buyer)
	var seller_state: Dictionary = world.resident_states[owner]
	var buyer_state: Dictionary = world.resident_states[buyer]
	_check(seller_state.action == SHOP and buyer_state.action == SHOP and seller_state.goal_id != buyer_state.goal_id,
		"the owner and the customer have independent approach nodes")
	if seller_state.action != SHOP or buyer_state.action != SHOP:
		_dispose(world)
		quit(1)
		return
	_check(world._choose_goal_id(0, SHOP, true) == -1, "a second customer cannot claim the counter")
	var initial_materials: int = world.materials
	var initial_album: Dictionary = world.discovered_scenes.duplicate()
	var panel: PanelContainer = world.venue_panel
	var both := false
	var sold := false
	var owner_alone := false
	var handed := false
	var offer_frames := {}
	var captured := {}
	for frame in 900:
		world.tick_game(1.0 / 30.0)
		if panel.bookseller.visible and not panel.outdoor_guest.visible and not sold:
			owner_alone = world.resident_nodes[owner].sprite.animation == &"clip_kani_v1_sort_books_S"
		if panel.bookseller.visible and panel.outdoor_guest.visible:
			both = true
			if world.bookstall.visible:
				var seller: AnimatedSprite2D = world.resident_nodes[owner].sprite
				if seller.animation == &"clip_kani_v1_offer_S" and seller.frame == mini(7, int(world.bookstall.progress * 8)):
					offer_frames[seller.frame] = true
				handed = panel.sale_book.visible and world.resident_nodes[owner].position.distance_to(
					world.resident_nodes[buyer].position) > 70
			if world.bookstall.sold:
				sold = true
		var label := ""
		if world.bookstall.visible and world.bookstall.progress >= 0.45:
			label = "handoff"
		elif sold:
			label = "bought"
		elif both and not world.bookstall.visible:
			label = "browse"
		elif owner_alone and not both:
			label = "sorting"
		if not label.is_empty() and not captured.has(label):
			captured[label] = true
			await _capture(world, label)
		if sold and buyer_state.action != SHOP:
			break
	_check(offer_frames.size() == 8, "the passing book and Kani’s paws share all eight beats")
	_check(owner_alone and both and handed and sold, "real arrivals lead to sorting, browsing, and a visible handoff")
	_check(not panel.outdoor_guest.visible and not panel.sale_book.visible and buyer_state.action != SHOP,
		"the customer leaves after buying one book")
	_check(initial_materials == world.materials and initial_album == world.discovered_scenes,
		"a sale grants no materials or discoveries")
	_dispose(world)
	_check_interrupt("night")
	_check_interrupt("session")
	_check_autonomous()
	print("IDLE BOOKSTALL %s (%d checks)" % ["PASS" if failures == 0 else "%d FAIL" % failures, checks])
	quit(0 if failures == 0 else 1)


func _capture(world: Node, label: String) -> void:
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() == "headless" or args.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(args[0])
	root.size = Vector2i(1440, 810)
	var camera: Camera2D = world.camera_controller.camera
	camera.position_smoothing_enabled = false
	camera.zoom = Vector2(2.5, 2.5)
	camera.position = Vector2(927, 162)
	camera.force_update_scroll()
	for room: bool in [false, true]:
		world.venue_panel.visible = room
		world._update_venue_staff()
		world._layout_resident_labels()
		await process_frame
		await process_frame
		RenderingServer.force_draw()
		var suffix := "-room" if room else "-village"
		var path := args[0].path_join(label + suffix + ".png")
		_check(root.get_texture().get_image().save_png(path) == OK, "saved " + path)


func _check_interrupt(reason: String) -> void:
	var world := _spawn("full")
	var owner: int = world.resident_states.find_custom(func(state): return state.id == "kani")
	var buyer: int = world.resident_states.find_custom(func(state): return state.id == "hachiware")
	world._schedule_next_action(owner, SHOP)
	world._schedule_next_action(buyer, SHOP)
	for frame in 150:
		world.tick_game(STEP)
		if world.bookstall.visible:
			break
	_check(world.bookstall.visible, reason + " begins during the handoff")
	if reason == "night":
		world.environment_elapsed_offset = 600.0 - world.game_seconds
	else:
		world.live_sessions.on_connection(true)
		world.live_sessions.on_snapshot([])
		world.live_sessions.preferences["codex:seller"] = owner
		world.live_sessions.on_session({"key": "codex:seller", "provider": "codex", "sessionId": "seller",
			"eventSequence": 1, "lastEvent": "turn_started", "lifecycle": "running", "currentActivity": "coding",
			"connected": true, "taskProgress": {"startedAt": 1}})
	world.tick_game(STEP)
	_check(not world.bookstall.visible and not world.bookstall.sold and not world.canon_places.bookshop_open
		and _entries(world, SHOP).is_empty(), reason + " cancels the sale without credit")
	if reason == "night":
		_check(world.resident_states[owner].action == "home" and world.resident_states[buyer].action == "home",
			"the seller and reader head home for the night")
		_check(world.request_place_visit(owner, SHOP) and world._choose_next_action(owner) != SHOP
			and world.place_visit_requests.get("kani") == SHOP, "an overnight request waits until morning")
		world.environment_elapsed_offset = 0.0
		_check(world._choose_next_action(owner) == SHOP and not world.place_visit_requests.has("kani"),
			"a request can open the stall again after dawn")
	else:
		_check(String(world.resident_states[owner].phase).begins_with("live_")
			and world.resident_nodes[buyer].current_action == "bookbrowse",
			"the seller starts the session while the customer can keep browsing")
	_dispose(world)


func _check_autonomous() -> void:
	var world := SCENE.instantiate()
	world.save_path = "/private/tmp/idle-bookstall-%d.json" % OS.get_process_id()
	world.settings_path = world.save_path + ".cfg"
	world.live_bridge_enabled = false
	world.initial_map_mode = "full"
	root.add_child(world)
	world.set_process(false)
	for frame in 360:
		world.tick_game(STEP)
		if world.bookstall.sold:
			print("Autonomous sale at %.2fs to %s" % [world.game_seconds, world.bookstall.customer.character_id])
			break
	_check(world.bookstall.sold, "a fresh village opens the bookshop and sells a book without a request")
	_dispose(world)
