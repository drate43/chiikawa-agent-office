extends SceneTree

const Terrain := preload("res://scripts/idle_game/idle_open_ground.gd")
const CanonPlaces := preload("res://scripts/idle_game/idle_canon_places.gd")
const Modes := preload("res://scripts/idle_game/idle_map_modes.gd")
const Land := preload("res://scripts/idle_game/idle_walkable_land.gd")
const PropLayout := preload("res://scripts/idle_game/idle_prop_layout.gd")
const FrameGeometry := preload("res://scripts/frame_geometry.gd")


class TerrainCanvas extends Node2D:
	var draws: Array[String] = []
	var yard_ground: Texture2D
	var overrides := {}

	func _draw() -> void:
		for mode: String in ["base", "east", "full"]:
			var bounds: Rect2 = Modes.BASE_BOUNDS if mode == "base" else Modes.EAST_BOUNDS if mode == "east" else Terrain.WORLD.BOUNDS
			Terrain.draw_ground(self, mode, bounds, null, {}, {}, yard_ground, overrides)
			draws.append(mode)


var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var base: Dictionary = Terrain.map_features("base")
	var east: Dictionary = Terrain.map_features("east")
	var full: Dictionary = Terrain.map_features("full")
	_check(base.paths == east.paths.slice(0, base.paths.size())
		and base.paths == full.paths.slice(0, base.paths.size()), "larger maps reuse the scale of the central trails")
	var east_end: PackedVector2Array = east.paths[-1].points
	var full_east_end: PackedVector2Array = full.paths[east.paths.size() - 1].points
	_check(full_east_end[-1] == Terrain.V2.point(east_end[-1]), "full mode folds the outer approach using the shared layout")
	_check_atlas_tiles()
	_check(base.water.is_empty() and east.water.is_empty() and full.water == Terrain.water,
		"the mapped creek appears only in full mode")
	_check(base.areas.size() < east.areas.size() and east.areas.size() < full.areas.size(),
		"district life centers match the available map")
	var documented := {}
	for area: Dictionary in full.areas:
		documented[area.id] = area.center
		_check(not String(area.title).is_empty() and not String(area.purpose).is_empty(),
			"minimap receives the district's actual purpose: " + area.id)
	_check(documented.get("pochette") == Vector2(1114, 194) and documented.get("shared_shade") == Vector2(610, 178),
		"shop and shade centers match their relocated positions in the minimap")
	_check(documented.get("east_walk") == Terrain.V2.point(Vector2(2850, 770))
		and documented.get("southeast_rest") == Terrain.V2.point(Vector2(2880, 1240)),
		"viewpoint and rest markers point to the real activity destinations")
	for anchor: Vector2 in [Vector2(135, 560), Vector2(246, 225), Vector2(610, 283), Vector2(295, 687), Vector2(103, 653),
			Vector2(1066, 278), Vector2(510, 314), Vector2(335, 307), Vector2(523, 778), Vector2(1000, 684)]:
		_check(_near_trail(anchor, base.paths), "village trail reaches an existing door or work approach: " + str(anchor))
	for anchor: Vector2 in [Vector2(2400, 250), Vector2(2850, 770), Vector2(2880, 1240),
			Vector2(2200, 1150), Vector2(2100, 345), Vector2(2100, 700), Vector2(2150, 305)]:
		_check(_near_trail(Terrain.V2.point(anchor), full.paths), "outer trail reaches a transformed activity approach: " + str(anchor))
	_check(_creek_clear(full.paths, full.water), "no painted dirt path suggests a creek crossing")
	_check(not _near_trail(Terrain.V2.point(Vector2(2512, 335)), full.paths),
		"the practice clearing has a single northbound approach and opens onto grass")
	_check_tapered_trail(base)
	_check_central_stays(base, east, full)
	_check_landmarks(full)

	var canon_places := CanonPlaces.new()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/canon_places.json"))
	canon_places.configure(data)
	var canvas := TerrainCanvas.new()
	var village_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/village.json"))
	var ground_paths: Dictionary = village_data.get("ground_overrides", {})
	canvas.overrides = Terrain.load_overrides(ground_paths)
	var area_ids: Array = full.areas.map(func(area: Dictionary) -> String: return String(area.id))
	for id: String in ground_paths:
		_check(id in area_ids and canvas.overrides.get(id) is Texture2D,
			"ground override belongs to a real map district and loads: " + id)
	canvas.yard_ground = canon_places.yard_ground
	_check(canvas.yard_ground != null and canvas.yard_ground.get_size() == Vector2(1376, 768),
		"the real bookyard ground is loaded for the terrain renderer")
	root.add_child(canvas)
	await process_frame
	await process_frame
	_check(canvas.draws == ["base", "east", "full"], "shared renderer draws every map through Godot")
	print("IDLE DISTRICT TERRAIN: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)


func _check_atlas_tiles() -> void:
	var visible_area := 0.0
	for tile: Dictionary in Terrain._full_atlas_tiles:
		var source: Rect2 = tile.source
		var destination: Rect2 = tile.destination
		visible_area += destination.get_area()
		_check(destination == Terrain.V2.rectangle(source), "each source atlas quadrant registers with V2 geometry")
	_check(Terrain._full_atlas_tiles[0].source == Terrain._full_atlas_tiles[0].destination
		and is_equal_approx(visible_area, Terrain.V2.BOUNDS.get_area()),
		"the central meadow keeps its original scale and the transformed atlas covers the map")


func _near_trail(anchor: Vector2, paths: Array) -> bool:
	for path: Dictionary in paths:
		var points: PackedVector2Array = path.points
		for index in range(points.size() - 1):
			var nearest := Geometry2D.get_closest_point_to_segment(anchor, points[index], points[index + 1])
			if nearest.distance_to(anchor) <= float(path.width) / 2.0 + 8.0:
				return true
	return false


func _creek_clear(paths: Array, water: PackedVector2Array) -> bool:
	for path: Dictionary in paths:
		var points: PackedVector2Array = path.points
		var clearance := float(path.width) / 2.0 + 37.0
		for index in range(points.size() - 1):
			for wet in range(water.size() - 1):
				if Geometry2D.segment_intersects_segment(points[index], points[index + 1], water[wet], water[wet + 1]) != null:
					return false
				if points[index].distance_to(Geometry2D.get_closest_point_to_segment(points[index], water[wet], water[wet + 1])) < clearance:
					return false
	return true


func _check_tapered_trail(base: Dictionary) -> void:
	var mesh: ArrayMesh = base.trail_mesh
	var primary: Dictionary = base.paths[0]
	_check(float(primary.width) >= 14.0 and float(primary.width) <= 18.0,
		"the front-door dirt is an approach trail rather than a broad road")
	_check(mesh.get_surface_count() == 1, "the trail and its feathered shoulders share a single mesh")
	if mesh.get_surface_count() != 1:
		return
	var arrays := mesh.surface_get_arrays(0)
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var vertices: PackedVector2Array = arrays[Mesh.ARRAY_VERTEX]
	var lane_count := Terrain.TRAIL_EDGE.size()
	var center_lane := int(lane_count / 2.0)
	var points: PackedVector2Array = primary.points
	var last := (points.size() - 1) * lane_count
	var middle := int(points.size() / 2.0) * lane_count
	var tip_width := vertices[0].distance_to(vertices[lane_count - 1])
	var middle_width := vertices[middle].distance_to(vertices[middle + lane_count - 1])
	_check(tip_width < middle_width * 0.35 and colors[center_lane].a < 0.01
		and colors[last + center_lane].a < 0.01, "the narrow ends fade instead of forming hard caps")
	_check(colors[middle].a < 0.01 and colors[middle + lane_count - 1].a < 0.01
		and colors[middle + center_lane].a > 0.35, "grass remains visible at both boundaries of the trail")


func _check_central_stays(base: Dictionary, east: Dictionary, full: Dictionary) -> void:
	var village: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/village.json"))
	var node_points := {}
	for node: Dictionary in village.paths.nodes:
		node_points[int(node.id)] = Vector2(node.point[0], node.point[1])
	var main_ids := [8, 10, 11, 70, 77, 14, 15]
	var main: Dictionary = base.paths[1]
	_check(float(main.width) < 19.0, "central through trail stays narrow")
	for id: int in main_ids:
		_check(_near_trail(node_points[id], [main]), "painted through trail follows junction %d" % id)
	_check(not _near_trail(Vector2(861, 309), base.paths), "retired link through the northern yards fades back to grass")
	for id: int in [42, 71, 98, 5221, 5222, 5228, 5230, 97]:
		_check(_near_trail(node_points[id], base.paths), "visible approach reaches facility %d" % id)
	var ramen_lane: Array = [Vector2(900, 681), Vector2(1000, 684), Vector2(1128, 660)]
	for point: Vector2 in ramen_lane:
		_check(_near_trail(point, base.paths), "the ramen front lane connects both entrances: " + str(point))
	for id: int in [78, 79, 74, 80, 81]:
		_check(not _near_trail(node_points[id], base.paths) and node_points.has(id),
			"internal walking point %d does not need a painted road" % id)
	for open_point: Vector2 in [Vector2(920, 1360), Vector2(3049, 876), Vector2(2300, 693)]:
		_check(not _near_trail(Terrain.V2.point(open_point), full.paths), "open meadow has no painted through-road")
	_check(base.areas.any(func(area: Dictionary) -> bool:
		return area.id == "hachiware_cave" and area.center.distance_to(node_points[98]) < 8.0),
		"the cave clearing identifies the real entrance on the minimap")
	_check(base.stays == east.stays and base.stays == full.stays, "central stop geometry is shared in every map mode")
	var approaches := {"friend": village.activities.friend.approaches, "testing": village.live_activity_stations.testing.approaches,
		"reviewing": village.live_activity_stations.reviewing.approaches}
	for pad: Dictionary in base.stays:
		if not approaches.has(pad.id):
			continue
		var pair: Array = approaches[pad.id]
		var first: Vector2 = node_points[int(pair[0])]
		var second: Vector2 = node_points[int(pair[1])]
		var outline: PackedVector2Array = pad.wash[0]
		_check(pad.center == first.lerp(second, 0.5) and Geometry2D.is_point_in_polygon(first, outline)
			and Geometry2D.is_point_in_polygon(second, outline), pad.id + " worn ground covers both real feet")
		_check(not _near_trail(first, [main]) and not _near_trail(second, [main])
			and not _near_trail(pad.center, [main]), pad.id + " is visibly off the through trail")
	var square: Dictionary = base.areas.filter(func(area: Dictionary) -> bool: return area.id == "square")[0]
	var friend: Dictionary = base.stays.filter(func(stay: Dictionary) -> bool: return stay.id == "friend")[0]
	_check(square.center == friend.center, "the minimap marker points to the real meeting ground")


func _check_landmarks(full: Dictionary) -> void:
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/village.json"))
	var expanded := Terrain.WORLD.build(base)
	var nodes := {}
	for node: Dictionary in expanded.content.paths.nodes:
		nodes[int(node.id)] = Vector2(node.point[0], node.point[1])
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(
		"res://assets/candidates/blender_pipeline_demo/sprites.json"))
	var basket_source: Dictionary = manifest.assets.seed_basket
	var source_pivot := Vector2(basket_source.frames[0].pivot[0], basket_source.frames[0].pivot[1])
	var source_size := Vector2(basket_source.size[0], basket_source.size[1])
	for mode: String in ["base", "east", "full"]:
		var baskets: Array = Terrain.map_features(mode).landmarks.filter(
			func(item: Dictionary) -> bool: return item.asset == "seed_basket")
		_check(baskets.size() == 1, mode + " displays one seed basket")
		if baskets.size() == 1:
			var basket: Dictionary = baskets[0]
			var rect: Rect2 = basket.draw_rect
			_check(basket.foot == Vector2(395, 1015) and rect.size == Vector2(80, 80)
				and (rect.position + rect.size * source_pivot / source_size).is_equal_approx(basket.foot),
				mode + " preserves the seed basket's field position and Blender ground pivot")
			_check(Terrain.village_scenery_blockers().has(basket.footprint),
				mode + " keeps the seed basket out of off-road walking")
	var village_count := Terrain.VILLAGE_LANDMARKS.size()
	_check(Terrain.map_features("base").landmarks.size() == village_count and village_count > 0,
		"the village scenery appears in the base map as well")
	for index in village_count:
		var item: Dictionary = full.landmarks[index]
		for edge: Array in expanded.content.paths.edges:
			_check(not PropLayout.segment_intersects_rect(nodes[int(edge[0])], nodes[int(edge[1])], item.footprint.grow(8.0)),
				"village scenery stays clear of the graph: " + str(item.foot))
	for index in Terrain.FULL_LANDMARKS.size():
		var item: Dictionary = full.landmarks[village_count + index]
		var authored: Array = Terrain.FULL_LANDMARKS[index]
		var raw_foot := Vector2(authored[1][0], authored[1][1])
		var art_size := Vector2(authored[2][0], authored[2][1])
		_check(item.foot == Terrain.V2.point(raw_foot) and item.draw_rect.size == art_size,
			"landmark moves its foot while keeping visual size")
		var footprint: Rect2 = item.footprint
		var art: Texture2D = Terrain.ART[item.asset]
		var draw_rect: Rect2 = item.draw_rect
		_check(art.get_image() != null and Terrain.WORLD.BOUNDS.encloses(draw_rect), "landmark frame fits the visible world")
		if item.asset == "bench":
			_check(item.foot.distance_to(nodes[2049]) < 180.0, "viewpoint bench sits by the real walking destination")
		_check(footprint.has_area(), "only raised scenery remains in the outer landmark layer")
		for foot: Vector2 in [footprint.get_center(), footprint.position, footprint.end,
				Vector2(footprint.end.x, footprint.position.y), Vector2(footprint.position.x, footprint.end.y)]:
			_check(not Land.allows_segment(foot, foot, "full", 8.0), "raised landmark foot stays outside off-road walking: " + str(foot))
		for edge: Array in expanded.content.paths.edges:
			_check(not PropLayout.segment_intersects_rect(nodes[int(edge[0])], nodes[int(edge[1])], footprint.grow(8.0)),
				"raised landmark stays clear of the existing graph's walking band")
	_check(Terrain.GROVE.get_image() != null and Terrain.grove_rect.end.y < nodes[2003].y - 8.0
		and Terrain.grove_rect.size == Terrain.GROVE_SOURCE_RECT.size,
		"forest grove finishes north of the forest entrance and stage")
	_check(nodes.has(2050) and not Terrain.ART.has("mat")
		and not full.landmarks.any(func(item: Dictionary) -> bool: return item.asset == "rest_mat"),
		"the southeast natural rest point remains without fixed mat artwork")
	var observer: Vector2 = nodes[2060]
	_check(observer == Terrain.V2.point(Vector2(2150, 305)), "forest observation point follows the full layout")
	var usagi: Dictionary = base.residents.filter(func(resident: Dictionary) -> bool: return resident.id == "usagi")[0]
	var frames := load(String(usagi.walk)) as SpriteFrames
	var idle := frames.get_frame_texture("idle_S", 0)
	var sprite_top := idle.get_image().get_used_rect().position.y
	var pivot := FrameGeometry.RUNTIME_FOOT_PIVOT if idle.get_width() == FrameGeometry.RUNTIME_FRAME_SIZE else FrameGeometry.FOOT_PIVOT
	var head_y := observer.y + (sprite_top - pivot.y) * FrameGeometry.fit_scale(frames) + FrameGeometry.AGENT_GROUND_SINK
	_check(head_y - Terrain.grove_rect.end.y >= 8.0, "even Usagi's ears clear the forest grove by 8px at the observation point")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("DISTRICT TERRAIN: " + message)
