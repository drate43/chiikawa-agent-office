extends Node

# Builds the village the world keeps: ground tiles, paths and AStar graph, props, navigation mesh, art,
# zone labels, interaction objects and the day/night environment list. Results live on the world.
const VILLAGE_ART := preload("res://scripts/village_art.gd")
const VILLAGE_PROP := preload("res://scripts/village_prop.gd")
const VILLAGE_DAY_NIGHT := preload("res://scripts/village_day_night.gd")
const ZONE_ORDER := ["central", "meadow", "forest", "study", "exam", "battle", "rest", "hamlet", "east_trail", "riverside"]
var world


func setup_ground() -> void:
	world.ground.clear()
	var image := Image.create(64, 32, false, Image.FORMAT_RGBA8)
	for y in range(32):
		for x in range(64):
			var color := Color("#b3d494") if x < 32 else Color("#b6d697")
			image.set_pixel(x, y, color)
	var source := TileSetAtlasSource.new()
	source.texture = ImageTexture.create_from_image(image)
	source.texture_region_size = Vector2i(world.TILE_SIZE, world.TILE_SIZE)
	source.create_tile(Vector2i(0, 0))
	source.create_tile(Vector2i(1, 0))
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(world.TILE_SIZE, world.TILE_SIZE)
	var source_id := tile_set.add_source(source)
	world.ground.tile_set = tile_set
	for y in range(world.world_size.y / world.TILE_SIZE):
		for x in range(world.world_size.x / world.TILE_SIZE):
			world.ground.set_cell(Vector2i(x, y), source_id, Vector2i((x + y) % 2, 0))


func setup_paths() -> void:
	world.paths.clear()
	world.path_graph.clear()
	world.zone_ids.clear()
	var next_id := 0
	for zone_name in ZONE_ORDER + (["outer_living"] if world.expanded_map else []):
		world.zone_ids[zone_name] = next_id
		# The battle clearing remains reachable, while ordinary through-traffic prefers the home-to-rest lane.
		world.path_graph.add_point(next_id, world.ZONES[zone_name], 2.0 if zone_name == "battle" else 1.0)
		next_id += 1
	for link in world.LINKS:
		var start: Vector2 = world.ZONES[link[0]]
		var end: Vector2 = world.ZONES[link[1]]
		var control: Vector2 = link[2]
		var points := PackedVector2Array()
		var previous_id: int = world.zone_ids[link[0]]
		for step in range(13):
			var t := float(step) / 12.0
			var point := start * pow(1.0 - t, 2.0) + control * 2.0 * (1.0 - t) * t + end * t * t
			points.append(point)
			if step > 0 and step < 12:
				world.path_graph.add_point(next_id, point)
				world.path_graph.connect_points(previous_id, next_id)
				previous_id = next_id
				next_id += 1
		world.path_graph.connect_points(previous_id, world.zone_ids[link[1]])
		world.paths.append(points)


func setup_props() -> void:
	for index in range(world.PROP_CANDIDATES.size()):
		var item: Array = world.PROP_CANDIDATES[index]
		var prop = VILLAGE_PROP.new()
		prop.position = item[1]
		prop.configure(item[0], index)
		prop.z_index = 0
		world.add_child(prop)
		if item[0] in ["tree", "rock"]:
			world.blocking_props.append(item[1])


func setup_navigation() -> void:
	var polygon := NavigationPolygon.new()
	polygon.agent_radius = 8.0
	var source := NavigationMeshSourceGeometryData2D.new()
	source.add_traversable_outline(PackedVector2Array([
		Vector2(8, 8), Vector2(world.world_size.x - 8, 8), Vector2(world.world_size.x - 8, world.world_size.y - 8), Vector2(8, world.world_size.y - 8),
	]))
	for obstacle in world.blocking_props:
		var hole := PackedVector2Array()
		for vertex in range(12):
			var angle := TAU * float(vertex) / 12.0
			hole.append(obstacle + Vector2(cos(angle), sin(angle)) * 55.0)
		source.add_obstruction_outline(hole)
	NavigationServer2D.bake_from_source_geometry_data(polygon, source)
	world.navigation_region.navigation_polygon = polygon


