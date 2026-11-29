extends SceneTree

const Hub := preload("res://scripts/idle_game/idle_armor_hub.gd")
const Village := preload("res://scenes/idle_village.tscn")
const Staff := preload("res://scripts/idle_game/idle_venue_staff.gd")
const EventStaff := preload("res://scripts/idle_game/idle_event_staff.gd")
const RouteGraph := preload("res://scripts/idle_game/idle_route_graph.gd")
const VenueStages := preload("res://scripts/idle_game/idle_event_stages.gd")
const PropLayout := preload("res://scripts/idle_game/idle_prop_layout.gd")


class FacilityCanvas extends Node2D:
	var hub: RefCounted
	var drew := false

	func _draw() -> void:
		hub.draw_facilities(self)
		drew = true


var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var village: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/village.json"))
	var routed := VenueStages.with_venue_nodes(village)
	var graph := RouteGraph.build(routed.paths)
	var original_edges := graph.get_point_connections(35)
	var hub := Hub.new()
	var table := load(String(village.visual_assets.noodle_table)) as Texture2D
	hub.configure(village.activities, graph, table)
	var entrances := {"labor": [5221, 5222], "pochette": [42], "ramen": [5230]}
	var staff := {"labor": Vector2(558, 748), "pochette": Vector2(977, 254), "ramen": Vector2(1005, 583)}
	for venue: String in entrances:
		var venue_data: Dictionary = hub.anchors[venue]
		var approach_ids: Array = entrances[venue]
		check(venue_data.staff == staff[venue], venue + " keeps the staff actor anchor")
		check(venue_data.entrance == graph.get_point_position(approach_ids[0]), venue + " uses the existing entrance")
		check(venue_data.goals.size() == approach_ids.size(), venue + " retains the reservation endpoints")
		for index in range(approach_ids.size()):
			check(venue_data.goals[index] == graph.get_point_position(approach_ids[index]), venue + " preserves endpoint")
		check(hub.hit_test(venue_data.entrance) == venue, venue + " entrance is clickable")
		check(hub.hit_test(venue_data.bounds.get_center()) == venue, venue + " building is clickable")
		check(not String(hub.labels[venue]).is_empty() and Hub.BOOTHS[venue] is Texture2D, venue + " has a label and booth texture")
	check(hub.labels.ramen == "로우", "world sign matches the Korean broadcast reference")
	check(hub.hit_test(Vector2(940, 440)) == "ramen", "ramen sign opens the ramen shop")
	check(hub.hit_test(Vector2(940, 430)) == "ramen", "ramen sign top edge opens the ramen shop")
	check(hub.hit_test(Vector2(1000, 297)) == "", "nearby house retains its input")
	check(hub.hit_test(Vector2(900, 300)) == "", "shop click area stays clear of Rakko's door")
	check(hub.hit_test(Vector2.ZERO) == "", "empty terrain does not open a facility")
	check(not hub.reaction_rect("unknown").has_area(), "an unknown venue has no reaction plate")
	for venue: String in ["labor", "pochette"]:
		var expected_position: Vector2 = hub.anchors[venue].staff + Vector2(-115, -130 if venue == "labor" else -95)
		check(hub.reaction_rect(venue) == Rect2(expected_position, Vector2(230, 28)),
			venue + " keeps its reaction at the designated clear position")
	check(graph.get_point_connections(35) == original_edges, "facilities leave navigation connections intact")
	for venue: String in ["pochette", "ramen"]:
		var stop_id: int = entrances[venue][0]
		check(graph.get_point_connections(stop_id).size() == 1, venue + " waiting point stays off through routes")
	check(table != null, "the communal eating table stays present")
	var solids: Array[Rect2] = hub.blocking_rects()
	check(solids.size() == 3, "stall, facade and ticket board protect their own ground")
	if solids.size() == 3:
		_check_pochette_floor(hub, routed, graph, solids[0])
		_check_ramen_facade(hub, routed, graph, solids[1])
		check(hub.hit_test(hub._job_board.get_center()) == "labor", "the ticket board opens the labor panel")
		for id: int in routed.activities.work.ticket_approaches:
			check(not solids[2].grow(8.0).has_point(graph.get_point_position(id)), "ticket picker can stand clear of the board")
	_check_labor_frontage(hub, routed, graph)

	var canvas := FacilityCanvas.new()
	canvas.hub = hub
	root.add_child(canvas)
	for frame in range(3):
		await process_frame
	check(canvas.drew, "all facilities render in the canvas draw callback")
	_check_staff_visuals()
	print("IDLE ARMOR HUB: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)


func _check_pochette_floor(hub: RefCounted, village: Dictionary, graph: AStar2D, footprint: Rect2) -> void:
	var staff: Vector2 = hub.anchors.pochette.staff
	var staff_foot := staff + Vector2(0, EventStaff.FOOT_OFFSET_Y)
	check(not footprint.grow(8.0).has_point(staff_foot)
		and staff_foot.distance_to(hub.anchors.pochette.entrance) >= 32.0,
		"shopkeeper stands beside the cloth and leaves room for the queue")
	var display: Rect2 = hub._booth_rects.pochette
	var art: Texture2D = Hub.BOOTHS.pochette
	var painted_bottom := display.position.y + display.size.y * (_bottom_visible_row(art) + 1.0) / art.get_height()
	check(display.encloses(footprint) and footprint.size.x < display.size.x and footprint.size.y < display.size.y,
		"footprint follows the smaller opaque ground cloth inside the full texture")
	check(absf(footprint.end.y - painted_bottom) <= 2.0, "protected floor reaches the actual painted hem")
	check(hub.anchors.pochette.entrance == Vector2(1080, 260)
		and hub.anchors.pochette.entrance.y - painted_bottom >= 32.0, "shop queue stays 32px below the artwork")
	check(hub.hit_test(Vector2(580, 260)) == "", "the old shop location no longer opens the relocated store")

	var additions: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/roster_additions.json"))
	for resident: Dictionary in village.residents + additions.residents:
		var home := Vector2(resident.home[0], resident.home[1])
		var visual: Dictionary = resident.home_visual
		var home_rect := Rect2(home - Vector2(visual.pivot[0], visual.pivot[1]), Vector2(visual.size[0], visual.size[1]))
		check(not footprint.grow(8.0).intersects(home_rect), "mat floor and house stay separate: " + String(resident.id))
		check(not home_rect.grow(8.0).has_point(staff_foot), "staff feet clear house: " + String(resident.id))
	var shade: Array = village.activities.shared_shade.goal
	var shade_rect := Rect2(Vector2(shade[0], shade[1]) - Vector2(125, 75), Vector2(250, 140))
	check(not footprint.grow(8.0).intersects(shade_rect), "shade and shop floors leave enough space apart")
	for edge: Array in village.paths.edges:
		var left := graph.get_point_position(int(edge[0]))
		var right := graph.get_point_position(int(edge[1]))
		check(not PropLayout.segment_intersects_rect(left, right, footprint.grow(8.0)),
			"no existing route enters the shop floor's 8px walking buffer")
		var nearest := Geometry2D.get_closest_point_to_segment(staff_foot, left, right)
		check(staff_foot.distance_to(nearest) >= 8.0, "staff feet leave an 8px route buffer")


func _check_ramen_facade(hub: RefCounted, village: Dictionary, graph: AStar2D, facade: Rect2) -> void:
	var display: Rect2 = hub._booth_rects.ramen
	var art: Texture2D = Hub.BOOTHS.ramen
	var image := art.get_image()
	var alpha_bounds := Rect2i()
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x, y).a < 0.25:
				continue
			var pixel := Rect2i(x, y, 1, 1)
			alpha_bounds = pixel if not alpha_bounds.has_area() else alpha_bounds.merge(pixel)
	var scale := display.size / Vector2(art.get_size())
	var painted := Rect2(display.position + Vector2(alpha_bounds.position) * scale, Vector2(alpha_bounds.size) * scale)
	check(display.encloses(facade) and facade.position.distance_to(painted.position) <= 2.0
		and facade.end.distance_to(painted.end) <= 2.0, "ramen collision follows the actual facade without transparent padding")
	var staff: Vector2 = hub.anchors.ramen.staff
	var staff_foot := staff + Vector2(0, EventStaff.FOOT_OFFSET_Y)
	check(staff_foot.y >= facade.end.y + 8.0 and hub.hit_test(staff_foot) == "ramen",
		"ramen staff stands in the storefront and can open the venue")
	var entrance_and_seats: Array = village.activities.eat.approaches + village.activities.shared_meal.approaches
	var approach_ids := []
	for id: int in entrance_and_seats:
		approach_ids.append(id)
		check(not facade.grow(8.0).has_point(graph.get_point_position(id))
			and staff_foot.distance_to(graph.get_point_position(id)) >= 16.0,
			"ramen entrance and outdoor seats stay clear: %d" % id)
	for edge: Array in village.paths.edges:
		var left := graph.get_point_position(int(edge[0]))
		var right := graph.get_point_position(int(edge[1]))
		var nearest := Geometry2D.get_closest_point_to_segment(staff_foot, left, right)
		check(staff_foot.distance_to(nearest) >= 16.0, "the storefront actor leaves room beside the through routes")
		if int(edge[0]) in approach_ids or int(edge[1]) in approach_ids:
			check(not PropLayout.segment_intersects_rect(left, right, facade.grow(8.0)),
				"ramen entrance and outdoor seat routes clear the facade: " + str(edge))


