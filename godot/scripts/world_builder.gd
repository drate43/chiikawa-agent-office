extends Node

# Builds the village the world keeps: ground tiles, paths and AStar graph, props, navigation mesh, art,
# zone labels, interaction objects and the day/night environment list. Results live on the world.
const VILLAGE_ART := preload("res://scripts/village_art.gd")
const VILLAGE_TILE_BACKGROUND := preload("res://scripts/village_tile_background.gd")
const VILLAGE_PROP := preload("res://scripts/village_prop.gd")
const DISTRICT_SCENERY := preload("res://scripts/district_scenery.gd")
const VILLAGE_DAY_NIGHT := preload("res://scripts/village_day_night.gd")
const ZONE_ORDER := ["central", "meadow", "forest", "study", "exam", "review", "battle", "rest", "hamlet", "east_trail", "riverside"]
const VISIBLE_LINKS := {
	"central>meadow": "main", "meadow>forest": "trail",
	"forest>forest_marron": "trail", "forest>study": "trail", "study>exam": "trail", "hamlet>battle": "trail",
	"exam>review": "trail", "review>east_trail": "trail",
	"rest>central": "main", "hamlet>rest": "main",
	"east_trail>hamlet": "main", "east_trail>riverside": "trail",
	"east_trail>outer_living": "trail",
	"outer_living>riverside": "trail",
	# Plaza loop: home lane -> plaza -> study road, forking west to the study entrance and east along the road.
	"home_lane_fork>plaza_north": "trail", "plaza_north>study": "trail", "plaza_north>study_lane_fork": "trail",
}
const JUNCTION_SNAP := 24.0
var world
var junction_ids := {}


func setup_ground() -> void:
	world.ground.clear()
	var image := Image.create(64, 32, false, Image.FORMAT_RGBA8)
	for y in range(32):
		for x in range(64):
			var color := Color("#c5da9b")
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
	# Keep existing path point ids stable; the new dead-end clearing is added after the old links.
	for zone_name in ZONE_ORDER + (["outer_living"] if world.expanded_map else []):
		world.zone_ids[zone_name] = next_id
		# The battle clearing remains reachable, while ordinary through-traffic prefers the home-to-rest lane.
		var info: Dictionary = world.ZONE_INFO[zone_name]
		var fallback: Vector2 = world.ZONES[zone_name]
		if zone_name == "outer_living":
			var bounds: Rect2 = info.bounds
			fallback = Vector2(fallback.x, bounds.end.y - 30.0)
		world.path_graph.add_point(next_id, info.get("roadEntry", fallback), 2.0 if zone_name == "battle" else 1.0)
		next_id += 1
	junction_ids.clear()
	for link in world.LINKS:
		for end_name in [link[0], link[1]]:
			if end_name == "forest_marron" and not world.zone_ids.has(end_name):
				world.zone_ids[end_name] = next_id
				world.path_graph.add_point(next_id, world.ZONE_INFO[end_name].roadEntry)
				next_id += 1
				continue
			if not world.zone_ids.has(end_name) and not junction_ids.has(end_name):
				# A fork on an earlier road joins that road's own point; any other fork is a new free point.
				var at: Vector2 = world.LAYOUT.junctions[end_name]
				var nearest: int = world.path_graph.get_closest_point(at)
				if world.path_graph.get_point_position(nearest).distance_to(at) <= JUNCTION_SNAP:
					junction_ids[end_name] = nearest
				else:
					junction_ids[end_name] = next_id
					world.path_graph.add_point(next_id, at)
					next_id += 1
		var start: Vector2 = world.path_graph.get_point_position(link_point_id(link[0]))
		var end: Vector2 = world.path_graph.get_point_position(link_point_id(link[1]))
		var control: Vector2 = link[2]
		var painted := VISIBLE_LINKS.has("%s>%s" % [link[0], link[1]])
		var points := PackedVector2Array()
		var previous_id: int = link_point_id(link[0])
		for step in range(13):
			var t := float(step) / 12.0
			var point := start * pow(1.0 - t, 2.0) + control * 2.0 * (1.0 - t) * t + end * t * t
			points.append(point)
			if step > 0 and step < 12:
				# Unpainted shortcuts stay available, but normal trips follow the worn village lanes.
				world.path_graph.add_point(next_id, point, 1.0 if painted else 5.0)
				world.path_graph.connect_points(previous_id, next_id)
				previous_id = next_id
				next_id += 1
		world.path_graph.connect_points(previous_id, link_point_id(link[1]))
		world.paths.append(points)


