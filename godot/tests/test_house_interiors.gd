extends SceneTree

# House interiors (data/house_interiors.json, scripts/village_house_interior.gd): every entry's picture loads at
# its image_size with the floor sleep_spot inside it; a click on the painted Chiikawa home / Hachiware cave opens that
# room (empty sleep spot: no sleeper), Esc closes it and restores the camera; while venue_visits keeps the owner napping
# inside (home_sleep) the room shows it on its floor sleep spot; a nap mark of a character without its own picture opens the
# shared hut with that sleeper; the sleep spot lands inside the letterboxed picture at 900x600 and 1440x810;
# the session registry never changes.
var failures := 0
var world


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("HOUSE INTERIORS FAIL: " + message)


func _frames(count: int) -> void:
	for _frame in range(count):
		await process_frame


func _click(point: Vector2) -> void:
	for pressed in [true, false]: # press then release, as camera_director needs for a click
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = root.get_canvas_transform() * point
		world.input_router.handle_unhandled_input(event)


func _escape() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.pressed = true
	world._input(event)


# Same state venue_visits.sleep_at_home leaves (hidden inside, guest entry with its door spot), ticks stopped so
# no long_rest record is needed.
func _nap(index: int) -> Vector2:
	var spot: Vector2 = world.ZONE_INFO.hamlet.interactionPositions[index % world.ZONE_INFO.hamlet.interactionPositions.size()] + Vector2(0, -24)
	world.venue_visits.venue("home_sleep").guests[index] = {"phase": "seated", "seat": -1, "spot": spot, "remaining": 0.0, "clip_time": 0.0}
	world.agents[index].visible = false
	return spot


func _feet(house: Dictionary, room_size: Vector2) -> Vector2:
	var image := Vector2(float(house.image_size[0]), float(house.image_size[1]))
	var scale := minf(room_size.x / image.x, room_size.y / image.y)
	return (room_size - image * scale) * 0.5 + Vector2(float(house.sleep_spot[0]), float(house.sleep_spot[1])) * scale


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	world = main.get_node("World")
	world.map_settings_path = "/private/tmp/house-interiors-%d.cfg" % OS.get_process_id()
	root.add_child(main)
	world.live_bridge.set_process(false)
	await _frames(8)
	world.venue_visits.set_process(false)
	world.cast.set_process(false)
	var interior = world.house_interior
	var art = world.get_node("VillageArt")
	var registry_before := JSON.stringify(world.registry.records)

	# Data
	var cast_ids: Array = world.CHARACTER_CAST.map(func(entry): return String(entry.profile.character_id))
	var huts := 0
	for house in interior.houses.values():
		var texture: Texture2D = house.texture
		_check(texture != null and texture.get_size() == Vector2(float(house.image_size[0]), float(house.image_size[1])), "%s picture size" % house.id)
		_check(Rect2(Vector2.ZERO, texture.get_size()).has_point(Vector2(float(house.sleep_spot[0]), float(house.sleep_spot[1]))), "%s sleep_spot inside picture" % house.id)
		_check(float(house.sleeper_scale) > 0.0, "%s sleeper_scale" % house.id)
		for owner in house.owners:
			_check(cast_ids.has(owner), "%s owner %s is a cast character" % [house.id, owner])
		if house.owners.is_empty():
			huts += 1
		else:
			_check(art.has_method(String(house.map_rect)), "%s map_rect %s on VillageArt" % [house.id, house.map_rect])
	_check(huts == 1, "exactly one shared hut")
	# Door mapping: walk_home gives cast index i the door interactionPositions[i % 5].
	_check(cast_ids[0] == "chiikawa" and cast_ids[1] == "hachiware", "cast order chiikawa 0, hachiware 1: %s" % [cast_ids])

	for expanded in [false, true]:
		world.map_switcher.apply_map_comparison(expanded, false)
		await _frames(4)
		for size in [Vector2i(900, 600), Vector2i(1440, 810)]:
			root.size = size
			world.camera.position = world.ZONES.hamlet
			world.camera.zoom = Vector2.ONE
			world.camera.reset_smoothing()
			world.camera.force_update_scroll()
			await _frames(3)
			var camera_before: Vector2 = world.camera.position
			for id in ["chiikawa_home", "hachiware_cave"]:
				var rect: Rect2 = art.call(String(interior.houses[id].map_rect))
				_check(interior.house_at(rect.get_center()) == id, "%s found under its painted rect" % id)
				_click(rect.get_center())
				await _frames(2)
				_check(interior.room.visible and interior.room_kind == id, "%s opens on click (%s, expanded=%s)" % [id, size, expanded])
				_check(interior.sleeper_index() == -1 and interior.caption.text.contains("아무도 없어요"), "%s empty sleep spot" % id)
				_check(interior.room.size == Vector2(size), "room fills the %s window" % size)
				var feet := _feet(interior.houses[id], interior.room.size)
				_check(Rect2(Vector2.ZERO, interior.room.size).grow(-2).has_point(feet), "%s sleep spot on screen at %s" % [id, size])
				_escape()
				await _frames(2)
				_check(not interior.room.visible and world.camera.position == camera_before, "%s Esc closes and restores the camera" % id)

			# Owners napping inside show on their floor sleep spots.
			var chiikawa_spot := _nap(0)
			_nap(1)
			interior.open_house("chiikawa_home")
			await _frames(2)
			_check(interior.sleeper_index() == 0 and interior.caption.text.contains("자는 중"), "napping Chiikawa on its sleep spot")
			interior.close()
			_click(art.call("_hachiware_cave_rect").get_center())
			await _frames(2)
			_check(interior.room_kind == "hachiware_cave" and interior.sleeper_index() == 1, "napping Hachiware in the cave")
			interior.close()
			_check(world.venue_visits.home_sleeper_at(chiikawa_spot + Vector2(40, -90)) == 0, "Chiikawa nap mark found")
			# Usagi has no picture: its nap mark opens the hut with Usagi on the floor.
			var usagi_spot := _nap(2)
			_click(usagi_spot + Vector2(40, -90))
			await _frames(2)
			_check(interior.room.visible and interior.room_kind == "hut" and interior.sleeper_index() == 2, "Usagi nap mark opens the hut with Usagi")
			# Woken (venue released it): the hut sleep spot is empty again.
			world.venue_visits.venue("home_sleep").guests.erase(2)
			_check(interior.sleeper_index() == -1, "hut empty after Usagi wakes")
			interior.close()
			for index in [0, 1, 2]:
				world.venue_visits.venue("home_sleep").guests.erase(index)
				world.agents[index].visible = true
	_check(JSON.stringify(world.registry.records) == registry_before, "session registry unchanged")
	print("HOUSE INTERIORS %s: failures=%d" % ["PASS" if failures == 0 else "FAIL", failures])
	quit(1 if failures > 0 else 0)