func _check_labor_frontage(hub: RefCounted, village: Dictionary, graph: AStar2D) -> void:
	var booth: Rect2 = hub._booth_rects.labor
	var label: Rect2 = hub._label_rects.labor
	var staff: Vector2 = hub.anchors.labor.staff
	var foot := staff + Vector2(0, EventStaff.FOOT_OFFSET_Y)
	var room: Rect2 = booth.merge(label)
	var additions: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/roster_additions.json"))
	for resident: Dictionary in village.residents + additions.residents:
		var home := Vector2(resident.home[0], resident.home[1])
		var visual: Dictionary = resident.home_visual
		var home_rect := Rect2(home - Vector2(visual.pivot[0], visual.pivot[1]), Vector2(visual.size[0], visual.size[1]))
		check(not room.grow(8.0).intersects(home_rect), "labor frontage stays clear of the house: " + String(resident.id))
	for node_id: int in [14, 15, 41, 5221, 5222]:
		var approach := graph.get_point_position(node_id)
		check(not room.grow(8.0).has_point(approach) and approach.distance_to(foot) >= 16.0,
			"resident feet clear the relocated booth and staff at node %d" % node_id)
	check(not label.grow(8).intersects(hub.reaction_rect("labor")),
		"labor sign remains readable while staff reaction is displayed")
	for edge: Array in village.paths.edges:
		var left := graph.get_point_position(int(edge[0]))
		var right := graph.get_point_position(int(edge[1]))
		check(not PropLayout.segment_intersects_rect(left, right, label.grow(8.0)),
			"labor sign stays off the existing walkways")
	var eastern_entry := Vector2(1305, 298)
	check(not PropLayout.segment_intersects_rect(graph.get_point_position(15), eastern_entry, label.grow(8.0)),
		"labor sign stays clear of the eastern route")
	check(foot.distance_to(Geometry2D.get_closest_point_to_segment(foot, graph.get_point_position(15), eastern_entry)) >= 24.0,
		"the east-going through segment clears the stationary labor staff")
	check(hub.hit_test(label.get_center()) == "labor" and hub.hit_test(foot - Vector2(0, 4)) == "labor",
		"the relocated labor sign and staff can be clicked")
	check(hub.hit_test(Vector2(925, 395)) == "", "the old booth frontage leaves room for the central crossing")


