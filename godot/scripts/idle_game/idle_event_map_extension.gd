extends RefCounted

const MapModes := preload("res://scripts/idle_game/idle_map_modes.gd")
const V2Layout := preload("res://scripts/idle_game/idle_v2_layout.gd")
const WalkableLand := preload("res://scripts/idle_game/idle_walkable_land.gd")
const BOUNDS := V2Layout.BOUNDS
const NODE_ROWS := [
	{"id": 2001, "point": [1850, 420]},
	{"id": 2002, "point": [2000, 420]},
	{"id": 2003, "point": [2000, 250]},
	{"id": 2004, "point": [2100, 250]},
	{"id": 2005, "point": [2400, 250]},
	{"id": 2006, "point": [2500, 250]},
	{"id": 2007, "point": [2000, 700]},
	{"id": 2008, "point": [2100, 700]},
	{"id": 2009, "point": [2400, 700]},
	{"id": 2010, "point": [2500, 700]},
	{"id": 2011, "point": [2200, 1150]},
	{"id": 2012, "point": [2300, 1150]},
	{"id": 2013, "point": [2100, 345]},
	{"id": 2014, "point": [2100, 800]},
	{"id": 2015, "point": [2500, 800]},
	{"id": 2016, "point": [2300, 1245]},
	{"id": 2017, "point": [618, 890]},
	{"id": 2018, "point": [470, 1060]},
	{"id": 2019, "point": [430, 1260]},
	{"id": 2020, "point": [760, 1370]},
	{"id": 2021, "point": [1170, 1340]},
	{"id": 2022, "point": [1500, 1195]},
	{"id": 2023, "point": [1800, 1120]},
	{"id": 2024, "point": [657, 457]},
	{"id": 2025, "point": [2330, 420]},
	{"id": 2026, "point": [1950, 620]},
	{"id": 2027, "point": [2150, 620]},
	{"id": 2028, "point": [2370, 620]},
	{"id": 2029, "point": [2560, 620]},
	{"id": 2030, "point": [2500, 278]},
	{"id": 2031, "point": [2400, 278]},
	{"id": 2040, "point": [2850, 700]},
	{"id": 2041, "point": [3050, 700]},
	{"id": 2042, "point": [3050, 920]},
	{"id": 2043, "point": [3050, 1300]},
	{"id": 2044, "point": [2800, 1370]},
	{"id": 2045, "point": [2940, 620]},
	{"id": 2046, "point": [3120, 620]},
	{"id": 2047, "point": [2940, 1080]},
	{"id": 2048, "point": [3120, 1080]},
	{"id": 2049, "point": [2850, 770]},
	{"id": 2050, "point": [2880, 1240]},
	{"id": 2051, "point": [280, 1030]},
	{"id": 2052, "point": [310, 1190]},
	{"id": 2060, "point": [2150, 305]},
	# Both companions pass the notice board on one trail, then spread out on the clearing.
	{"id": 2061, "point": [2405, 320]},
	# A companion can watch the quartet without standing on the lead's feet.
	{"id": 2062, "point": [1940, 250]},
]
# The outer walking loop enters from the west, outside the workfield and its report queue.
const SOUTH_EDGES := [[74, 2024], [2017, 2018], [2018, 2019], [87, 2051], [2051, 2052], [2052, 2019],
	[2019, 2020], [2020, 2021],
	[2021, 2022], [2022, 2023], [2023, 2011]]
const CONNECTOR_EDGES := [[1006, 2007], [2012, 2010], [2002, 2013], [2004, 2013], [2013, 2008], [2008, 2014], [2010, 2015], [2012, 2016], [2007, 2026], [2008, 2027], [2009, 2028], [2010, 2029]]
const EDGES := [[1004, 2001], [2001, 2002], [2002, 2003], [2003, 2004], [2003, 2062], [2002, 2025], [2025, 2061], [2061, 2005], [2061, 2006], [2005, 2006],
	[2002, 2007], [2007, 2008], [2008, 2009], [2009, 2010], [2008, 2011], [2011, 2012],
	[2006, 2030], [2005, 2031], [2010, 2040], [2040, 2041], [2041, 2042],
	[2042, 2043], [2043, 2044], [2044, 2016], [2041, 2045], [2041, 2046],
	[2043, 2047], [2043, 2048], [2040, 2049], [2044, 2050], [2013, 2060]]
