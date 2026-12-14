extends "res://tests/test_idle_live_life_intent_world.gd"

const Room := preload("res://scripts/idle_game/idle_ramen_room.gd")


func _run() -> void:
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	var world := _spawn()
	world.environment_elapsed_offset = 200.0 - world.game_seconds
	var helper: int = world.resident_states.find_custom(func(state: Dictionary): return state.id == "shisa")
	_start_on_approach(world, helper, 33)
	_start_on_approach(world, 0, 36)
	for index: int in [helper, 0]:
		_check(world.request_armor_visit(index, "ramen_help" if index == helper else "ramen"), "request accepted")
		world._schedule_next_action(index)
	var min_gap := INF
	for frame in 5400:
		world.game_seconds += 1.0 / 60.0
		for index: int in [helper, 0]:
			if world.resident_states[index].phase == "travel":
				world._tick_resident(index, 1.0 / 60.0)
		var guest_body: Node2D = world.resident_nodes[0]
		var helper_body: Node2D = world.resident_nodes[helper]
		if guest_body.visible and helper_body.visible:
			min_gap = minf(min_gap, (guest_body.position + guest_body.walking_lane_offset).distance_to(
				helper_body.position + helper_body.walking_lane_offset))
		if world.resident_states[0].phase == "act" and world.resident_states[helper].phase == "act":
			break
	_check(min_gap > 16 and min_gap < INF, "separate visible feet on joint approach")
	_check(world.venue_visits.snapshot().get("shisa", {}).get("phase") == "staying"
		and world.venue_visits.snapshot().get("chiikawa", {}).get("phase") == "staying", "both entrants arrive")
	world.venue_selector.select(0)
	world._open_venue_panel()
	world.game_seconds += 2.0
	world._refresh_venue_panel()
	_check(world.venue_image.texture.resource_path == Room.BACKGROUND, "new room through venue selector")
	var cook: Node2D = world.ramen_counter_staff
	_check(cook.is_visible_in_tree() and String(cook.get_meta("asset", "")).ends_with("work.png"), "working owner")
	var helper_sprite: AnimatedSprite2D
	var guest_sprite: AnimatedSprite2D
	for actor: AnimatedSprite2D in world.venue_actors:
		if actor.get_meta("resident_id") == "shisa":
			helper_sprite = actor
		elif actor.get_meta("resident_id") == "chiikawa":
			guest_sprite = actor
	_check(is_instance_valid(helper_sprite) and is_instance_valid(guest_sprite), "both residents drawn")
	if is_instance_valid(helper_sprite) and is_instance_valid(guest_sprite):
		_check(helper_sprite.animation == Room.SERVE, "original bowl service clip")
		_check(guest_sprite.animation == &"clip_ramen_dining_S", "Chiikawa has noodles at the counter")
		_check(guest_sprite.position == Room.seat_center(0), "assigned guest stool")
		var panel: PanelContainer = world.venue_panel
		for dimensions: Vector2i in [Vector2i(800, 500), Vector2i(1440, 810)]:
			root.size = dimensions
			world._layout_hud()
			panel.show_full_room()
			for multiplier: float in [1.0, 1.5, 2.25, 3.0]:
				for frame in 3: await process_frame
				panel._zoom_at(multiplier, panel.stage.size * 0.5)
				var visible_area: Rect2 = panel.stage.get_global_rect()
				var heads := [cook.position - Vector2(0, 89), helper_sprite.position - Vector2(0, 15), guest_sprite.position - Vector2(0, 12)]
				for head: Vector2 in heads:
					_check(visible_area.has_point(world.venue_image.get_global_transform() * head), "face in viewport")
				var args := OS.get_cmdline_user_args()
				if not args.is_empty() and DisplayServer.get_name() != "headless":
					RenderingServer.force_draw()
					var filename := "room_%dx%d_%03d.png" % [dimensions.x, dimensions.y, roundi(100 * multiplier)]
					_check(root.get_texture().get_image().save_png(args[0].path_join(filename)) == OK, filename)
	# Departures must release only the corresponding reservation.
	world._finish_action(0)
	_check(world.resident_nodes[0].visible and not world.resident_nodes[helper].visible, "guest leaves independently")
	world._finish_action(helper)
	_check(world.resident_nodes[helper].visible and world.venue_visits.snapshot().is_empty(), "helper leaves independently")
	await _check_momonga_dining()
	_check_door_passing()
	print("RAMEN ROOM %d/%d min visible feet %.2fpx" % [checks - failures, checks, min_gap])
	_dispose(world)
	quit(1 if failures else 0)