func _check_staff_visuals() -> void:
	var world := Village.instantiate()
	world.live_bridge_enabled = false
	world.save_path = "/private/tmp/idle-armor-hub-%d.json" % OS.get_process_id()
	root.add_child(world)
	world.set_process(false)
	for venue: String in Staff.ASSETS:
		var actor: Node2D = world.venue_staff_sprites[venue]
		var sprite: AnimatedSprite2D = actor.sprite
		var event_anchor := actor.global_position
		check(actor.position == world.armor_hub.anchors[venue].staff, venue + " keeps its event anchor")
		for pose: String in Staff.ASSETS[venue]:
			if pose != "idle":
				check(actor.set_pose(Staff.ASSETS[venue][pose]), "%s %s pose loads" % [venue, pose])
			var texture := sprite.sprite_frames.get_frame_texture("idle_S", 0)
			var texture_center := texture.get_height() / 2.0
			var head_y := sprite.to_global(Vector2(0.0, _top_visible_row(texture) - texture_center)).y
			var foot_y := sprite.to_global(Vector2(0.0, _bottom_visible_row(texture) + 1.0 - texture_center)).y
			var height := EventStaff.RAMEN_OUTDOOR_BODY_HEIGHT if venue == "ramen" else EventStaff.BODY_HEIGHT
			check(absf(foot_y - head_y - height) < 1.0,
				"%s %s pose follows the staff body's display scale" % [venue, pose])
			check(absf(foot_y - event_anchor.y - EventStaff.FOOT_OFFSET_Y) < 1.0,
				"%s %s feet align above the event anchor" % [venue, pose])
			check(actor.global_position == event_anchor, "%s %s pose leaves the event anchor in place" % [venue, pose])
			var pixels := _visible_bounds(texture)
			var visible := Rect2(sprite.to_global(Vector2(pixels.position) - texture.get_size() / 2.0),
				Vector2(pixels.size) * sprite.global_scale)
			if venue == "labor":
				var label: Rect2 = world.armor_hub._label_rects.labor
				check(label.position.x - visible.end.x >= 8.0, "%s pose clears the labor sign by 8px" % pose)
			if venue == "ramen":
				_check_ramen_staff_poses(world, visible, pose)
			if venue == "pochette":
				var plaque: Rect2 = world.armor_hub._label_rects.pochette
				check(not visible.intersects(plaque.grow(2.0)), "%s staff pose clears the relocated shop sign" % pose)
				check(head_y >= plaque.position.y and world.armor_hub.hit_test(Vector2(event_anchor.x, head_y + 2.0)) == "pochette",
					"%s staff head stays below the sign top and opens the shop" % pose)
	world.queue_free()
	if FileAccess.file_exists(world.save_path):
		DirAccess.remove_absolute(world.save_path)


