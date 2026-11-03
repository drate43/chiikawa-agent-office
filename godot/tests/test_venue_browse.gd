extends SceneTree
# Browse venue (pochette entry of data/venues.json, scripts/venue_visits.gd mode browse): door outside booth+20
# and on the mesh on both maps; walk -> visible, standing still at the door facing the booth -> natural end,
# strolling again; cap 1; release on a state change, a nap and an event (the event wins, the guest stays where it
# stood); no stall/flip after leaving; booth click opens no room; staff motion (all three armors have pose pictures:
# pose cycle only, no code motion; a pose-less figure still gets the code motion); 900x600 and 1440x810.
const MAX_FLIPS_PER_5S := 6
var failures := 0
var world
var shop


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("VENUE BROWSE FAIL: " + message)


func _frames(count: int) -> void:
	for frame in range(count):
		await physics_frame


func _index(character: String) -> int:
	for index in range(world.agents.size()):
		if world.agents[index].behavior_profile.character_id == character:
			return index
	return -1


# Sends index to the shop door from a reachable spot, then waits until it browses there.
func _visit(index: int) -> bool:
	var actor = world.agents[index]
	var map: RID = world.navigation_region.get_navigation_map()
	world.cast.stop_waiting_roam(index)
	actor.position = NavigationServer2D.map_get_closest_point(map, shop.entrance() + Vector2(-220, -140))
	world.cast.waiting_roam[index] = {"moving": false, "pause": 999.0}
	shop.last_depart_s = -INF
	shop.last_visit_s.erase(index)
	for other in range(world.agents.size()):
		if other != index and not world.venue_visits.has_guest(other):
			world.cast.stop_waiting_roam(other)
			world.agents[other].position = Vector2(200 + other * 90, 1180)
	if shop.try_depart(true) != index:
		_check(false, "%d did not depart (guests %s) free=%s clearing=%s" % [index, shop.guests, shop._free(index), world.cast._roam_clearing_available(shop.entrance(), index)])
		return false
	for frame in range(60 * 45):
		await physics_frame
		if shop.guests.get(index, {}).get("phase", "") == "browse":
			return true
	_check(false, "%d never reached the shop door: at %s, route %s" % [index, actor.position, actor.route])
	return false


