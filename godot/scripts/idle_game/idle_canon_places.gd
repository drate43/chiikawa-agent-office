extends RefCounted

const PropLayout := preload("res://scripts/idle_game/idle_prop_layout.gd")
const BOOK := preload("res://assets/candidates/chiikawa_study_book_original_ref_v2/book_runtime.png")
const FacilityExteriors := preload("res://scripts/idle_game/idle_facility_exteriors.gd")
const CLEARANCE := 8.0
const INK := Color("#604934")

var _places := {}
var _installed := {}
var _covered_titles: Array[String] = []
var bookshop_open := false
var yard_preview: Texture2D
var yard_ground: Texture2D


func configure(data: Dictionary) -> void:
	_places = data.get("places", {}).duplicate(true)
	_installed.clear()
	yard_preview = _load_texture(String(data.get("yard_preview_asset", "")))
	yard_ground = _load_texture(String(data.get("yard_ground_asset", "")))


func _load_texture(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	if not FileAccess.file_exists(path):
		return null
	var image := Image.load_from_file(path)
	return ImageTexture.create_from_image(image) if image != null and not image.is_empty() else null


func place(place_id: String) -> Dictionary:
	if _places.has(place_id):
		return _places[place_id].duplicate(true)
	for site: Dictionary in _places.values():
		if site.get("activity") == place_id:
			return site.duplicate(true)
	return {}


# Called with fresh map content before AStar2D is built. Returns false without
# changing the caller's paths or activities if a destination conflicts.
func install(content: Dictionary, bounds: Rect2, obstacles: Array = []) -> bool:
	_installed.clear()
	var node_positions := {}
	for node: Dictionary in content.paths.nodes:
		node_positions[int(node.id)] = _point(node.point)
	var layouts := {}
	var blocked := obstacles.duplicate()
	for resident: Dictionary in content.residents:
		var visual: Dictionary = resident.get("home_visual", {})
		if not visual.is_empty():
			blocked.append(Rect2(_point(resident.home) - _point(visual.pivot), _point(visual.size)))
	for id: String in _places:
		var site: Dictionary = _places[id]
		if not site.has("activity"):
			continue
		var shape: Array = site.footprint
		var footprint := Rect2(shape[0], shape[1], shape[2], shape[3])
		if not bounds.encloses(footprint.grow(CLEARANCE)) \
				or blocked.any(func(rect: Rect2) -> bool: return rect.intersects(footprint.grow(CLEARANCE))):
			return false
		for edge: Array in content.paths.edges:
			if PropLayout.segment_intersects_rect(node_positions[int(edge[0])], node_positions[int(edge[1])],
					footprint.grow(CLEARANCE)):
				return false
		blocked.append(footprint)
		layouts[id] = {"footprint": footprint}
	var nodes: Array = []
	var edges: Array = []
	var activities := {}
	for id: String in layouts:
		var site: Dictionary = _places[id]
		var previous := int(site.connection)
		if not node_positions.has(previous) or content.activities.has(site.activity) or site.spur.is_empty():
			return false
		var trail := PackedVector2Array([node_positions[previous]])
		for node: Dictionary in site.spur:
			var node_id := int(node.id)
			var next := _point(node.point)
			if node_positions.has(node_id) or not bounds.grow(-CLEARANCE).has_point(next) \
					or blocked.any(func(rect: Rect2) -> bool:
						return PropLayout.segment_intersects_rect(trail[-1], next, rect.grow(CLEARANCE))):
				return false
			node_positions[node_id] = next
			nodes.append(node.duplicate())
			edges.append([previous, node_id])
			trail.append(next)
			previous = node_id
		layouts[id].trail = trail
		var approaches := [previous]
		if site.has("counter"):
			var node: Dictionary = site.counter.node
			var start := int(site.counter.connection)
			var counter_id := int(node.id)
			var point := _point(node.point)
			if node_positions.has(counter_id) or not node_positions.has(start) or not bounds.grow(-CLEARANCE).has_point(point) \
					or blocked.any(func(rect: Rect2) -> bool:
						return PropLayout.segment_intersects_rect(node_positions[start], point, rect.grow(CLEARANCE))):
				return false
			node_positions[counter_id] = point
			nodes.append(node.duplicate())
			edges.append([start, counter_id])
			approaches.append(counter_id)
			layouts[id].counter = point
		activities[site.activity] = {"goal": site.spur.back().point.duplicate(), "approaches": approaches,
			"duration": site.duration, "actor_action": site.actor_action, "cue": site.cue}
	content.paths.nodes.append_array(nodes)
	content.paths.edges.append_array(edges)
	content.activities.merge(activities)
	_installed = layouts
	return true


func blocking_rects() -> Array[Rect2]:
	var result: Array[Rect2] = []
	for layout: Dictionary in _installed.values():
		result.append(layout.footprint)
	return result


func _title(id: String) -> String:
	return "헌책방 · 영업 중" if id == "bookshop" and bookshop_open else _places[id].title


func protect_titles(hud: Array[Rect2], view: Rect2) -> bool:
	var covered: Array[String] = []
	for id: String in _installed:
		var plate := _title_rect(_installed[id].footprint, _title(id))
		if not view.encloses(plate) or hud.any(func(rect: Rect2) -> bool: return rect.intersects(plate)):
			covered.append(id)
	if _covered_titles == covered:
		return false
	_covered_titles = covered
	return true


func hit_test(world_point: Vector2) -> String:
	for id: String in _installed:
		var layout: Dictionary = _installed[id]
		var footprint: Rect2 = layout.footprint
		var title := _title(id)
		if footprint.has_point(world_point) or (id not in _covered_titles and _title_rect(footprint, title).has_point(world_point)) \
				or world_point.distance_to(layout.trail[-1]) <= 15.0 \
				or (layout.has("counter") and world_point.distance_to(layout.counter) <= 15.0):
			return _places[id].activity
	return ""


func draw_facilities(canvas: CanvasItem) -> void:
	for id: String in _installed:
		var area: Rect2 = _installed[id].footprint
		var center := area.get_center().x
		if id == "bookshop":
			FacilityExteriors.draw_facade(canvas, "bookshop_v2", Vector2(center, area.end.y - 3.0))
		else:
			var parts := _study_table_parts(area)
			var top: Rect2 = parts[0]
			for leg: Rect2 in parts.slice(1):
				canvas.draw_rect(leg, INK)
			canvas.draw_rect(top, Color("#dfb780"))
			canvas.draw_rect(top, INK, false, 2.0)
			canvas.draw_texture_rect(BOOK, Rect2(center - 12, top.position.y + 2, 24, 16), false)
		if id in _covered_titles:
			continue
		var font := ThemeDB.fallback_font
		var font_size := 14
		var title := _title(id)
		var label := _title_rect(area, title)
		canvas.draw_rect(label, Color("#fff2d6"))
		canvas.draw_rect(label, Color("#a98262"), false, 1.0)
		canvas.draw_string(font, label.position + Vector2(0, 14), title, HORIZONTAL_ALIGNMENT_CENTER, label.size.x, font_size, INK)


func _study_table_parts(area: Rect2) -> Array[Rect2]:
	var top := Rect2(area.position + Vector2(1, 12), Vector2(area.size.x - 2, 22))
	var left_leg := Rect2(top.position + Vector2(10, 21), Vector2(5, 15))
	var right_leg := Rect2(top.end - Vector2(15, 1), Vector2(5, 15))
	return [top, left_leg, right_leg]


func _title_rect(area: Rect2, title: String) -> Rect2:
	var width := ThemeDB.fallback_font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 10.0
	var position := Vector2(area.get_center().x - width / 2.0, area.position.y - 11.0)
	return Rect2(position, Vector2(width, 19.0))


func _point(value: Array) -> Vector2:
	return Vector2(value[0], value[1])