const WALK_NODES := [2013, 2014, 2015, 2016, 2019, 2021, 2023, 2042, 2044]
const SOURCE_ZONES := {
	"forest": {"bounds": Rect2(1920, 110, 360, 280), "stage_nodes": [2004, 2003], "texture": "res://assets/candidates/forest_ground_clearing_20261030/scene.png"},
	"battle": {"bounds": Rect2(2320, 110, 360, 280), "stage_nodes": [2006, 2005], "texture": "res://assets/candidates/battle_ground_clearing_20261030/scene_muted_v2.png"},
	"meadow": {"bounds": Rect2(1920, 560, 360, 280), "stage_nodes": [2027, 2026], "texture": "res://assets/candidates/village_meadow_ground_20261030/meadow_ground.png"},
	"riverside": {"bounds": Rect2(2320, 560, 360, 280), "stage_nodes": [2029, 2028], "texture": "res://assets/candidates/village_riverside_ground_20261030/riverside_ground.png"},
	"outer_living": {"bounds": Rect2(2120, 1010, 360, 280), "stage_nodes": [2012, 2011], "texture": "res://assets/candidates/outer_living_ground_20261030/ground_520x347.png"},
	"east_walk": {"bounds": Rect2(2800, 550, 360, 280), "stage_nodes": [2045, 2046], "texture": "res://assets/candidates/village_meadow_ground_20261030/meadow_ground.png"},
	"southeast_rest": {"bounds": Rect2(2800, 1050, 360, 280), "stage_nodes": [2047, 2048], "texture": "res://assets/candidates/outer_living_ground_20261030/ground_520x347.png"},
}


static var ZONES := _relayout_zones()


static func _relayout_zones() -> Dictionary:
	var result := SOURCE_ZONES.duplicate(true)
	for zone: Dictionary in result.values():
		zone.bounds = V2Layout.rectangle(zone.bounds)
	return result


static func build(content: Dictionary) -> Dictionary:
	var copy := content.duplicate(true)
	var ids := {}
	for node: Dictionary in copy.paths.nodes:
		ids[int(node.id)] = true
	if not ids.has(1004):
		var east: Dictionary = MapModes.build(content, "east")
		if not east.ok:
			return east
		copy = east.content
		ids.clear()
		for node: Dictionary in copy.paths.nodes:
			ids[int(node.id)] = true
	var added_nodes := NODE_ROWS + V2Layout.FULL_VILLAGE_NODES
	for node: Dictionary in added_nodes:
		if ids.has(int(node.id)):
			return {"ok": false, "reason": "node_conflict"}
	copy.paths.nodes.append_array(added_nodes.duplicate(true))
	# Base paths already use world coordinates, including the south study yard.
	var projected := {}
	for node: Dictionary in MapModes.EAST_NODES + added_nodes:
		projected[int(node.id)] = true
	for node: Dictionary in copy.paths.nodes:
		if not projected.has(int(node.id)):
			continue
		var position := V2Layout.point(Vector2(node.point[0], node.point[1]))
		node.point = [position.x, position.y]
	copy.paths.edges.append_array(EDGES.duplicate(true))
	copy.paths.edges.append_array(CONNECTOR_EDGES.duplicate(true))
	copy.paths.edges.append_array(SOUTH_EDGES.duplicate(true))
	copy.paths.edges.append_array(V2Layout.FULL_VILLAGE_EDGES.duplicate(true))
	return {"ok": true, "content": copy, "bounds": BOUNDS, "zones": ZONES.duplicate(true),
		"east_background": {"path": MapModes.EAST_BACKGROUND, "rect": V2Layout.rectangle(Rect2(1450, 350, 330, 171)), "approved": false}}


# Stage positions are graph nodes, not the V1 world's unrelated absolute coordinates.
static func stage(zone: String, graph: AStar2D, occupied_points: Array = [], protected_rects: Array = [], start_nodes: Array = []) -> Dictionary:
	if not ZONES.has(zone):
		return {"status": "unsupported"}
	var found := false
	for node_id in ZONES[zone].stage_nodes:
		if not graph.has_point(node_id):
			continue
		var point := graph.get_point_position(node_id)
		if not ZONES[zone].bounds.has_point(point):
			continue
		var reachable := true
		for start in start_nodes:
			if not graph.has_point(int(start)) or graph.get_id_path(int(start), node_id).is_empty() or graph.get_id_path(node_id, int(start)).is_empty():
				reachable = false
		if not reachable:
			continue
		found = true
		var blocked := false
		for occupant: Vector2 in occupied_points:
			if point.distance_to(occupant) < 96.0:
				blocked = true
		for rect: Rect2 in protected_rects:
			if rect.has_point(point):
				blocked = true
		if not blocked:
			return {"status": "ready", "node_id": node_id, "position": point}
	return {"status": "busy" if found else "unsupported"}


static func zone_quiet(zone: String, reserved_points: Array, active_zones: Array) -> bool:
	var canonical := "forest" if zone == "forest_marron" else zone
	if not ZONES.has(canonical) or zone in active_zones or canonical in active_zones:
		return false
	for point: Vector2 in reserved_points:
		if ZONES[canonical].bounds.has_point(point):
			return false
	return true


static func can_shrink(actor_positions: Array, route_points: Array, target_bounds: Rect2) -> bool:
	for point in actor_positions + route_points:
		if not point is Vector2 or not target_bounds.has_point(point) \
				or point.x > V2Layout.CENTRAL_EDGE.x or point.y >= MapModes.BASE_BOUNDS.end.y:
			return false
		if point.y >= V2Layout.CENTRAL_EDGE.y and not WalkableLand.SOUTH_WORK_LAND.has_point(point):
			return false
	for point in route_points:
		for node: Dictionary in NODE_ROWS:
			if point.is_equal_approx(V2Layout.point(Vector2(node.point[0], node.point[1]))):
				return false
	return true