func _check_ramen_staff_poses(world: Node, visible: Rect2, staff_pose: String) -> void:
	var plate: Rect2 = world.armor_hub.reaction_rect("ramen")
	var sign: Rect2 = world.armor_hub._label_rects.ramen
	var table: Rect2 = world.armor_hub._noodle_table_rect
	var facade: Rect2 = world.armor_hub.blocking_rects()[1]
	check(not plate.grow(4).intersects(facade) and not plate.grow(4).intersects(visible),
		"%s ramen reaction clears the painted facade and shopkeeper" % staff_pose)
	check(not visible.grow(2).intersects(sign) and not visible.grow(4).intersects(table),
		"%s shopkeeper clears the sign and outdoor table" % staff_pose)

	var stops := {35: "eat", 40: "work", 41: "work", 50: "rest", 59: "friend", 60: "friend",
		67: "eat", 68: "eat", 78: "rest", 1803: "rest", 1804: "rest"}
	for id: int in stops:
		var facing := Vector2.RIGHT if id in [59, 67] else Vector2.LEFT if id in [60, 68] else Vector2.UP
		var position: Vector2 = world.path_graph.get_point_position(id)
		for resident in world.resident_nodes:
			var act: String = "tidy" if id == 35 and resident.character_id == "shisa" else stops[id]
			resident.play_action(act, facing)
			var body: Rect2 = resident.body_bounds
			body.position += position
			check(not body.intersects(visible.grow(4.0)) and not body.intersects(plate),
				"%s staff and speech clear %s's %s pose at node %d" % [staff_pose, resident.character_id, act, id])


func _visible_bounds(texture: Texture2D) -> Rect2i:
	var image := texture.get_image()
	var bounds := Rect2i()
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			if image.get_pixel(x, y).a >= EventStaff.VISIBLE_ALPHA:
				var pixel := Rect2i(x, y, 1, 1)
				bounds = bounds.merge(pixel) if bounds.has_area() else pixel
	return bounds


# Skip faint alpha specks in the PNG padding when locating visible painted pixels.
func _top_visible_row(texture: Texture2D) -> int:
	var image := texture.get_image()
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			if image.get_pixel(x, y).a >= 0.25:
				return y
	return image.get_height()


func _bottom_visible_row(texture: Texture2D) -> int:
	var image := texture.get_image()
	for y in range(image.get_height() - 1, -1, -1):
		for x in range(image.get_width()):
			if image.get_pixel(x, y).a >= 0.25:
				return y
	return -1


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
