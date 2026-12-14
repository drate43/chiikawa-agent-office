extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("IDLE VENUE WORLD FAIL: " + message)


func _run() -> void:
	var path := "/private/tmp/idle-venue-world-%d.json" % OS.get_process_id()
	var village := SCENE.instantiate()
	village.save_path = path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	var initial: Dictionary = village.game_snapshot()
	var diner_id: int = int(village.content.activities.eat.approaches[0])
	var helper_id: int = int(village.content.activities.ramen_help.approaches[0])
	_check(diner_id != helper_id and village.path_graph.are_points_connected(33, helper_id)
		and village.path_graph.get_point_position(diner_id).distance_to(village.path_graph.get_point_position(helper_id)) > 90.0,
		"Shisa has a service-side approach separate from the guest entrance")

	var state: Dictionary = village.resident_states[0]
	state.action = "eat"
	state.phase = "travel"
	state.route = PackedVector2Array([village.resident_nodes[0].position])
	state.route_index = 0
	state.goal_id = 35
	village.resident_states[0] = state
	village._tick_resident(0, 0.25)
	_check(village.venue_visits.snapshot().has("chiikawa") and
		village.venue_visits.snapshot().chiikawa.phase == "staying", "ramen arrival owns a seat")
	_check(not village.resident_nodes[0].visible, "resident is inside instead of doubled outside")
	_check(village.venue_visits.reserve("hachiware", "home", "home_hachiware", 1) == 0
		and village.venue_visits.arrive("hachiware"), "home occupancy starts at arrival")
	village._refresh_presentation_visibility()
	_check(not village.resident_nodes[1].visible, "a resident in a visible house is represented by its occupancy cue")
	village.venue_visits.cancel("hachiware")
	village._refresh_presentation_visibility()
	_check(village.resident_nodes[1].visible, "leaving the house restores the outdoor resident")
	village._open_venue_panel()
	_check("치이카와" in village.venue_caption.text and village.venue_image.texture != null,
		"Ramen room shows the real occupant")
	_check(village.venue_actors.size() == 1 and village.venue_actors[0].sprite_frames != null and
		village.venue_actors[0].sprite_frames.get_frame_texture(village.venue_actors[0].animation, 0).get_height() == 512,
		"the occupied room renders the resident using a detailed action clip")
	village.venue_actors[0].set_frame_and_progress(3, 0.35)
	village._refresh_venue_panel()
	_check(village.venue_actors[0].frame == 3 and is_equal_approx(village.venue_actors[0].frame_progress, 0.35),
		"refreshing a visit preserves the current bite")
	village._update_venue_staff()
	_check(village.ramen_counter_staff.get_meta("asset", "").ends_with("welcome.png"),
		"an arrived guest sees a brief welcome at the indoor counter")
	village.game_seconds += 1.0
	village._update_venue_staff()
	_check(village.venue_staff_sprites.ramen.get_meta("asset", "").ends_with("work.png"),
		"ramen staff reacts to an actual staying visit")
	village._finish_action(0)
	village._update_venue_staff()
	_check(village.venue_visits.snapshot().is_empty() and village.resident_nodes[0].visible,
		"completed visit releases the seat and returns outside")
	_check(village.venue_actors.is_empty() and village.venue_staff_sprites.ramen.get_meta("asset", "").ends_with("idle.png"),
		"room actor and staff reaction clear after departure")
	_check(village.venue_staff_sprites.ramen.modulate.a == 0.0 and village.ramen_counter_clip.visible
		and village.ramen_counter_staff.get_meta("asset", "").ends_with("idle.png"),
		"normal ramen staff stays behind the indoor counter and clears the doorway")
	_check(village.venue_staff_sprites.labor.modulate.a == 0.0 and village.labor_counter_clip.visible,
		"the labor clerk appears through the service window")
	var helper_index: int = village.resident_states.find_custom(func(resident: Dictionary) -> bool: return resident.id == "shisa")
	var helper: Dictionary = village.resident_states[helper_index]
	helper.action = "ramen_help"
	village.venue_visits.reserve("shisa", "ramen", "ramen_helper", 1)
	village.venue_visits.arrive("shisa")
	village._refresh_venue_panel()
	_check(not helper.has("ramen_greet_until"), "the helper waits quietly in an empty shop")
	var counter_animation: StringName = village.venue_actors[0].animation
	village.venue_visits.reserve("chiikawa", "ramen", "ramen_main", 1)
	village.venue_visits.arrive("chiikawa")
	village._refresh_venue_panel()
	var first_greeting := float(helper.get("ramen_greet_until", 0.0))
	_check(first_greeting > village.game_seconds, "an arriving guest triggers one helper response")
	var helper_actor: AnimatedSprite2D = village.venue_actors.filter(
		func(actor: Node2D) -> bool: return actor.get_meta("resident_id") == "shisa")[0]
	_check(helper_actor.animation in [&"idle_E", &"idle_W"], "the visible helper turns toward the guest")

	village.game_seconds += 0.25
	village._refresh_venue_panel()
	_check(float(helper.get("ramen_greet_until", 0.0)) == first_greeting,
		"panel refresh does not restart the helper's greeting")
	village.game_seconds = first_greeting + 0.1
	village._refresh_venue_panel()
	helper_actor = village.venue_actors.filter(
		func(actor: Node2D) -> bool: return actor.get_meta("resident_id") == "shisa")[0]
	_check(helper_actor.animation == counter_animation, "the helper returns to their counter pose after greeting")
	village.venue_visits.cancel("chiikawa")
	village.venue_visits.cancel("shisa")
	village._refresh_venue_panel()
	var after: Dictionary = village.game_snapshot()
	_check(int(after.materials) == int(initial.materials), "room view does not create materials")
	village.venue_selector.select(village.content.residents.size() + 1)
	village._refresh_venue_panel()
	_check(village.pochette_request_row.visible and village.pochette_request_row.get_child_count() == 8,
		"the shop panel can request a visit from any current resident")
	var customer: Node2D = village.resident_nodes[1]
	customer.position = village.path_graph.get_point_position(village.content.activities.pochette_visit.approaches[0])
	customer.play_action("look", village._action_facing(customer.position, "pochette_visit"))
	_check(village.venue_visits.reserve("hachiware", "pochette", "pochette_main", 1) == 0
		and village.venue_visits.arrive("hachiware"), "Shopper reaches the stall")
	village._refresh_venue_panel()
	var booth: Rect2 = village.armor_hub.booth_rect("pochette")
	var zoomed: AnimatedSprite2D = village.venue_actors[0]
	_check(zoomed.animation == customer.sprite.animation and zoomed.flip_h == customer.sprite.flip_h
		and is_equal_approx(zoomed.position.x - 252.0, 2.0 * (customer.position.x - booth.get_center().x)),
		"The same customer faces the same garments from the same side at both scales")
	village.venue_visits.cancel("hachiware")
	village._refresh_venue_panel()
	village.pochette_request_row.get_child(0).pressed.emit()
	_check(village.armor_requests.current("chiikawa").get("staff_id") == "pochette", "the shop button accepts a tracked visit request")
	village.queue_free()
	await process_frame
	for suffix in ["", ".tmp", ".bak"]:
		DirAccess.remove_absolute(path + suffix)
	print("IDLE VENUE WORLD: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
