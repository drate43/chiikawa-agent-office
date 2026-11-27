extends SceneTree

const MapModes := preload("res://scripts/idle_game/idle_map_modes.gd")
const Graph := preload("res://scripts/idle_game/idle_route_graph.gd")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE MAP MODES FAIL: " + message)


func _run() -> void:
	var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/village.json"))
	var original := content.duplicate(true)
	var base := MapModes.build(content, null)
	_check(base.ok and base.mode == "base" and base.bounds == Rect2(0, 0, 1440, 1120), "legacy saves default to base map")
	_check(base.content == content and MapModes.restore_mode("unknown") == "base", "invalid mode restores safely")
	var east := MapModes.build(content, "east")
	_check(east.ok and east.bounds == Rect2(0, 0, 1800, 1120) and east.background.approved == false, "east bounds and unapproved candidate")
	_check(east.content.activities == content.activities and east.content.paths.narrow_passage == content.paths.narrow_passage, "existing goals and narrow passage preserved")
	_check(east.content.paths.nodes.size() == content.paths.nodes.size() + 7 and content == original, "extension does not mutate original")
	var graph: AStar2D = Graph.build(east.content.paths)
	_check(graph.are_points_connected(15, 1001) and graph.are_points_connected(24, 1007), "new region connects both sides")
	graph.set_point_disabled(16, true)
	_check(not graph.get_id_path(15, 24).is_empty(), "east route connects both sides when old segment is disabled")
	_check(not MapModes.can_return_to_base([Vector2(1500, 400)], []), "resident outside blocks shrink")
	_check(not MapModes.can_return_to_base([Vector2(1000, 400)], [Vector2(1500, 400)]), "outgoing route blocks shrink")
	_check(MapModes.can_return_to_base([Vector2(1000, 400)], [Vector2(1100, 400)]), "safe return once actors and routes are inside")
	var collision := content.duplicate(true)
	collision.paths.nodes.append({"id": 1001, "point": [1, 1]})
	_check(not MapModes.build(collision, "east").ok, "existing ids cannot be overwritten")
	if failures == 0:
		print("IDLE MAP MODES PASS")
	quit(1 if failures else 0)
