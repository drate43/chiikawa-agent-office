extends SceneTree

const Scene := preload("res://scenes/idle_village.tscn")
const Layout := preload("res://scripts/idle_game/idle_v2_layout.gd")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("V2 DESTINATION WORLD: " + message)


func _run() -> void:
	var weather := OS.get_environment("CHIIKAWA_WEATHER")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	var path := "/private/tmp/idle-v2-destination-world-%d.json" % OS.get_process_id()
	var village := Scene.instantiate()
	village.save_path = path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	check(village.map_mode == "full" and village.map_bounds == Layout.BOUNDS, "new full map is installed")
	var materials: int = village.materials
	var album: Dictionary = village.discovered_scenes.duplicate(true)
	var original: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/expanded_world_events.json"))
	var source: Dictionary = original.events.filter(func(event: Dictionary) -> bool: return event.id == "X12")[0]
	var projected: Dictionary = village.world_event_catalog.events.filter(func(event: Dictionary) -> bool: return event.id == "X12")[0]
	check(Vector2(source.stage.required_anchor[0], source.stage.required_anchor[1]) == Vector2(2500, 250), "authored catalog coordinates are unchanged")
	check(Vector2(projected.stage.required_anchor[0], projected.stage.required_anchor[1]) == village.path_graph.get_point_position(2006),
		"runtime event anchor follows the relocated stage")
	for action: String in ["meadow_rest", "river_lookout", "southeast_rest"]:
		var definition: Dictionary = village.content.activities[action]
		var node := int(definition.approaches[0])
		check(Vector2(definition.goal[0], definition.goal[1]) == village.path_graph.get_point_position(node), action + " uses its real relocated node")
		village._schedule_next_action(0, action)
		var walked := 0.0
		var max_step := 0.0
		var arrived := false
		for tick in range(5400):
			var previous: Vector2 = village.resident_nodes[0].position
			village.game_seconds += 1.0 / 30.0
			village._tick_resident(0, 1.0 / 30.0)
			var distance: float = previous.distance_to(village.resident_nodes[0].position)
			walked += distance
			max_step = maxf(max_step, distance)
			if village.resident_states[0].phase == "act":
				arrived = village.resident_nodes[0].position.distance_to(village.path_graph.get_point_position(node)) < 1.0
				break
		check(arrived and walked > 20.0 and max_step < 5.0, action + " reaches its destination through continuous runtime walking")
	check(village.materials == materials and village.discovered_scenes == album, "layout and arrival grant no reward or discovery")
	village.materials = 13
	village._save_game()
	village.free()
	var restored := Scene.instantiate()
	restored.save_path = path
	restored.live_bridge_enabled = false
	root.add_child(restored)
	restored.set_process(false)
	check(restored.materials == 13 and restored.map_mode == "full" and restored.resident_nodes.size() == 8,
		"existing save schema restores resources, full mode and roster")
	check(restored.map_bounds == Layout.BOUNDS and restored.live_sessions.snapshot().records.is_empty(),
		"restore applies current geometry without inventing real sessions")
	check(restored.set_map_mode("east"), "central residents may switch to the original east map")
	var home: Vector2 = restored.resident_nodes[0].position
	restored.resident_nodes[0].position = Vector2(1600, 350)
	check(not restored.set_map_mode("full") and restored.map_mode == "east"
		and restored.resident_nodes[0].position == Vector2(1600, 350),
		"east to full waits instead of reinterpreting an actor's current coordinate")
	restored.resident_nodes[0].position = home
	check(restored.set_map_mode("full"), "full opens after the actor returns to unchanged central land")
	restored.free()
	for suffix: String in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(path + suffix)
	OS.set_environment("CHIIKAWA_WEATHER", weather)
	print("IDLE V2 DESTINATION WORLD: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
