extends "res://tests/test_idle_interior_zoom.gd"


# Clear rectangles inside the rendered bedding, excluding folded quilts and trim.
const BEDDING := {
	"chiikawa": Rect2(125, 215, 125, 54),
	"hachiware": Rect2(252, 175, 114, 54),
	"usagi": Rect2(193, 191, 84, 60),
	"shisa": Rect2(176, 179, 66, 68),
	"kani": Rect2(340, 197, 94, 76),
	"rakko": Rect2(258, 207, 88, 68),
	"kurimanju": Rect2(134, 196, 100, 69),
	"momonga": Rect2(218, 209, 72, 68),
}


func _run() -> void:
	var world := VILLAGE.instantiate()
	world.save_path = "/tmp/idle-facilities-%d.json" % OS.get_process_id()
	world.settings_path = world.save_path + ".cfg"
	world.live_bridge_enabled = false
	root.add_child(world)
	world.set_process(false)
	world.set_physics_process(false)
	root.size = Vector2i(1440, 810)
	var homes: int = world.content.residents.size()
	var panel: PanelContainer = world.venue_panel
	var places := {"ramen": 0, "pochette": homes + 1, "labor": homes + 2,
		"bookshop_visit": homes + 3, "exam_study": homes + 4}
	for i in homes:
		places[String(world.content.residents[i].id)] = i + 1
	for id: String in places:
		world.venue_selector.select(places[id])
		world._open_venue_panel()
		for frame in 3: await process_frame
		var plate: Texture2D = world.venue_image.texture
		_check(panel.visible and plate != null, "Entered " + id)
		var key := id + "_room" if places[id] in range(1, homes + 1) else id
		_check(plate != null and plate.resource_path == "res://assets/candidates/v2_interior_models/%s.png" % key,
			"Correct Blender scene for " + id)
		_check(plate != null and plate.get_size() == panel.ROOM_SIZE * 4.0, "Full room resolution for " + id)
		if id in ["labor", "pochette", "bookshop_visit"]:
			_check(world.venue_image.texture == panel.facility_plate(id), "Exterior art matches " + id)
		_check(panel.clerk_clip.visible == (id in ["labor", "pochette"]), "Only staffed booths show the clerk " + id)
		if id == "labor":
			_check(panel.clerk.texture == world.labor_counter_staff.sprite.sprite_frames.get_frame_texture("idle_S", 0),
				"Labor window follows the clerk in the village")
			world.labor_counter_clip.hide()
			panel.sync_desk(world.armor_hub, world.labor_counter_clip, world.labor_counter_staff, world.pochette_seated_actor)
			_check(not panel.clerk_clip.visible, "Clerk leaves an empty desk during an outdoor event")
			world._update_venue_staff()
			_check(panel.clerk_clip.visible, "Clerk returns to the same open panel")
		if id == "pochette":
			_check(panel.clerk.texture == world.pochette_seated_actor.texture, "Seated merchant matches the market")
		var fitted: Vector2 = world.venue_image.get_global_rect().size
		await _capture(id + "_1x")
		for step in 3:
			_click(root, panel.zoom_in.get_global_rect().get_center())
		_check(world.venue_image.get_global_rect().size.is_equal_approx(fitted * 3.0), "Actual 3x " + id)
		await _capture(id + "_3x")
		_click(root, panel.zoom_out.get_global_rect().get_center())
		_check(is_equal_approx(panel.zoom, 2.25), "Reversible top zoom step " + id)
		_click(root, panel.close_button.get_global_rect().get_center())
		_check(not panel.visible, "Exited " + id)
	# Open each home before nightfall, then let the same panel cross both boundaries.
	for i in homes:
		var actor: Node2D = world.resident_nodes[i]
		var state: Dictionary = world.resident_states[i]
		state.action = "home"
		state.phase = "travel"
		state.route = PackedVector2Array([actor.position])
		state.route_index = 0
		world._tick_resident(i, 0.25)
		world.venue_selector.select(i + 1)
		world._open_venue_panel()
		var day: Texture2D = world.venue_image.texture
		world.environment_elapsed_offset = 560.0
		world._update_environment()
		_check(world.venue_image.texture.resource_path.ends_with(state.id + "_room_night.png")
			and world.venue_image.texture.get_size() == day.get_size(), "Night plate without resize " + state.id)
		_check(world.venue_actors.size() == 1 and world.venue_actors[0].animation == actor.sleep_animation(),
			"Sleeping pose " + state.id)
		var sleeper: AnimatedSprite2D = world.venue_actors[0]
		var bedding: Rect2 = BEDDING[state.id]
		for frame in sleeper.sprite_frames.get_frame_count(sleeper.animation):
			var tile := sleeper.sprite_frames.get_frame_texture(sleeper.animation, frame)
			var visible := Rect2(tile.get_image().get_used_rect())
			# A standing pose with closed eyes can still fit inside a quilt.
			_check(visible.size.x > visible.size.y, "Lying down %s frame %d" % [state.id, frame])
			visible.position -= tile.get_size() * 0.5
			if sleeper.flip_h:
				visible.position.x = -visible.end.x
			_check(visible.has_area() and bedding.encloses(sleeper.transform * visible),
				"Body within bedding %s frame %d" % [state.id, frame])
		var cue: String = world._arrival_cue("sleep", state.id)
		_check(sleeper.get_node("RoomMessage").text == cue, "Sleep replaces the arrival cue " + state.id)
		_check(world.venue_caption.text.contains("잠들어"), "Owner is sleeping, not a visitor")
		await _capture(state.id + "_night")
		world.venue_selector.select(homes + 1)
		world._refresh_venue_panel()
		_check(world.venue_image.self_modulate == Color.WHITE, "No room tint on market")
		world.venue_selector.select(i + 1)
		world._refresh_venue_panel()
		world.environment_elapsed_offset = 40.0
		world._update_environment()
		_check(world.venue_image.texture == day and world.venue_image.self_modulate == Color.WHITE
			and world.venue_actors[0].animation == "idle_S", "Daylight and standing pose return " + state.id)
		_check(not actor.cue_label.visible or actor.cue_label.text != cue, "No sleep cue after waking " + state.id)
		await _capture(state.id + "_morning")
		_click(root, panel.close_button.get_global_rect().get_center())
	world.free()
	print("FACILITY INTERIOR ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)
