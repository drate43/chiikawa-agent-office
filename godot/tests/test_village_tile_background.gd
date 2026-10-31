extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.get_node("World").map_settings_path = "user://tile_background_test_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	var background = world.get_node("VillageTileBackground")
	if not _check(background.ground_layer.get_used_cells().size() == 144, "base ground tiles"):
		return
	if not _check(background.road_layer.get_used_cells().is_empty() and world.get_node("DistrictScenery").active_zones.has("forest") and world.get_node("VillageArt").paths.size() > 0, "continuous roads and painted forest district"):
		return
	if not _check(background.flora_layer.get_used_cells().is_empty() and background.forest_layer.get_used_cells().is_empty(), "painted districts do not duplicate forest and meadow tile overlays"):
		return
	if not _check(background.furniture_layer.get_used_cells().size() == 2, "base bench tiles"):
		return
	if not _check(world.ground.get_used_cells().size() == 2304 and world.blocking_props.size() > 0, "navigation ground and prop collisions"):
		return
	var art = world.get_node("VillageArt")
	if not _check(art.find_children("*", "StaticBody2D").is_empty(), "painted forest adds no physical tree bodies"):
		return
	world.map_switcher.apply_map_comparison(true)
	if not _check(background.ground_layer.get_used_cells().size() == 180 and world.ground.get_used_cells().size() == 2880, "expanded tiles"):
		return
	if not _check(background.furniture_layer.get_used_cells().size() == 3, "expanded benches"):
		return
	if not _check(world.get_node("DistrictScenery").active_zones.has("outer_living"), "expanded painted residential ground"):
		return
	world.map_switcher.apply_map_comparison(false)
	if not _check(background.ground_layer.get_used_cells().size() == 144, "base tiles restored"):
		return
	print("VILLAGE TILES PASS: ground, road, forest layers and map switching")
	quit(0)


func _check(condition: bool, message: String) -> bool:
	if condition:
		return true
	push_error("VILLAGE TILES FAIL: " + message)
	quit(1)
	return false
