extends Node2D

var regions: Dictionary = {}
var navigation_map := RID()


func _ready() -> void:
	navigation_map = NavigationServer2D.map_create()
	NavigationServer2D.map_set_use_async_iterations(navigation_map, false)
	NavigationServer2D.map_set_active(navigation_map, true)


func _exit_tree() -> void:
	if navigation_map.is_valid():
		NavigationServer2D.free_rid(navigation_map)
		navigation_map = RID()


func _outline(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y),
		rect.end, Vector2(rect.position.x, rect.end.y)])


func waypoint(actor: Node2D, target: Vector2, area: Rect2, blockers: Array, radius: float) -> Vector2:
	var obstacles := []
	for blocker: Rect2 in blockers:
		if area.intersects(blocker.grow(radius)):
			obstacles.append(blocker)
	var record: Dictionary = regions.get(area, {})
	if record.is_empty() or record.obstacles != obstacles:
		var region: NavigationRegion2D = record.get("region")
		if region == null:
			region = NavigationRegion2D.new()
			add_child(region)
			region.set_navigation_map(navigation_map)
		var source := NavigationMeshSourceGeometryData2D.new()
		source.add_traversable_outline(_outline(area))
		for rect: Rect2 in obstacles:
			source.add_obstruction_outline(_outline(rect.grow(1.0)))
		var polygon := NavigationPolygon.new()
		polygon.agent_radius = radius
		NavigationServer2D.bake_from_source_geometry_data(polygon, source)
		region.navigation_polygon = polygon
		NavigationServer2D.map_force_update(navigation_map)
		record = {"region": region, "obstacles": obstacles}
		regions[area] = record
	var agent := actor.get_node_or_null("ExplorationNavigation") as NavigationAgent2D
	if agent == null:
		agent = NavigationAgent2D.new()
		agent.name = "ExplorationNavigation"
		actor.add_child(agent)
		agent.set_navigation_map(navigation_map)
		agent.path_desired_distance = 1.0
		agent.target_desired_distance = 1.0
	var destination := to_global(target)
	var revision := [record.region.navigation_polygon, NavigationServer2D.map_get_iteration_id(navigation_map)]
	if agent.target_position != destination or agent.get_meta("revision", []) != revision:
		agent.target_position = destination
		agent.set_meta("revision", revision)
		agent.get_next_path_position()
		agent.set_meta("waypoint", 0)
	var path := agent.get_current_navigation_path()
	# The SceneTree may not have synchronized a newly published region yet.
	# The caller validates the full direct segment against bounds and occupancy.
	if path.is_empty():
		return target
	if path[-1].distance_to(destination) > 0.9:
		return Vector2.INF
	var cursor: int = agent.get_meta("waypoint", 0)
	while cursor < path.size() - 1 and actor.global_position.distance_to(path[cursor]) <= 0.05:
		cursor += 1
	agent.set_meta("waypoint", cursor)
	return to_local(path[cursor])
