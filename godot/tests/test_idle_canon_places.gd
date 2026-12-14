extends SceneTree

const Places := preload("res://scripts/idle_game/idle_canon_places.gd")
const MapModes := preload("res://scripts/idle_game/idle_map_modes.gd")
const FullMap := preload("res://scripts/idle_game/idle_event_map_extension.gd")
const Stages := preload("res://scripts/idle_game/idle_event_stages.gd")
const Routes := preload("res://scripts/idle_game/idle_route_graph.gd")
const PropLayout := preload("res://scripts/idle_game/idle_prop_layout.gd")

const OBSTACLES := [Rect2(304, 548.46, 170, 81), Rect2(928, 570, 144, 80), Rect2(780, 400, 80, 85)]

var failures := 0
var checks := 0


func _initialize() -> void:
	var village := _load("village")
	var additions := _load("roster_additions")
	village.residents.append_array(additions.residents)
	var source := _load("canon_places")
	var places := Places.new()
	places.configure(source)
	_check(village.residents.size() == 8, "layout includes all eight resident home footprints")
	for mode: String in ["base", "east", "full"]:
		var built: Dictionary = FullMap.build(village) if mode == "full" else MapModes.build(village, mode)
		var content := Stages.with_venue_nodes(built.content)
		_check_mode(places, content, built.bounds, mode)
	_check(places.place("chiikawa_home").get("existing_activity") == "home" \
		and places.place("hachiware_cave").get("existing_activity") == "home" \
		and places.place("work_field").get("existing_activity") == "work",
		"existing home, cave and work activities are reused")
	_check(places.place("resident_home").get("staging") == "game_reconstruction",
		"unverified homes use the game reconstruction label")
	_check(places.place("bookshop_visit") == places.place("bookshop") \
		and places.place("exam_study").preferred_residents == ["chiikawa", "hachiware", "shisa"],
		"place metadata is accessible through activity IDs")
	var unsafe := village.duplicate(true)
	var unchanged := unsafe.duplicate(true)
	var shop: Dictionary = source.places.bookshop
	var footprint: Array = shop.footprint
	var blocked_shop := Rect2(footprint[0] + 7, footprint[1] + 7, 14, 14)
	_check(not places.install(unsafe, MapModes.BASE_BOUNDS, [blocked_shop]) \
		and unsafe == unchanged and places.blocking_rects().is_empty(),
		"overlapping footprint prevents atomic installation")
	var first_spur := Vector2(shop.spur[0].point[0], shop.spur[0].point[1])
	var doorway := Vector2(shop.spur[1].point[0], shop.spur[1].point[1])
	var blocked_spur := Rect2(first_spur.lerp(doorway, 0.5) - Vector2(3, 3), Vector2(6, 6))
	_check(not places.install(unsafe, MapModes.BASE_BOUNDS, [blocked_spur]) and unsafe == unchanged,
		"an obstruction on the approach prevents installation")
	print("IDLE CANON PLACES %s (%d checks)" % ["PASS" if failures == 0 else "%d FAIL" % failures, checks])
	quit(0 if failures == 0 else 1)


func _check_mode(places: RefCounted, content: Dictionary, bounds: Rect2, mode: String) -> void:
	var original_nodes: int = content.paths.nodes.size()
	var work: Dictionary = content.activities.work.duplicate(true)
	var home: Dictionary = content.activities.home.duplicate(true)
	var ok: bool = places.install(content, bounds, OBSTACLES)
	_check(ok, "sites install in " + mode)
	if not ok:
		return
	_check(content.paths.nodes.size() == original_nodes + 5 and places.blocking_rects().size() == 2 \
		and content.activities.work == work and content.activities.home == home,
		"only new spurs and two footprints are installed in " + mode)
	var graph := Routes.build(content.paths)
	var counter: int = places.place("bookshop").counter.node.id
	_check(content.activities.bookshop_visit.approaches == [2302, counter]
		and graph.get_point_connections(counter).size() == 1 and graph.get_id_path(9, counter).has(5405)
		and places.hit_test(graph.get_point_position(counter)) == "bookshop_visit",
		"the bookseller reaches a dedicated bay without passing through the shopper in " + mode)
	var footprints: Array[Rect2] = places.blocking_rects()
	for activity_id: String in ["bookshop_visit", "exam_study"]:
		var definition: Dictionary = content.activities[activity_id]
		var site: Dictionary = places.place(activity_id)
		var endpoint: int = definition.approaches[0]
		var entry := graph.get_point_position(endpoint)
		var route := graph.get_point_path(1, endpoint)
		var expected_id := 2302 if activity_id == "bookshop_visit" else 2303
		_check(endpoint == expected_id and route.size() > 2 and route[-1] == entry
			and graph.get_point_connections(endpoint).size() == 1,
			"existing home loop reaches a dedicated dead-end entrance: " + mode + " " + activity_id)
		if activity_id == "exam_study":
			var path_ids := graph.get_id_path(1, endpoint)
			_check(path_ids.has(93) and path_ids.has(2304)
				and not [84, 85, 86, 87, 88].any(func(id: int) -> bool: return path_ids.has(id)),
				"study has a public path outside the temporary AI entrances: " + mode)
		var clear := true
		var first := graph.get_point_position(int(site.connection))
		for node: Dictionary in site.spur:
			var last := graph.get_point_position(int(node.id))
			for obstacle: Rect2 in footprints + OBSTACLES:
				clear = clear and not PropLayout.segment_intersects_rect(first, last, obstacle.grow(Places.CLEARANCE))
			first = last
		_check(clear, "spur keeps walking clearance: " + mode + " " + activity_id)
		var shape: Array = site.footprint
		var footprint := Rect2(shape[0], shape[1], shape[2], shape[3])
		if activity_id == "exam_study":
			var parts: Array[Rect2] = places._study_table_parts(footprint)
			var feet_offset := entry.y - parts[0].get_center().y
			_check(entry.distance_to(graph.get_point_position(1)) < 100.0
				and entry.distance_to(graph.get_point_position(2302)) > 180.0,
				"study belongs to Chiikawa’s home yard apart from the bookstore: " + mode)
			_check(feet_offset >= 35.0 and feet_offset <= 45.0 \
				and parts.all(func(part: Rect2) -> bool: return footprint.encloses(part)),
				"study tabletop reach and leg footprints match the resident position: " + mode)
		var title_rect: Rect2 = places._title_rect(footprint, site.title)
		_check(places.hit_test(entry) == activity_id and places.hit_test(footprint.get_center()) == activity_id \
			and places.hit_test(title_rect.get_center()) == activity_id,
			"entrance, structure and sign open the correct place: " + mode + " " + activity_id)
		_check(not definition.has("scene_id") and not definition.has("material_reward") \
			and site.staging == "game_reconstruction" and not site.source_refs.is_empty(),
			"new activity contains reconstructions with no album or economy reward: " + activity_id)
	_check(places.hit_test(graph.get_point_position(98)).is_empty() and places.hit_test(Vector2(1200, 240)).is_empty(),
		"house and ordinary ground clicks remain available to existing UI in " + mode)


func _load(file: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/" + file + ".json"))


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("IDLE CANON PLACES FAIL: " + message)