# Graph point a link end names: a zone entrance or a junction from layout.junctions.
func link_point_id(end_name: String) -> int:
	return world.zone_ids[end_name] if world.zone_ids.has(end_name) else junction_ids[end_name]


func setup_props() -> void:
	var scenery := DISTRICT_SCENERY.new()
	scenery.name = "DistrictScenery"
	world.add_child(scenery)
	scenery.configure(world.ZONES, world.LAYOUT.staff, world.world_size)
	var props: Array = world.PROP_CANDIDATES
	for index in range(props.size()):
		var item: Array = props[index]
		if item[0] != "rest_petals" and scenery.replaces_decoration(item[1]):
			continue
		var prop = VILLAGE_PROP.new()
		prop.position = item[1]
		prop.configure(item[0], index)
		prop.z_index = 0
		world.add_child(prop)
		if item[0] in ["tree", "rock"]:
			world.blocking_props.append(item[1])
		elif item[0] == "log":
			world.blocking_props.append(item[1] + Vector2(-35, 0))
			world.blocking_props.append(item[1] + Vector2(35, 0))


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
	var scenery = world.get_node_or_null("DistrictScenery")
	if scenery != null:
		scenery.configure(world.ZONES, world.LAYOUT.staff, world.world_size)
		for rectangle in scenery.solid_rects:
			var bounds: Rect2 = rectangle.grow(32.0)
			source.add_obstruction_outline(PackedVector2Array([bounds.position, bounds.position + Vector2(bounds.size.x, 0), bounds.end, bounds.position + Vector2(0, bounds.size.y)]))
	NavigationServer2D.bake_from_source_geometry_data(polygon, source)
	world.navigation_region.navigation_polygon = polygon


func setup_art() -> void:
	var art = VILLAGE_ART.new()
	art.name = "VillageArt"
	art.z_index = -2 # Ground tiles stay behind the painted trees, landmarks, and signs.
	world.add_child(art)
	var scenery = world.get_node("DistrictScenery")
	art.painted_zones = scenery.active_zones
	art.painted_booths = scenery.active_booths
	art.painted_rects = scenery.covered_rects
	art.configure(world.ZONES, visible_paths(), world.world_size, world.ZONE_INFO.central.get("requestBoard", {}), visible_path_roles(), world.ZONE_INFO.central.get("rewardCounter", {}), world.ZONE_INFO)
	var tiles = VILLAGE_TILE_BACKGROUND.new()
	tiles.name = "VillageTileBackground"
	world.add_child(tiles)
	tiles.painted_zones = scenery.active_zones
	tiles.configure(world.ZONES, visible_paths(), world.world_size, world.ZONE_INFO)


func visible_paths() -> Array[PackedVector2Array]:
	var result: Array[PackedVector2Array] = []
	for index in range(world.paths.size()):
		var link: Array = world.LINKS[index]
		if VISIBLE_LINKS.has("%s>%s" % [link[0], link[1]]):
			result.append(world.paths[index])
	return result


func visible_path_roles() -> Array[String]:
	var roles: Array[String] = []
	for link in world.LINKS:
		var key := "%s>%s" % [link[0], link[1]]
		if VISIBLE_LINKS.has(key):
			roles.append(VISIBLE_LINKS[key])
	return roles