func _run() -> void:
	root.size = Vector2i(900, 600)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	world = main.get_node("World")
	world.map_settings_path = "/private/tmp/venue-browse-%d.cfg" % OS.get_process_id()
	root.add_child(main)
	world.live_bridge.set_process(false)
	world.venue_visits.set_process(false)
	world.day_night.set_phase(0.55)
	shop = world.venue_visits.venue("pochette")
	_check(shop != null and shop.data.mode == "browse", "pochette browse venue loaded from data")
	if shop == null:
		quit(1)
		return
	var map: RID = world.navigation_region.get_navigation_map()
	# 1. Both maps have the booth; the door is outside booth+20 px and on the mesh.
	for expanded in [true, false]:
		world.map_switcher.apply_map_comparison(expanded, false)
		await _frames(10)
		_check(shop.available(), "pochette booth missing (expanded=%s)" % expanded)
		_check(not world.ambient_villagers.in_booth(shop.entrance(), 20.0), "door inside booth+20 (expanded=%s)" % expanded)
		_check(NavigationServer2D.map_get_closest_point(map, shop.entrance()).distance_to(shop.entrance()) <= 8.0, "door off the mesh (expanded=%s)" % expanded)
	# 2. Staff motion: every armor has pose pictures now (2026-11-03), so each keeps its pose cycle only; the code
	# motion (sway/step/look around) stays for a staff entry without poses, checked on a bare figure.
	var figures: Dictionary = world.staff_npcs.figures
	var seen := {}
	for id in figures:
		seen[id] = {"sway": [], "step": [], "flipped": [], "poses": []}
	for frame in range(60 * 10):
		await process_frame
		if frame % 6 == 0:
			for id in figures:
				var figure = figures[id].node
				seen[id].sway.append(snappedf(figure.sway, 0.001))
				seen[id].step.append(snappedf(figure.step, 0.1))
				seen[id].flipped.append(figure.flipped)
				seen[id].poses.append(figure.pose)
	for id in ["labor_armor", "pochette_armor", "ramen_armor"]:
		_check(_spread(seen[id].sway) == 0.0 and _spread(seen[id].step) == 0.0 and not seen[id].flipped.has(true), "%s has no code motion" % id)
		_check(seen[id].poses.has("paper") and seen[id].poses.has("idle"), "%s keeps its paper pose cycle" % id)
	var bare = preload("res://scripts/staff_npcs.gd").Figure.new()
	var bare_seen := {"sway": [], "step": [], "flipped": []}
	for frame in range(60 * 10):
		bare._process(1.0 / 60.0)
		if frame % 6 == 0:
			bare_seen.sway.append(snappedf(bare.sway, 0.001))
			bare_seen.step.append(snappedf(bare.step, 0.1))
			bare_seen.flipped.append(bare.flipped)
	bare.free()
	_check(_spread(bare_seen.sway) >= 0.08, "pose-less staff sways (%.3f)" % _spread(bare_seen.sway))
	_check(_spread(bare_seen.step) >= 8.0, "pose-less staff steps aside and back (%.1f)" % _spread(bare_seen.step))
	_check(bare_seen.flipped.has(true) and bare_seen.flipped.has(false), "pose-less staff looks around")
	_check(bare_seen.step.count(0.0) > bare_seen.step.size() / 2, "pose-less staff stays at its spot most of the time")
	_check(figures.pochette_armor.node.position == figures.pochette_armor.entry.position, "staff node stays at its layout position")
	# 3. Walk -> visible at the door, still, facing the booth -> natural end, strolling again.
	world.venue_visits.set_process(true)
	var lead := _index("chiikawa")
	var actor = world.agents[lead]
	var waves: int = figures.pochette_armor.node.gestures_played
	var still_ok := true
	if await _visit(lead):
		_check(actor.visible and actor.is_physics_processing() and not world.venue_visits.seated(lead), "browsing guest visible, not seated")
		_check(actor.position.distance_to(shop.entrance()) <= 24.0, "browsing at the door %s" % actor.position)
		_check(figures.pochette_armor.node.gestures_played == waves + 1, "staff waves at the guest")
		world.actor_visibility.apply()
		_check(actor.visible, "V visibility pass keeps a browsing guest visible")
		var at: Vector2 = actor.position
		var facing: String = actor.facing
		_check(facing.contains("S"), "faces the booth (south), got %s" % facing)
		shop.guests[lead].remaining = 4.0
		for frame in range(60 * 3):
			await physics_frame
			if actor.position.distance_to(at) > 2.0 or actor.facing != facing:
				still_ok = false
		_check(still_ok and shop.guests.get(lead, {}).get("phase", "") == "browse", "stands still facing the booth while browsing")
		await _frames(60 * 2)
		_check(not shop.guests.has(lead) and actor.visible and world.cast.waiting_roam.has(lead), "browse ended, strolling again")
	# 4. Cap 1: a second guest is refused while one browses.
	var second := _index("hachiware")
	if await _visit(lead):
		world.cast.waiting_roam[second] = {"moving": false, "pause": 999.0}
		_check(shop.try_depart(true) == -1, "second guest refused at cap 1")
		world.cast.stop_waiting_roam(second)
		# 5. A real state change while browsing: released at once where it stood, heading to work.
		var at: Vector2 = actor.position
		world.cast.assign_agent_state(lead, "coding")
		_check(not shop.guests.has(lead) and actor.visible and actor.is_physics_processing(), "state change releases at once")
		_check(actor.position.distance_to(at) <= 1.0, "released guest stays where it stood")
		_check(world.controllers[lead].agent_activity == "coding" and not world.cast.waiting_roam.has(lead), "released guest keeps the new activity, not roaming")
		world.cast.assign_agent_state(lead, "idle")
		world.controllers[lead].clear_assignment()
		world.cast.start_waiting_roam(lead)
	# 6. A nap (long_rest) while browsing releases it.
	if await _visit(lead):
		world.controllers[lead].long_rest = true
		await _frames(2)
		_check(not shop.guests.has(lead) and actor.visible, "long rest releases")
		world.controllers[lead].long_rest = false
		world.cast.start_waiting_roam(lead)
	# 7. An event picking the browsing guest wins: the visit is let go, the actor stays visible for the event.
	# The door lies in no zone (bounds or leisure point), so no catalog event can pick a browser there today, and
	# V19 itself is blocked by its walk target inside the booth (another fix). A test-only copy of V19 (no
	# performance, no phase) and a test-only leisure point at the door prove the guard; both are removed after.
	var events = world.world_events
	if await _visit(lead):
		var fixture := {}
		for event in events.catalog.events:
			if event.id == "V19":
				fixture = event.duplicate(true)
		fixture.id = "TEST_BROWSE_EVENT"
		fixture.erase("performance")
		fixture.erase("phase")
		_check(not events._place_allowed(actor, fixture), "the door is outside every event zone")
		events.catalog.events.append(fixture)
		var points: Array = world.ZONE_INFO.hamlet.get("leisurePoints", [])
		points.append(actor.global_position)
		world.ZONE_INFO.hamlet["leisurePoints"] = points
		events.global_cooldown = 0.0
		events.cooldowns.clear()
		events.last_event = ""
		var started: bool = events.try_start(fixture.id)
		points.erase(actor.global_position)
		_check(started, "test event starts on the browsing guest")
		if started:
			await _frames(2)
			_check(events.has_actor(actor) and not shop.guests.has(lead) and actor.visible, "event takes the browsing guest, visit released")
			_check(actor.position.distance_to(shop.entrance()) <= 24.0, "released guest stays at the door for the event")
			events.cancel_all("test")
		events.catalog.events.erase(fixture)
		world.cast.stop_waiting_roam(lead)
		world.controllers[lead].clear_assignment()
		world.cast.start_waiting_roam(lead)
	# 8. After leaving the door, three protagonists roam 30 s without sticking at the booth or flipping.
	world.venue_visits.set_process(false)
	for index in range(3):
		world.cast.stop_waiting_roam(index)
		world.agents[index].position = shop.entrance() + Vector2(index * 30 - 30, 0)
		world.controllers[index].clear_assignment()
		world.cast.start_waiting_roam(index)
	var last := [0, 0, 0]
	var windows := [[], [], []]
	var worst := 0
	var still := [0, 0, 0]
	var longest_still := 0
	var previous := [world.agents[0].position, world.agents[1].position, world.agents[2].position]
	for frame in range(60 * 30):
		await physics_frame
		for index in range(3):
			var walker = world.agents[index]
			_check(not world.ambient_villagers.in_booth(walker.position, 0.0), "%d walked into the booth at %s" % [index, walker.position])
			var side := 1 if walker.facing.contains("E") else -1 if walker.facing.contains("W") else 0
			if side != 0 and last[index] != 0 and side != last[index]:
				windows[index].append(frame)
			if side != 0:
				last[index] = side
			windows[index] = windows[index].filter(func(f): return frame - f < 300)
			worst = maxi(worst, windows[index].size())
			still[index] = still[index] + 1 if not walker.route.is_empty() and walker.position.distance_to(previous[index]) < 0.05 else 0
			longest_still = maxi(longest_still, still[index])
			previous[index] = walker.position
	_check(worst <= MAX_FLIPS_PER_5S, "flipped left/right %d times within 5 s" % worst)
	_check(longest_still < 60 * 3, "stuck with a route for %.1f s" % (longest_still / 60.0))
	# 9. 900x600 and 1440x810: the pochette booth opens no room (browse has no interior); staff still bobs.
	for size in [Vector2i(900, 600), Vector2i(1440, 810)]:
		root.size = size
		await process_frame
		var hit = world.venue_visits.venue_at(shop.booth_rect().get_center())
		_check(hit == null or hit.data.id != "pochette", "pochette booth click opens no room at %s" % size)
		var before: float = figures.pochette_armor.node.bob
		await _frames(20)
		_check(figures.pochette_armor.node.bob != before, "pochette staff moves at %s" % size)
	# 10. F2 log has the visits.
	var rows: Array = world.debug_overlay.village_events.filter(func(event): return event.event_id == "pochette_visit")
	_check(rows.filter(func(event): return event.status == "구경").size() >= 3, "pochette_visit browse rows in F2 log (%d)" % rows.size())
	print("VENUE BROWSE %s: f2_rows=%d worst_flips_5s=%d longest_still=%.1fs still_while_browsing=%s failures=%d" % ["PASS" if failures == 0 else "FAIL", rows.size(), worst, longest_still / 60.0, still_ok, failures])
	main.free()
	quit(1 if failures else 0)


func _spread(values: Array) -> float:
	if values.is_empty():
		return 0.0
	return float(values.max()) - float(values.min())
