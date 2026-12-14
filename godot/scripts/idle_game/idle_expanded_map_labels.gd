extends Node2D

const Terrain := preload("res://scripts/idle_game/idle_open_ground.gd")
const Layout := preload("res://scripts/idle_game/idle_prop_layout.gd")
const VillageLayout := preload("res://scripts/idle_game/idle_v2_layout.gd")
const ZONE_FEATURES := {"forest": "forest", "battle": "training", "meadow": "meadow",
	"riverside": "riverside", "outer_living": "outer_living", "east_walk": "east_walk",
	"southeast_rest": "southeast_rest"}
const STOP_ZONES := ["outer_living", "east_walk", "southeast_rest"]
var connectors: Dictionary = {}
var worn_tracks: Array[Dictionary] = []


func configure(map_mode: String, zones: Dictionary, graph: AStar2D) -> void:
	connectors.clear()
	for child in get_children():
		remove_child(child)
		child.queue_free()
	worn_tracks = VillageLayout.worn_tracks(graph, map_mode)
	if map_mode != "full":
		queue_redraw()
		return
	var features: Dictionary = Terrain.map_features(map_mode)
	var occupied: Array[Rect2] = [Terrain.grove_rect]
	for landmark: Dictionary in features.landmarks:
		occupied.append(landmark.draw_rect)
	for key: String in ZONE_FEATURES:
		if not zones.has(key):
			continue
		var area := {}
		for item: Dictionary in features.areas:
			if item.id == ZONE_FEATURES[key]:
				area = item
				break
		if area.is_empty():
			continue
		var label := Label.new()
		var is_stop := key in STOP_ZONES
		label.name = key
		label.text = area.title if is_stop else "%s\n%s" % [area.title, area.purpose]
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_font_size_override("font_size", 20 if is_stop else 26)
		label.add_theme_color_override("font_color", Color("#523b49"))
		label.add_theme_color_override("font_outline_color", Color("#fff8e9"))
		label.add_theme_constant_override("outline_size", 3 if is_stop else 4)
		add_child(label)
		var label_size := label.get_combined_minimum_size()
		var center: Vector2 = area.center
		var position := _label_position(center, label_size, graph, occupied, is_stop)
		if not position.is_finite():
			remove_child(label)
			label.free()
			continue
		label.position = position
		var rect := Rect2(position, label_size)
		occupied.append(rect.grow(12.0))
		var start := center.clamp(rect.position, rect.end)
		connectors[key] = {"start": start, "target": center, "stop": is_stop}
	queue_redraw()


func avoid_resident_bodies(bodies: Array[Rect2], training_busy := false, view := Rect2()) -> void:
	for label: Label in get_children():
		var text_bounds := Rect2(label.position, label.size).grow(8.0)
		var line: Dictionary = connectors[String(label.name)]
		var clipped := view.has_area() and not view.encloses(text_bounds)
		var covered := clipped or (training_busy and label.name == "battle") or bodies.any(func(body: Rect2) -> bool:
			return text_bounds.intersects(body) or Layout.segment_intersects_rect(line.start, line.target, body))
		if label.visible == covered:
			label.visible = not covered
			queue_redraw()


func _label_position(center: Vector2, size: Vector2, graph: AStar2D, occupied: Array[Rect2], is_stop: bool) -> Vector2:
	for gap in ([38.0, 52.0, 72.0, 96.0] if is_stop else [42.0, 64.0, 92.0, 128.0, 175.0]):
		for offset: Vector2 in [Vector2(-size.x / 2.0, -size.y - gap), Vector2(gap, -size.y / 2.0),
				Vector2(-size.x / 2.0, gap), Vector2(-size.x - gap, -size.y / 2.0),
				Vector2(gap, -size.y - gap), Vector2(-size.x - gap, -size.y - gap),
				Vector2(gap, gap), Vector2(-size.x - gap, gap)]:
			var rect := Rect2(center + offset, size)
			if not Terrain.WORLD.BOUNDS.encloses(rect) or occupied.any(func(other: Rect2): return rect.intersects(other)):
				continue
			var clear := true
			for segment in range(Terrain.water.size() - 1):
				if Layout.segment_intersects_rect(Terrain.water[segment], Terrain.water[segment + 1], rect.grow(36.0)):
					clear = false
					break
			if not clear:
				continue
			for id in graph.get_point_ids():
				for next in graph.get_point_connections(id):
					if next > id and Layout.segment_intersects_rect(graph.get_point_position(id),
							graph.get_point_position(next), rect.grow(25.0)):
						clear = false
						break
				if not clear:
					break
			if clear:
				return rect.position
	return Vector2.INF


func _draw() -> void:
	for label: Label in get_children():
		if not label.visible:
			continue
		var connector: Dictionary = connectors[String(label.name)]
		var tint := Color(0.40, 0.34, 0.30, 0.22 if connector.stop else 0.35)
		draw_line(connector.start, connector.target, tint, 1.5, true)
		draw_circle(connector.target, 2.0 if connector.stop else 3.0, tint)
