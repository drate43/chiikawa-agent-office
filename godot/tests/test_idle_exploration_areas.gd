extends SceneTree

const Areas := preload("res://scripts/idle_game/idle_exploration_areas.gd")
const Rules := preload("res://scripts/rules/idle_exploration_rules.gd")
const Modes := preload("res://scripts/idle_game/idle_map_modes.gd")
const Extension := preload("res://scripts/idle_game/idle_event_map_extension.gd")
const Graph := preload("res://scripts/idle_game/idle_route_graph.gd")
const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("EXPLORATION AREAS FAIL: " + message)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/village.json"))
	var base: Dictionary = Modes.build(content, "base")
	var east: Dictionary = Modes.build(content, "east")
	var full: Dictionary = Extension.build(content)
	var base_graph: AStar2D = Graph.build(base.content.paths)
	var east_graph: AStar2D = Graph.build(east.content.paths)
	var graph: AStar2D = Graph.build(full.content.paths)
	_check(Areas.available(base_graph).keys() == [61] and Areas.available(east_graph).keys() == [61], "base and east expose only present entry")
	var available := Areas.available(graph)
	_check(available.size() == 5 and available.has(2049) and available.has(2050), "full map exposes all five entries")
	available.erase(61)
	_check(Areas.available(graph).has(61), "returned dictionary is independent")
	var path := "/private/tmp/idle-exploration-areas-%d.json" % OS.get_process_id()
	var village := SCENE.instantiate()
	village.save_path = path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	village.set_map_mode("full")
	village.materials = 40
	for id in ["cushion", "snack_basket", "tidy_basket"]:
		_check(village.place_prop(id), "fixture places " + id)
	var blockers: Array = village._exploration_blockers()
	for entry in Areas.AREAS:
		var area: Rect2 = Areas.AREAS[entry]
		var point := graph.get_point_position(entry)
		_check(graph.has_point(entry) and area.grow(-8.0).has_point(point), "entry %d has radius clearance" % entry)
		_check(not graph.get_id_path(1, entry).is_empty() and not graph.get_id_path(entry, 1).is_empty(), "entry %d has round trip" % entry)
		for zone in full.zones.values():
			for stage in zone.stage_nodes:
				_check(not area.grow(8.0).has_point(graph.get_point_position(stage)), "entry %d area clears event stages" % entry)
		var safe_count := 0
		var beyond_entry := []
		_check(area.encloses(Areas.ENTRY_CLEARINGS[entry]), "entry %d keeps its original approach surface" % entry)
		var inset := area.grow(-18.0)
		for x in range(7):
			for y in range(7):
				var candidate := inset.position + inset.size * Vector2(float(x) / 6.0, float(y) / 6.0)
				if candidate.distance_to(point) < 22.0:
					continue
				var on_road := false
				for node in graph.get_point_ids():
					for neighbor in graph.get_point_connections(node):
						if neighbor <= node:
							continue
						if candidate.distance_to(Geometry2D.get_closest_point_to_segment(candidate, graph.get_point_position(node), graph.get_point_position(neighbor))) < 30.0:
							on_road = true
				if on_road:
					continue
				var local := Rules.local_path(point, candidate, area, blockers, [], 8.0)
				var exit := Rules.exit_path(candidate, entry, point, area, blockers, [], 8.0)
				if local.ok and exit.ok and exit.entry_node == entry:
					safe_count += 1
					if not Areas.ENTRY_CLEARINGS[entry].has_point(candidate):
						beyond_entry.append(candidate)
		var span := 0.0
		for a: Vector2 in beyond_entry:
			for b: Vector2 in beyond_entry:
				span = maxf(span, a.distance_to(b))
		_check(span >= 130.0, "entry %d has separated road-clear destinations outside the old pocket" % entry)
		_check(safe_count >= 2, "entry %d has at least two road-clear local destinations and exits" % entry)
	village.queue_free()
	await process_frame
	for suffix in ["", ".tmp", ".bak"]:
		DirAccess.remove_absolute(path + suffix)
	print("IDLE EXPLORATION AREAS: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