func setup_interactions() -> void:
	for zone_name in world.ZONE_OBJECTS:
		world.interactions[zone_name] = []
		var positions: Array = world.ZONE_INFO[zone_name].get("interactionPositions", [])
		assert(positions.is_empty() or positions.size() == int(world.ZONE_INFO[zone_name]["interactionSlots"]), "Interaction positions must match the zone capacity: " + zone_name)
		for slot in range(int(world.ZONE_INFO[zone_name]["interactionSlots"])):
			var stand_at: Vector2 = world.ZONES[zone_name] + Vector2((slot % 5 - 2) * 92, (slot / 5 - 0.5) * 92)
			if not positions.is_empty():
				stand_at = positions[slot]
			var object = world.INTERACTION_OBJECT.new()
			var prop_offset := Vector2(0, -42)
			if world.ZONE_OBJECTS[zone_name] == "Weed":
				prop_offset = Vector2(42, -20)
			elif world.ZONE_OBJECTS[zone_name] == "GatheringBush":
				# Keep the fruit bush low and beside the worker so gathering reads as
				# picking from the forest edge, not reaching into a tree canopy.
				prop_offset = Vector2(44, -8)
			elif world.ZONE_OBJECTS[zone_name] == "MarronPatch":
				prop_offset = Vector2(40, -9)
			elif world.ZONE_OBJECTS[zone_name] == "TrainingMonster":
				prop_offset = Vector2(20, 70)
			elif world.ZONE_OBJECTS[zone_name] in ["StudyBook", "ExamDesk", "StickerDesk"]:
				prop_offset = Vector2(0, 34)
			object.position = stand_at + prop_offset
			object.configure(world.ZONE_OBJECTS[zone_name], "%s_%02d" % [zone_name, slot], stand_at)
			object.show_cushion = not world.ZONE_INFO[zone_name].get("rewardCounter", {}).get("receiveSlots", []).has(slot)
			if zone_name == "forest_marron" and slot == 0:
				object.regrow_seconds = object.FORAGING_REGROW_SECONDS
			elif zone_name == "battle" and slot == 0:
				object.regrow_seconds = object.HUNTING_RESPAWN_SECONDS
			elif zone_name == "meadow":
				object.regrow_seconds = object.WEED_REGROW_SECONDS
			if object.regrow_seconds > 0.0:
				object.resource_available.connect(world.cast.on_resource_available)
			# Exam seats form two spaced rows; review workspaces leave room for materials.
			object.show_when_available = slot in [0, 2, 4, 6, 8] if zone_name == "exam" else slot in [0, 2, 4] if zone_name == "review" else slot < 3
			object.visible = object.show_when_available
			object.cycle_completed.connect(world.cast.on_interaction_cycle)
			object.z_index = 0
			world.add_child(object)
			world.interactions[zone_name].append(object)

	var target = world.interactions.battle[0]
	# Reuse a training slot inside the battle clearing; an extra left-side slot overlapped the reward area.
	var partner = world.interactions.battle[1]
	world.interactions.battle.remove_at(1)
	partner.position = target.position
	partner.configure("TrainingMonster", "battle_partner", target.action_position + Vector2(104, 0))
	partner.regrow_seconds = target.HUNTING_RESPAWN_SECONDS
	partner.hunting_target = target
	partner.show_when_available = false
	partner.visible = false
	target.hunting_points = [target, partner]
	partner.hunting_points = target.hunting_points
	partner.resource_available.connect(world.cast.on_resource_available)
	world.interactions.battle.append(partner)


func setup_day_night() -> void:
	var scenery = world.get_node("DistrictScenery")
	var environment_items: Array[CanvasItem] = [world.ground, world.movement_dust, scenery, scenery.booth_layer]
	for layer in world.get_node("VillageTileBackground").get_children():
		environment_items.append(layer)
	for child in world.get_children():
		if child.get_script() in [VILLAGE_ART, VILLAGE_PROP, world.INTERACTION_OBJECT]:
			environment_items.append(child)
	world.day_night = VILLAGE_DAY_NIGHT.new()
	world.day_night.name = "DayNight"
	# Resolve game time before the world samples the guest visibility.
	world.day_night.process_priority = -1
	world.add_child(world.day_night)
	world.day_night.configure(environment_items)
