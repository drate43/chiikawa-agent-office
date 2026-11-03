extends SceneTree

# Event stage (V14/V06 eat at the ramen front, not anywhere on the east trail): the stage field's schema, the
# measured spots on both maps, the walk to the first free spot, deferral while a venue guest walks to the door
# or someone stands on a spot, and the in-place fallback when the venue is not on the map.
const Rules := preload("res://scripts/rules/world_event_rules.gd")
const EventPerformance := preload("res://scripts/event_performance.gd")
const STAGED := ["V06", "V14"]
const SPOTS := [Vector2(1920, 708), Vector2(1680, 708)] # entrance (1780,728) + offsets, measured 2026-11-03
var checks := 0
var failures := 0
var world
var events


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("EVENT STAGE FAIL: " + label)


func _event(id: String) -> Dictionary:
	return events.catalog.events.filter(func(item): return item.id == id)[0]


func _run() -> void:
	_schema()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	world = main.get_node("World")
	var prefix := "/private/tmp/event-stage-%d" % OS.get_process_id()
	world.map_settings_path = prefix + ".cfg"
	world.restoration_save_path = prefix + "-restoration"
	root.add_child(main)
	world.live_bridge.set_process(false)
	events = world.world_events
	events.variant_roll = func() -> float: return 0.0
	world.guest_visitors.drop_in_remaining = 1e9
	world.venue_visits.set_process(false)
	for _frame in range(30):
		await physics_frame
	_check(events.catalog.events.filter(func(item): return item.has("stage") and item.stage.has("venue")).map(func(item): return item.id) == STAGED, "only V06 and V14 carry a venue stage")
	_check(events.catalog.events.filter(func(item): return item.has("stage") and item.stage.has("zone")).map(func(item): return item.id) == ["V30", "V37", "V38", "V39", "V40"], "only V30, V37 and the special-work V38-V40 carry a zone stage (V37-V39 spots: test_event_props.gd)")
	for expanded in [false, true]:
		world.map_switcher.apply_map_comparison(expanded, false)
		for _frame in range(10):
			await physics_frame
		_spots(expanded)
		_zone_spots(expanded)
	await _runtime()
	events.cancel_all("test_end")
	main.free()
	print("EVENT STAGE: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _schema() -> void:
	var good := {"venue": "ramen", "offsets": [[140, -20], [-100, -20]]}
	_check(Rules.stage_invalid(good).is_empty(), "a venue and offsets are valid")
	_check(Rules.stage_spots(good, Vector2(1780, 728)) == SPOTS, "spots are entrance + offsets in order")
	for bad in [[], {"offsets": [[140, 0]]}, {"venue": "ramen"}, {"venue": "ramen", "offsets": []}, {"venue": "ramen", "offsets": [[140]]}, {"venue": "ramen", "offsets": [["a", 0]]}, {"venue": "ramen", "offsets": [[60, 0]]}]:
		_check(not Rules.stage_invalid(bad).is_empty(), "rejected stage %s" % [bad])
	var steps := [{"who": "lead", "do": "walk_to", "target": "stage", "timeout": 1.0}]
	_check(not EventPerformance.invalid({"witnesses": [], "performance": {"steps": steps}}).is_empty(), "a stage walk without a stage is invalid")
	_check(not EventPerformance.invalid({"witnesses": [], "stage": {"venue": "ramen", "offsets": [[10, 0]]}, "performance": {"steps": steps}}).is_empty(), "a bad stage makes the steps invalid (legacy glance)")
	_check(EventPerformance.invalid({"witnesses": [], "stage": good, "performance": {"steps": steps}}).is_empty(), "a stage walk with a stage is valid")
	# Zone form (V30): absolute points, kept only inside the zone's bounds.
	var zone := {"zone": "battle", "points": [[1430, 712], [1460, 716]]}
	_check(Rules.stage_invalid(zone).is_empty(), "a zone and points are valid")
	_check(Rules.zone_stage_spots(zone, Rect2(1329, 703, 456, 256)) == [Vector2(1430, 712), Vector2(1460, 716)], "zone spots are the points in order")
	_check(Rules.zone_stage_spots({"zone": "battle", "points": [[1430, 690], [1460, 716]]}, Rect2(1329, 703, 456, 256)) == [Vector2(1460, 716)], "a point outside the zone bounds is dropped")
	for bad in [{"zone": ""}, {"zone": "battle"}, {"zone": "battle", "points": []}, {"zone": "battle", "points": [[1]]}, {"zone": "battle", "points": [["a", 0]]}, {"zone": "battle", "venue": "ramen", "points": [[1, 2]]}, {"zone": 3, "points": [[1, 2]]}]:
		_check(not Rules.stage_invalid(bad).is_empty(), "rejected zone stage %s" % [bad])
	_check(EventPerformance.invalid({"witnesses": [], "stage": zone, "performance": {"steps": steps}}).is_empty(), "a stage walk with a zone stage is valid")


func _path_distance(point: Vector2) -> float:
	var nearest := INF
	for path in world.paths:
		for segment in range(path.size() - 1):
			nearest = minf(nearest, Rules.segment_distance(point, path[segment], path[segment + 1]))
	return nearest


func _spots(expanded: bool) -> void:
	var label := "expanded" if expanded else "base"
	var venue = world.venue_visits.venue("ramen")
	_check(venue != null and venue.available() and venue.entrance() == Vector2(1780, 728), label + " ramen venue is on the map at its door")
	var booth: Rect2 = venue.booth_rect()
	var check = EventPerformance.new(events)
	for id in STAGED:
		var spots: Array = Rules.stage_spots(_event(id).stage, venue.entrance())
		_check(spots == (SPOTS.slice(0, 1) if id == "V06" else SPOTS), label + " " + id + " stage spots %s" % [spots])
		for spot: Vector2 in spots:
			var where: String = label + " " + id + " " + str(spot)
			_check(check._spot_free(spot, true), where + " passes the walk-spot rules (mesh, booth+20, slots, staff 96)")
			_check(spot.distance_to(venue.entrance()) >= 96.0, where + " keeps the guest door gap")
			_check(_path_distance(spot) >= 38.0, where + " stays off the paths (%.0f px)" % _path_distance(spot))
			# Reads as the shop front: just below the booth wall, within its width plus one body.
			_check(spot.y > booth.end.y + 20.0 and spot.y < booth.end.y + 100.0 and spot.x > booth.position.x - 80.0 and spot.x < booth.end.x, where + " is in front of the booth %s" % booth)
			if id == "V06":
				var witness: Vector2 = spot + Vector2(-60, 80) # offset [60, 80] for a witness coming from the west
				_check(check._spot_free(witness, true) and witness.distance_to(venue.entrance()) >= 96.0, where + " witness spot %s is free" % witness)


# V30's battle north strip on both maps (2026-11-03: the strip, the hamlet -> east trail road above it and the work
# slots are the same on the expanded map, so one point list serves both). Points pass the walk-spot rules, stay off
# the road, clear the ramen door and leave room for the witness beside the lead.
func _zone_spots(expanded: bool) -> void:
	var label := ("expanded" if expanded else "base") + " V30 "
	var event := _event("V30")
	var bounds: Rect2 = world.ZONE_INFO.battle.bounds
	_check(bounds == Rect2(1329, 703, 456, 256), label + "battle bounds %s" % bounds)
	var spots: Array = Rules.zone_stage_spots(event.stage, bounds)
	_check(spots.size() == event.stage.points.size(), label + "every point inside the battle bounds")
	var check = EventPerformance.new(events)
	var door: Vector2 = world.venue_visits.venue("ramen").entrance()
	for spot: Vector2 in spots:
		var where: String = label + str(spot)
		_check(check._spot_free(spot, true), where + " passes the walk-spot rules")
		_check(spot.y < 751.0, where + " is on the north strip")
		_check(_path_distance(spot) >= 38.0, where + " stays off the road (%.0f px)" % _path_distance(spot))
		_check(spot.distance_to(door) >= 2.0 * Rules.STAGE_DOOR_GAP, where + " is far from the ramen door")
		_check(check._spot_free(spot + Vector2(56, 0), true) or check._spot_free(spot - Vector2(56, 0), true), where + " has a free witness side")
		for point: Vector2 in world.ZONE_INFO.battle.interactionPositions:
			_check(point.distance_to(spot) >= EventPerformance.SPOT_CLEARANCE, where + " keeps 68 px from work slot %s" % point)


func _put(index: int, position: Vector2) -> void:
	var actor = world.agents[index]
	world.cast.stop_waiting_roam(index)
	world.controllers[index].clear_assignment()
	actor.route.clear()
	actor.route_index = 0
	actor.velocity = Vector2.ZERO
	actor.global_position = position


func _reset() -> void:
	events.cancel_all("fixture")
	events.cooldowns.clear()
	events.global_cooldown = 0.0
	events.last_event = ""
	events.last_variant.clear()
	events.attempt_remaining = 1e9


# Shisa is extra cast: only in the village while visiting (as in test_event_performance._visit).
func _shisa() -> int:
	var index: int = events._index("shisa")
	if not world.agents[index].visible:
		var hidden: Array = range(3).filter(func(other): return world.agents[other].visible)
		for other in hidden:
			world.agents[other].visible = false
		var arrived: Array = world.guest_visitors.start_drop_in(["shisa"])
		for other in hidden:
			world.agents[other].visible = true
		_check(arrived == [index], "shisa visits")
		for visitor in arrived:
			world.guest_visitors.drop_ins[visitor].phase = "stay"
			world.guest_visitors.drop_ins[visitor].hop = 1e9
			world.guest_visitors.drop_ins[visitor].remaining = 1e9
	return index


# A start spot on the east trail the event accepts, with every protagonist away from the ramen front.
func _ready_start(lead: int) -> bool:
	for index in range(3):
		_put(index, Vector2(400 + 120 * index, 300))
	for mob in world.ambient_villagers.actors:
		if mob.global_position.distance_to(SPOTS[0]) < 400.0 or mob.global_position.distance_to(SPOTS[1]) < 400.0:
			mob.global_position = Vector2(300, 900)
	var bounds: Rect2 = world.ZONE_INFO.east_trail.bounds
	for x in range(int(bounds.position.x) + 24, int(bounds.end.x) - 24, 24):
		for y in range(int(bounds.position.y) + 24, int(bounds.end.y) - 24, 24):
			_put(lead, Vector2(x, y))
			if events._place_allowed(world.agents[lead], _event("V14")) and not world.ambient_villagers.in_booth(Vector2(x, y), 20.0):
				return true
	return false


func _walk_spot() -> Vector2:
	var performance = events.active.get("performance")
	if performance == null:
		return Vector2.INF
	for group in performance.groups:
		for step in group:
			if step.do == "walk_to":
				return step.spots.values()[0]
	return Vector2.INF


func _runtime() -> void:
	world.map_switcher.apply_map_comparison(false, false)
	for _frame in range(10):
		await physics_frame
	var lead := _shisa()
	var shisa = world.agents[lead]
	var venue = world.venue_visits.venue("ramen")
	_reset()
	_check(_ready_start(lead), "an east trail start spot exists")
	var start: Vector2 = shisa.global_position
	_check(events.try_start("V14") and _walk_spot() == SPOTS[0], "V14 walks to the first stage spot (%s from %s)" % [_walk_spot(), start])
	var elapsed := 0.0
	var eating_at := Vector2.INF
	while not events.active.is_empty() and elapsed < 14.0:
		await process_frame
		elapsed += world.get_process_delta_time()
		var participant: Dictionary = events.active.get("participants", [{}])[0]
		if eating_at == Vector2.INF and is_instance_valid(participant.get("overlay")):
			eating_at = shisa.global_position
	var last: Dictionary = world.debug_overlay.village_events[-1]
	_check(last.get("event_id") == "V14" and last.get("status") == "종료", "V14 completes at the shop (%s)" % [last])
	_check(eating_at.distance_to(SPOTS[0]) <= 12.0, "shisa eats at the ramen front (%s)" % eating_at)
	# Someone on the first spot: the second one is used. Both taken: the start waits.
	var blocker = world.agents[0]
	_reset()
	_ready_start(lead)
	_put(0, SPOTS[0] + Vector2(0, 40))
	_check(events.try_start("V14") and _walk_spot() == SPOTS[1], "a taken first spot moves the scene to the second (%s)" % _walk_spot())
	_reset()
	_ready_start(lead)
	_put(0, SPOTS[0] + Vector2(0, 40))
	_put(1, SPOTS[1] + Vector2(0, 40))
	_check(not events.try_start("V14") and float(events.cooldowns.get("V14", 0.0)) == 0.0, "both spots taken: no start, no cooldown")
	# A guest walking to the door defers the scene; the venue's own state is only read.
	_reset()
	_ready_start(lead)
	venue.guests[2] = {"phase": "walk", "seat": 0, "remaining": 30.0, "clip_time": 0.0}
	_check(not events.try_start("V14"), "a guest walking to the ramen door defers the start")
	venue.guests.erase(2)
	_check(blocker == world.agents[0], "fixture keeps the cast")
	# No ramen booth on this map: the scene plays where shisa stands (pre-stage behaviour).
	_reset()
	_ready_start(lead)
	var scenery = world.get_node("DistrictScenery")
	var booths: Array = scenery.active_booths.duplicate()
	scenery.active_booths.erase("ramen_armor")
	_check(events.try_start("V14") and _walk_spot() == Vector2.INF and events.active.has("performance"), "an unavailable venue keeps the in-place performance")
	scenery.active_booths = booths
	events.cancel_all("fixture")
