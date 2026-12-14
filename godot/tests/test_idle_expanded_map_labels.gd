extends SceneTree

const Labels := preload("res://scripts/idle_game/idle_expanded_map_labels.gd")
const Extension := preload("res://scripts/idle_game/idle_event_map_extension.gd")
const Graph := preload("res://scripts/idle_game/idle_route_graph.gd")
var failures := 0


class MapInput:
	extends Node
	var buttons: Array[int] = []

	func _unhandled_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			buttons.append(event.button_index)


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("EXPANDED MAP LABELS FAIL: " + message)


func _run() -> void:
	var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/village.json"))
	var built: Dictionary = Extension.build(content)
	var graph: AStar2D = Graph.build(built.content.paths)
	var zones_before: Dictionary = built.zones.duplicate(true)
	var points_before := graph.get_point_ids()
	var connections_before := {}
	for id in points_before:
		connections_before[id] = graph.get_point_connections(id)
	var labels := Labels.new()
	root.add_child(labels)
	labels.configure("full", built.zones, graph)
	await process_frame
	_check(labels.visible and labels.get_child_count() == 7, "full mode labels four districts and three smaller stops")
	for id in ["forest", "battle", "meadow", "riverside", "outer_living", "east_walk", "southeast_rest"]:
		_check(labels.has_node(id), "missing label " + id)
	_check(labels.connectors.size() == 7, "every displayed label points to its actual living center")
	_check(not labels.has_node("south_loop") and not labels.has_node("south_crossing"), "the natural loop has no redundant district titles")
	for zone in built.zones:
		_check(labels.connectors.has(zone), zone + " has a connector")
		if not labels.connectors.has(zone):
			continue
		var target: Vector2 = labels.connectors[zone].target
		var feature := {}
		for item: Dictionary in Labels.Terrain.map_features("full").areas:
			if item.id == Labels.ZONE_FEATURES[zone]:
				feature = item
		_check(target == feature.center, zone + " connector reaches its shared destination center")
		var label: Label = labels.get_node(zone)
		_check(label.text == feature.title and not label.text.contains("\n"), zone + " shows only its map name")
		_check(label.tooltip_text == feature.purpose, zone + " keeps its description available on hover")
		var label_rect := Rect2(label.position, label.get_combined_minimum_size()).grow(0.1)
		_check(label_rect.has_point(labels.connectors[zone].start), zone + " connector starts at its label")
	for label: Label in labels.get_children():
		_check(label.mouse_filter == Control.MOUSE_FILTER_PASS, "map gestures pass through labels")
		var font_size := label.get_theme_font_size("font_size")
		_check(font_size == Labels.STOP_FONT if label.name in Labels.STOP_ZONES else font_size == Labels.DISTRICT_FONT,
			"small stops use a smaller label than the main districts")
		var rect := Rect2(label.position, label.get_combined_minimum_size())
		_check(built.bounds.encloses(rect), label.name + " stays in the compact map")
		_check(not rect.intersects(Labels.Terrain.grove_rect), label.name + " clears the grove artwork")
		for item: Dictionary in Labels.Terrain.map_features("full").landmarks:
			_check(not rect.intersects(item.draw_rect), label.name + " clears all raised scenery")
		for segment in range(Labels.Terrain.water.size() - 1):
			_check(not Labels.Layout.segment_intersects_rect(Labels.Terrain.water[segment],
				Labels.Terrain.water[segment + 1], rect.grow(36.0)), label.name + " stays off the creek")
		for other: Label in labels.get_children():
			if label != other:
				_check(not rect.intersects(Rect2(other.position, other.get_combined_minimum_size())), "labels do not overlap")
		for id in points_before:
			var from := graph.get_point_position(id)
			for next in connections_before[id]:
				var to := graph.get_point_position(next)
				var samples := int(ceil(from.distance_to(to) / 5.0))
				for i in range(samples + 1):
					if rect.grow(25.0).has_point(from.lerp(to, float(i) / maxi(samples, 1))):
						_check(false, label.name + " overlaps a path")
						break
	labels.configure("full", built.zones, graph)
	_check(labels.get_child_count() == 7, "reconfigure does not duplicate labels")
	var riverside: Label = labels.get_node("riverside")
	var stop: Label = labels.get_node("east_walk")
	labels.avoid_resident_bodies([], false, built.bounds)
	for label: Label in labels.get_children():
		_check(label.visible == (label.name not in Labels.STOP_ZONES), "overview shows only districts: " + label.name)
	var detail := Rect2(stop.position - Vector2(320, 200), Vector2(640, 400))
	root.canvas_transform = Transform2D.IDENTITY.scaled(Vector2.ONE * 1.6)
	labels.avoid_resident_bodies([], false, detail)
	_check(stop.visible, "closer view reveals the stop")
	_check(stop.get_theme_font_size("font_size") * 1.6 < 16.0, "close zoom keeps the stop subordinate")
	_check(stop.get_rect().grow(0.1).has_point(labels.connectors.east_walk.start), "resized text stays on its leader")
	root.canvas_transform = Transform2D.IDENTITY.scaled(Vector2.ONE * 0.55)
	labels.avoid_resident_bodies([], false, detail)
	_check(not stop.visible, "narrow windows do not show unreadable stops")
	root.canvas_transform = Transform2D.IDENTITY
	labels.avoid_resident_bodies([Rect2(riverside.position, Vector2(16, 16))])
	_check(not riverside.visible, "a resident walking over the riverside label remains unobstructed")
	labels.avoid_resident_bodies([])
	_check(riverside.visible, "the label returns when the walking resident passes")
	labels.avoid_resident_bodies([], true)
	_check(not labels.get_node("battle").visible, "the encounter keeps the sign and its line out of the scene")
	labels.avoid_resident_bodies([Rect2(labels.connectors.battle.target - Vector2.ONE, Vector2(2, 2))])
	_check(not labels.get_node("battle").visible, "a leader line cannot cross a resident")
	labels.avoid_resident_bodies([])
	_check(labels.get_node("battle").visible, "the training ground sign returns")
	_check_map_gestures(riverside)
	labels.configure("east", built.zones, graph)
	_check(labels.get_child_count() == 0 and labels.connectors.is_empty(), "east clears labels and connectors")
	labels.configure("base", built.zones, graph)
	_check(labels.get_child_count() == 0 and labels.connectors.is_empty(), "base clears labels and connectors")
	_check(built.zones == zones_before and graph.get_point_ids() == points_before, "zone and graph inputs preserved")
	for id in points_before:
		_check(graph.get_point_connections(id) == connections_before[id], "graph connections preserved")
	labels.queue_free()
	if failures == 0:
		print("IDLE EXPANDED MAP LABELS PASS")
	quit(1 if failures else 0)


func _check_map_gestures(label: Label) -> void:
	var input := MapInput.new()
	root.add_child(input)
	var point := root.get_visible_rect().get_center()
	root.canvas_transform = Transform2D(0, point - label.get_rect().get_center())
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion, true)
	_check(root.gui_get_hovered_control() == label, "area purpose can be reached by hovering")
	for button in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_WHEEL_UP]:
		for pressed in [true, false]:
			var event := InputEventMouseButton.new()
			event.button_index = button
			event.pressed = pressed
			event.position = point
			root.push_input(event, true)
	_check(input.buttons == [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_WHEEL_UP], "map can pan and zoom over titles")
	root.canvas_transform = Transform2D.IDENTITY
	input.queue_free()