func setup_art() -> void:
	var art = VILLAGE_ART.new()
	art.name = "VillageArt"
	art.z_index = -5
	world.add_child(art)
	art.configure(world.ZONES, world.paths, world.world_size, world.ZONE_INFO.central.get("requestBoard", {}))


func setup_zone_labels() -> void:
	for zone_name in world.ZONE_NAMES:
		var label := Label.new()
		label.text = world.ZONE_NAMES[zone_name]
		label.position = world.ZONES[zone_name] + Vector2(-89, 91)
		label.add_theme_font_size_override("font_size", 19)
		label.add_theme_color_override("font_color", Color("#26492e"))
		label.add_theme_color_override("font_shadow_color", Color("#fff9e6"))
		label.add_theme_constant_override("shadow_offset_x", 1)
		label.add_theme_constant_override("shadow_offset_y", 1)
		label.z_index = 4
		world.add_child(label)


func setup_interactions() -> void:
	for zone_name in world.ZONE_OBJECTS:
		world.interactions[zone_name] = []
		for slot in range(int(world.ZONE_INFO[zone_name]["interactionSlots"])):
			var stand_at: Vector2 = world.ZONES[zone_name] + Vector2((slot % 5 - 2) * 92, (slot / 5 - 0.5) * 92)
			var object = world.INTERACTION_OBJECT.new()
			var prop_offset := Vector2(0, -42)
			if world.ZONE_OBJECTS[zone_name] == "Weed":
				prop_offset = Vector2(42, -20)
			elif world.ZONE_OBJECTS[zone_name] == "TrainingMonster":
				prop_offset = Vector2(20, 70)
			elif world.ZONE_OBJECTS[zone_name] in ["StudyBook", "ExamDesk"]:
				prop_offset = Vector2(0, 34)
			object.position = stand_at + prop_offset
			object.configure(world.ZONE_OBJECTS[zone_name], "%s_%02d" % [zone_name, slot], stand_at)
			if zone_name == "forest" and slot == 0:
				object.regrow_seconds = object.FORAGING_REGROW_SECONDS
			elif zone_name == "battle" and slot == 0:
				object.regrow_seconds = object.HUNTING_RESPAWN_SECONDS
			elif zone_name == "meadow":
				object.regrow_seconds = object.WEED_REGROW_SECONDS
			if object.regrow_seconds > 0.0:
				object.resource_available.connect(world.cast.on_resource_available)
			object.show_when_available = slot < 3
			object.visible = object.show_when_available
			object.cycle_completed.connect(world.cast.on_interaction_cycle)
			object.z_index = 0
			world.add_child(object)
			world.interactions[zone_name].append(object)

	var target = world.interactions.battle[0]
	var partner = world.INTERACTION_OBJECT.new()
	partner.position = target.position
	partner.configure("TrainingMonster", "battle_partner", target.action_position + Vector2(-100, 0))
	partner.regrow_seconds = target.HUNTING_RESPAWN_SECONDS
	partner.hunting_target = target
	target.hunting_points = [target, partner]
	partner.hunting_points = target.hunting_points
	partner.cycle_completed.connect(world.cast.on_interaction_cycle)
	partner.resource_available.connect(world.cast.on_resource_available)
	world.add_child(partner)
	world.interactions.battle.append(partner)


func setup_day_night() -> void:
	var environment_items: Array[CanvasItem] = [world.ground, world.movement_dust]
	for child in world.get_children():
		if child.get_script() in [VILLAGE_ART, VILLAGE_PROP, world.INTERACTION_OBJECT]:
			environment_items.append(child)
	world.day_night = VILLAGE_DAY_NIGHT.new()
	world.day_night.name = "DayNight"
	# Resolve game time before the world samples the guest visibility.
	world.day_night.process_priority = -1
	world.add_child(world.day_night)
	world.day_night.configure(environment_items)