func _check_momonga_dining() -> void:
	var world := _spawn()
	world.environment_elapsed_offset = 200.0 - world.game_seconds
	var momonga: int = world.resident_states.find_custom(func(state: Dictionary): return state.id == "momonga")
	_start_on_approach(world, momonga, 36)
	_check(world.request_armor_visit(momonga, "ramen"), "Momonga accepts a ramen visit")
	world._schedule_next_action(momonga)
	_check(_arrive(world, momonga, "eat"), "Momonga walks to the customer entrance")
	world.venue_selector.select(0)
	world._open_venue_panel()
	var diners: Array = world.venue_actors.filter(func(sprite): return sprite.get_meta("resident_id") == "momonga")
	_check(diners.size() == 1 and diners[0].animation == &"clip_momonga_v1_ramen_S", "Momonga uses his noodle clip in the shop")
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name() != "headless":
		for frame in 3: await process_frame
		RenderingServer.force_draw()
		_check(root.get_texture().get_image().save_png(args[0].path_join("momonga-ramen.png")) == OK, "captures Momonga's ramen pose")
	world._finish_action(momonga)
	_dispose(world)


func _check_door_passing() -> void:
	var world := _spawn()
	world.environment_elapsed_offset = 200.0 - world.game_seconds
	var helper: int = world.resident_states.find_custom(func(state: Dictionary): return state.id == "shisa")
	_start_on_approach(world, helper, 33)
	_start_on_approach(world, 0, 36)
	world.request_armor_visit(0, "ramen")
	world._schedule_next_action(0)
	_check(_arrive(world, 0, "eat"), "guest walks in before shift change")
	world.request_armor_visit(helper, "ramen_help")
	world._schedule_next_action(helper)
	var guest_exited := false
	var min_gap := INF
	var both_moving := 0
	for frame in 5400:
		world.game_seconds += 1.0 / 60.0
		var incoming: Node2D = world.resident_nodes[helper]
		var outgoing: Node2D = world.resident_nodes[0]
		if not guest_exited and incoming.position.distance_to(world.resident_states[helper].goal) < 150:
			world._finish_action(0)
			world._schedule_next_action(0, "rest")
			guest_exited = true
		if guest_exited and world.resident_states[0].phase == "travel":
			world._tick_resident(0, 1.0 / 60.0)
		world._tick_resident(helper, 1.0 / 60.0)
		if guest_exited and incoming.visible and outgoing.visible and world.resident_states[0].phase == "travel":
			both_moving += 1
			min_gap = minf(min_gap, (incoming.position + incoming.walking_lane_offset).distance_to(
				outgoing.position + outgoing.walking_lane_offset))
		if world.venue_visits.snapshot().get("shisa", {}).get("phase") == "staying":
			break
	_check(both_moving > 0 and min_gap > 16, "incoming helper and outgoing guest pass with foot clearance")
	_check(world.venue_visits.snapshot().get("shisa", {}).get("phase") == "staying"
		and not world.venue_visits.snapshot().has("chiikawa"), "door handoff completes")
	world.venue_selector.select(0)
	world._open_venue_panel()
	var initial_materials: int = world.materials
	world.live_sessions.on_connection(true)
	world.live_sessions.on_snapshot([])
	world.live_sessions.preferences["codex:ramen-room"] = helper
	_session(world, "ramen-room", false)
	_check(String(world.resident_states[helper].phase).begins_with("live_")
		and not world.venue_visits.snapshot().has("shisa") and world.resident_nodes[helper].visible,
		"active AI takes the helper from the shop and releases the service place")
	_check(world.venue_actors.is_empty() and world.materials == initial_materials,
		"interrupted visit clears its room sprite without generating materials")
	print("Door handoff: %d joint frames, %.2fpx minimum" % [both_moving, min_gap])
	_dispose(world)


func _start_on_approach(world: Node, index: int, point_id: int) -> void:
	var point: Vector2 = world.path_graph.get_point_position(point_id)
	world.resident_nodes[index].position = point
	world.resident_states[index].position = point
	world.resident_states[index].goal_id = point_id
