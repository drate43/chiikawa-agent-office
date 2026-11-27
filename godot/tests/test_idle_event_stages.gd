extends SceneTree

const Stages := preload("res://scripts/idle_game/idle_event_stages.gd")
const MapModes := preload("res://scripts/idle_game/idle_map_modes.gd")
const Graph := preload("res://scripts/idle_game/idle_route_graph.gd")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE EVENT STAGES FAIL: " + message)


func _run() -> void:
	var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/village.json"))
	var events: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world_events.json"))
	var v14 := {}
	var v06 := {}
	for event: Dictionary in events.events:
		if event.id == "V14":
			v14 = event
		elif event.id == "V06":
			v06 = event
	var entrance := Vector2(content.activities.eat.goal[0], content.activities.eat.goal[1])
	for mode in ["base", "east"]:
		var map: Dictionary = MapModes.build(content, mode)
		var graph: AStar2D = Graph.build(map.content.paths)
		# Current market paths may already supply a safe stage; judge clearance, not node absence.
		var existing := Stages.resolve(v14, graph, map.bounds, entrance)
		_check(existing.status == "ready" and existing.stage.distance_to(entrance) >= Stages.DOOR_DISTANCE,
			mode + " existing market stage preserves the ramen doorway clearance")
		var doorway := AStar2D.new()
		doorway.add_point(1, entrance + Vector2(-70, -20))
		_check(Stages.resolve(v14, doorway, map.bounds, entrance).status == "unsupported",
			mode + " rejects a snapped candidate inside the doorway clearance")
		_check(Stages.resolve(v06, graph, map.bounds, entrance).status == "unsupported",
			"unsafe witness offset is not snapped onto a road")
		var connected: AStar2D = Graph.build(Stages.with_venue_nodes(map.content).paths)
		var connected_v06: Dictionary = Stages.resolve(v06, connected, map.bounds, entrance)
		_check(connected_v06.status == "ready" and connected_v06.targets.witness.node_id == 1802,
			mode + " added witness path makes V06 stage safe")
		var ready := Stages.resolve(v14, connected, map.bounds, entrance)
		_check(ready.status == "ready", mode + " added stage path makes V14 safe")
		if ready.status == "ready":
			_check(connected.get_point_position(ready.targets.lead.node_id) == ready.stage,
				"stage is an actual graph node")
			var occupied: Array = [ready.stage]
			var alternate := Stages.resolve(v14, connected, map.bounds, entrance, occupied)
			if alternate.status == "ready":
				_check(alternate.stage != ready.stage, "an occupied stage selects a different graph point")
				occupied.append(alternate.stage)
			_check(Stages.resolve(v14, connected, map.bounds, entrance, occupied).status == "busy",
				"all occupied stages delay the event")
			var protected: Array = []
			for point: Vector2 in occupied:
				protected.append(Rect2(point - Vector2(10, 10), Vector2(20, 20)))
			_check(Stages.resolve(v14, connected, map.bounds, entrance, [], protected).status == "busy",
				"all protected stages delay the event")
		_check(Stages.resolve({"stage": {"zone": "battle", "points": [[100, 100]]}}, graph, map.bounds, entrance).status == "unsupported", "missing battle is unsupported")
		_check(Stages.resolve({"zone_quiet": "forest_marron"}, graph, map.bounds, entrance).status == "unsupported", "missing forest quiet zone is unsupported")
	if failures == 0:
		print("IDLE EVENT STAGES PASS")
	quit(1 if failures else 0)
