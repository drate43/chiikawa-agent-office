extends "res://tests/test_idle_interior_zoom.gd"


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
	var places := {"ramen": 0, "chiikawa": 1, "hachiware": 2, "pochette": homes + 1,
		"labor": homes + 2, "bookshop_visit": homes + 3, "exam_study": homes + 4}
	for id: String in places:
		world.venue_selector.select(places[id])
		world._open_venue_panel()
		for frame in 3: await process_frame
		_check(panel.visible and world.venue_image.texture != null, "Entered " + id)
		if id in ["labor", "pochette", "bookshop_visit"]:
			_check(world.venue_image.texture == panel.facility_plate(id), "Exterior art matches " + id)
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
	world.free()
	print("FACILITY INTERIOR ", "PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)
