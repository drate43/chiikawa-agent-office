extends "res://tests/test_idle_armor_requests_world.gd"

const PropLayout := preload("res://scripts/idle_game/idle_prop_layout.gd")


func _run() -> void:
	var weather := OS.get_environment("CHIIKAWA_WEATHER")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	_shop()
	_shade()
	OS.set_environment("CHIIKAWA_WEATHER", weather)
	print("IDLE CENTRAL FACILITY WORLD: %s (%d/%d)" % ["PASS" if failures == 0 else "FAIL", checks - failures, checks])
	quit(0 if failures == 0 else 1)


func _shop() -> void:
	var village := _spawn()
	var before: int = village.materials
	var staff: Vector2 = village.venue_staff_sprites.pochette.position
	_check(staff == village.armor_hub.anchors.pochette.staff and staff != Vector2(900, 200), "staff and painted stall share the relocated anchor")
	var solids: Array = village.armor_hub.blocking_rects()
	_check(not solids.is_empty(), "the visible stall supplies a ground footprint")
	for solid: Rect2 in solids:
		_check(village._walking_context(0).blockers.has(solid), "free walking uses the stall footprint")
	var event: Dictionary = village.world_event_catalog.events.filter(func(row: Dictionary) -> bool: return row.id == "V19")[0]
	var step: Dictionary = event.performance.steps[0]
	_check(staff + Vector2(step.offset[0], step.offset[1]) == village.path_graph.get_point_position(1805), "shop event approaches the real front display side")
	village._schedule_next_action(0, "pochette_visit")
	var request: Dictionary = village.armor_requests.current("chiikawa")
	var walked := 0.0
	var clips := 0
	var arrived := false
	for tick in 600:
		var previous: Vector2 = village.resident_nodes[0].position
		_tick(village, 0)
		var current: Vector2 = village.resident_nodes[0].position
		walked += previous.distance_to(current)
		for solid: Rect2 in solids:
			if PropLayout.segment_intersects_rect(previous, current, solid.grow(8.0)):
				clips += 1
		if village.resident_states[0].phase == "act":
			arrived = true
			break
	_check(arrived and walked > 100.0 and clips == 0, "resident actually walks to the new shop without crossing its floor")
	_check(village.resident_nodes[0].position.distance_to(village.path_graph.get_point_position(42)) <= 1.0
		and village.venue_visits.snapshot().get("chiikawa", {}).get("phase") == "staying", "arrival and venue occupancy agree: %s %s" % [village.resident_nodes[0].position, village.venue_visits.snapshot()])
	for tick in 200:
		if village.armor_requests.current("chiikawa").get("request_id") != request.request_id:
			break
		_tick(village, 0)
	_check(_request_entries(village, String(request.request_id)).size() == 1, "shop completion records the real request once")
	_check(village.materials == before, "relocated shop visit grants no work reward")
	_dispose(village)


func _shade() -> void:
	var village := _spawn()
	village.restoration_stage = village.content.restoration.stage_costs.size()
	var before: int = village.materials
	for index in [0, 1]:
		village.resident_states[index].phase = "dwell"
	village._request_pair(0, "shared_shade")
	var arrived := false
	var nearest := INF
	for tick in 1200:
		village.game_seconds += STEP
		village._tick_pair_session(STEP)
		nearest = minf(nearest, village.resident_nodes[0].position.distance_to(village.resident_nodes[1].position))
		if village.pair_session.get("phase") == "act":
			arrived = true
		if arrived and village.pair_session.is_empty():
			break
	_check(arrived and village.discovered_scenes.has("shared_shade"), "both residents reach and finish the relocated shade")
	_check(nearest >= 16.0 and village.materials == before, "two-resident use preserves foot spacing and grants no material")
	_check(village.resident_states[0].get("last_companion") == "hachiware", "the completed visit retains its actual companion")
	_dispose(village)
