extends SceneTree

const Layout := preload("res://scripts/idle_game/idle_v2_layout.gd")
const MapModes := preload("res://scripts/idle_game/idle_map_modes.gd")
const Extension := preload("res://scripts/idle_game/idle_event_map_extension.gd")
const Routes := preload("res://scripts/idle_game/idle_route_graph.gd")
const WalkableLand := preload("res://scripts/idle_game/idle_walkable_land.gd")
const Terrain := preload("res://scripts/idle_game/idle_open_ground.gd")
const OBSERVATION := 2060
const FOREST_PASS := 2013

var failures := 0
var checks := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("IDLE FOREST ROUTES FAIL: " + message)


func _run() -> void:
	var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/village.json"))
	for mode in ["base", "east"]:
		var small: Dictionary = MapModes.build(content, mode)
		var small_graph := Routes.build(small.content.paths)
		_check(small.ok and not small_graph.has_point(OBSERVATION), mode + " has no forest observation spur")
	var full: Dictionary = Extension.build(content)
	var graph := Routes.build(full.content.paths)
	_check(full.ok and graph.has_point(OBSERVATION), "full mode builds the observation spur")
	if graph.has_point(OBSERVATION):
		var perch := graph.get_point_position(OBSERVATION)
		var approach := graph.get_point_position(FOREST_PASS)
		var forest: Dictionary = full.zones.forest
		_check(perch == Layout.point(Vector2(2150, 305)) and forest.bounds.has_point(perch),
			"observation lies inside the forest at the projected coordinate")
		_check(graph.get_point_connections(OBSERVATION) == PackedInt64Array([FOREST_PASS]),
			"the observation spur attaches to the existing forest passage")
		_check(not Extension.WALK_NODES.has(OBSERVATION)
			and forest.stage_nodes == [2004, 2003] and not forest.stage_nodes.has(OBSERVATION),
			"observation, generic through-walking and forest event stages have distinct goals")
		for entrance in [1, 1004, 2008]:
			var inbound := graph.get_id_path(entrance, OBSERVATION)
			var outbound := graph.get_id_path(OBSERVATION, entrance)
			_check(inbound.size() >= 3 and inbound[-2] == FOREST_PASS and outbound.size() >= 3 and outbound[1] == FOREST_PASS,
				"entrance %d reaches and leaves the observation spur via the forest passage" % entrance)
		for radius in [8.0, 16.0]:
			_check(WalkableLand.allows_segment(approach, perch, "full", radius)
				and WalkableLand.allows_segment(perch, approach, "full", radius),
				"observation route gives feet and yielding room in both directions (%.0fpx radius)" % radius)
		_check(perch.y - Terrain.grove_rect.end.y >= 80.0, "an 80px resident fits below the woodland artwork")
		_check(not WalkableLand.allows_segment(approach, graph.get_point_position(2004), "full", 8.0),
			"the observation branch keeps the north event stage on its existing dedicated approach")
	print("IDLE FOREST ROUTES: %d/%d PASS" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)
