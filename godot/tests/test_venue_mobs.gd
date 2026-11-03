extends SceneTree
# Mob guests (guest_kinds "mob" in data/venues.json, scripts/venue_visits.gd + ambient_villagers.claim_for_visit):
# spots pass the resident rules on both maps; pochette: a nearby background resident walks to its own spot, stands
# still facing the booth while the staff waves, then strolls on; an event prefers a free resident and takes a
# visiting one only when none is free (visit released); ramen (mob_clip eat_S): eats standing at its spot outside the
# booth, visible, the clip advancing, pose cleared at the end or by an event; residents without the clip are not
# picked; the cast comes first (a cast departure sends the mob out); 60 s of busy visits
# leave no resident flipping, stuck with a route or inside a booth; F2 rows.
const MAX_FLIPS_PER_5S := 6
var failures := 0
var world
var ambient


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("VENUE MOBS FAIL: " + message)


func _frames(count: int) -> void:
	for frame in range(count):
		await physics_frame


func _spot(venue) -> Vector2:
	return Vector2(float(venue.data.mob_entrances[0][0]), float(venue.data.mob_entrances[0][1]))


# Only mob stays visible, on the mesh near the venue's mob spot; the cast waits far away.
func _stage(venue, mob, offset: Vector2) -> void:
	var map: RID = world.navigation_region.get_navigation_map()
	for index in range(world.agents.size()):
		if not world.venue_visits.has_guest(index):
			world.cast.stop_waiting_roam(index)
			world.agents[index].position = Vector2(200 + index * 90, 1180)
	for other in ambient.actors:
		other.visible = other == mob
		other.collision_layer = 8 if other == mob else 0 # a hidden fixture resident must not block the walk
	mob.position = NavigationServer2D.map_get_closest_point(map, _spot(venue) + offset)
	mob.assign_route(PackedVector2Array())
	mob.yield_target = Vector2.INF
	mob.interacting = false
	mob.pause_remaining = 999.0
	venue.last_mob_depart_s = -INF
	venue.last_mob_visit_s.clear()


func _wait_phase(venue, mob, phase: String) -> bool:
	for frame in range(60 * 45):
		await physics_frame
		if venue.mob_guests.get(mob, {}).get("phase", "") == phase:
			return true
	var rows: Array = world.debug_overlay.village_events.filter(func(event): return event.event_id == "%s_mob_visit" % venue.data.id)
	_check(false, "%s never reached %s at %s: at %s, route %s guests %s last rows %s" % [mob.name, phase, venue.data.id, mob.position, mob.route, venue.mob_guests, rows.slice(-3)])
	return false


func _run() -> void:
	root.size = Vector2i(900, 600)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	world = main.get_node("World")
	world.map_settings_path = "/private/tmp/venue-mobs-%d.cfg" % OS.get_process_id()
	root.add_child(main)
	world.live_bridge.set_process(false)
	world.venue_visits.set_process(false)
	world.day_night.set_phase(0.55)
	ambient = world.ambient_villagers
	var shop = world.venue_visits.venue("pochette")
	var ramen = world.venue_visits.venue("ramen")
	var map: RID = world.navigation_region.get_navigation_map()
	# 1. Both maps: every mob spot is outside booth+20, on the mesh and passes the resident rules; the pochette spot
	# keeps 96 px from the cast door.
	for expanded in [false, true]:
		world.map_switcher.apply_map_comparison(expanded, false)
		await _frames(10)
		for index in range(world.agents.size()):
			world.agents[index].position = Vector2(200 + index * 90, 1180)
		for venue in [shop, ramen]:
			var spot := _spot(venue)
			_check(not ambient.in_booth(spot, 20.0), "%s mob spot inside booth+20 (expanded=%s)" % [venue.data.id, expanded])
			_check(NavigationServer2D.map_get_closest_point(map, spot).distance_to(spot) <= 8.0, "%s mob spot off the mesh (expanded=%s)" % [venue.data.id, expanded])
			_check(ambient.safe_point(spot) != Vector2.INF and ambient.safe_point(spot).distance_to(spot) <= 8.0, "%s mob spot fails safe_point (expanded=%s)" % [venue.data.id, expanded])
		_check(_spot(shop).distance_to(shop.entrance()) >= 96.0, "pochette mob spot 96 px from the cast door")
	for frame in range(120):
		await physics_frame
		if ambient.actors.size() == 4 and ambient.actors.all(func(actor): return actor.is_visible_in_tree()):
			break
	_check(ambient.actors.size() == 4, "four residents on the expanded map")
	for venue in [shop, ramen]:
		venue.data.mob_chance = 0.0 # no random departures; the test forces them
		venue.data.chance = 0.0
	world.venue_visits.set_process(true)
	# 2. Pochette: walk -> browse (visible, still, facing the booth, staff waves) -> natural end, strolling again.
	var mob = ambient.actors[0]
	var other = ambient.actors[1]
	var figures: Dictionary = world.staff_npcs.figures
	_stage(shop, mob, Vector2(-220, -60))
	_check(shop.try_depart_mob(true) == mob, "pochette mob departs: pos %s visiting %s" % [mob.position, ambient.visiting])
	var waves: int = figures.pochette_armor.node.gestures_played
	var browsed_still := true
	if not shop.mob_guests.is_empty() and await _wait_phase(shop, mob, "browse"):
		_check(mob.is_visible_in_tree() and mob.position.distance_to(_spot(shop)) <= 24.0, "browsing at its spot %s" % mob.position)
		_check(figures.pochette_armor.node.gestures_played == waves + 1, "staff waves at the mob")
		_check(world.debug_overlay.village_events.any(func(event): return event.event_id == "pochette_mob_visit" and event.status == "구경"), "F2 has the pochette browse row")
		_check(mob.facing in ["E", "SE"], "faces the booth, got %s" % mob.facing)
		var at: Vector2 = mob.position
		var facing: String = mob.facing
		shop.mob_guests[mob].remaining = 3.0
		for frame in range(60 * 2):
			await physics_frame
			if mob.position.distance_to(at) > 2.0 or mob.facing != facing:
				browsed_still = false
		_check(browsed_still and shop.mob_guests.has(mob), "stands still facing the booth while browsing")
		# 3. Events: a free resident in range is preferred over the visiting one.
		other.visible = true
		other.position = _spot(shop) + Vector2(0, -150)
		var picked = ambient.claim_observer(_spot(shop), 300.0)
		_check(picked == other and shop.mob_guests.has(mob), "event picks the free resident, the visit goes on")
		ambient.release_observer(picked)
		other.visible = false
		await _frames(60 * 2)
		_check(not shop.mob_guests.has(mob) and not ambient.visiting.has(mob) and mob.is_visible_in_tree(), "browse ended")
		await _frames(90)
		_check(not mob.route.is_empty() or mob.position.distance_to(at) > 4.0, "strolling again after the browse")
	# 4. Event wins: with no free resident in range, a visiting mob is taken and its visit released.
	_stage(shop, mob, Vector2(-220, -60))
	if shop.try_depart_mob(true) == mob and await _wait_phase(shop, mob, "browse"):
		var picked = ambient.claim_observer(_spot(shop), 80.0)
		_check(picked == mob and not ambient.visiting.has(mob) and mob.observing, "event takes the visiting mob")
		await _frames(2)
		_check(not shop.mob_guests.has(mob) and mob.is_visible_in_tree(), "visit released for the event")
		ambient.release_observer(mob)
	# 5. Cast first: a browsing mob makes room when a protagonist departs to the shop (cap 1).
	_stage(shop, mob, Vector2(-220, -60))
	if shop.try_depart_mob(true) == mob and await _wait_phase(shop, mob, "browse"):
		var lead := 0
		world.agents[lead].position = NavigationServer2D.map_get_closest_point(map, shop.entrance() + Vector2(-220, -140))
		world.cast.waiting_roam[lead] = {"moving": false, "pause": 999.0}
		shop.last_depart_s = -INF
		shop.last_visit_s.erase(lead)
		_check(shop.try_depart(true) == lead, "cast guest departs while a mob browses")
		_check(not shop.mob_guests.has(mob) and not ambient.visiting.has(mob), "mob made room for the cast")
		_check(shop.try_depart_mob(true) == null, "no mob while the cast guest holds the shop")
		shop.release(lead)
		world.cast.stop_waiting_roam(lead)
		world.agents[lead].position = Vector2(200, 1180)
	# 6. Ramen (mob_clip eat_S): eats standing at its spot, visible with collision, outside booth+20, never inside the
	# room; the clip runs and stays put; at the end the pose is cleared and it strolls on. A resident whose art has no
	# eat_S (pointed ears) is never picked.
	_check(ramen.data.get("mob_clip", "") == "eat_S", "ramen mob_clip is eat_S")
	_check(mob.sprite.sprite_frames.has_animation("eat_S") and mob.sprite.sprite_frames.get_frame_count("eat_S") >= 4, "gray resident art has the eat_S clip")
	var eared = ambient.actors[1]
	_check(not eared.sprite.sprite_frames.has_animation("eat_S"), "pointed-ear art has no eat_S")
	_stage(ramen, eared, Vector2(-200, 60))
	_check(ramen.try_depart_mob(true) == null and not ambient.visiting.has(eared), "a resident without eat_S is not sent to ramen")
	_stage(ramen, mob, Vector2(-200, 60))
	var ramen_waves: int = figures.ramen_armor.node.gestures_played if figures.has("ramen_armor") else 0
	if ramen.try_depart_mob(true) == mob and await _wait_phase(ramen, mob, "eat"):
		_check(mob.visible and mob.collision_layer == 8, "eating mob stays visible with collision")
		_check(mob.position.distance_to(_spot(ramen)) <= 24.0 and not ambient.in_booth(mob.position, 20.0), "eats at its spot outside booth+20: %s" % mob.position)
		_check(not ramen.booth_rect().grow(20.0).has_point(mob.position), "outside the ramen booth rect+20 %s" % ramen.booth_rect())
		_check(ramen.seated_count() == 0, "no stool taken")
		_check(world.debug_overlay.village_events.any(func(event): return event.event_id == "ramen_mob_visit" and event.status == "먹음"), "F2 has the ramen eat row")
		_check(not figures.has("ramen_armor") or figures.ramen_armor.node.gestures_played == ramen_waves + 1, "ramen staff waves at the mob")
		var at: Vector2 = mob.position
		var frames_seen := {}
		var stayed := true
		ramen.mob_guests[mob].remaining = 4.0
		for frame in range(60 * 3):
			await physics_frame
			stayed = stayed and mob.position.distance_to(at) <= 2.0 and mob.sprite.animation == "eat_S" and mob.sprite.visible
			frames_seen[mob.sprite.frame] = true
		_check(stayed and ramen.mob_guests.has(mob), "plays eat_S standing still for 3 s")
		_check(frames_seen.size() >= 4, "the eat clip advances (%d frames seen)" % frames_seen.size())
		ramen.mob_guests[mob].remaining = 0.01
		await _frames(3)
		_check(not ramen.mob_guests.has(mob) and not ambient.visiting.has(mob) and mob.pose_animation.is_empty(), "eating ended, pose cleared")
		await _frames(2)
		_check(mob.sprite.animation != "eat_S", "back to idle/walk art after eating, got %s" % mob.sprite.animation)
	# 6b. An event takes an eating mob: pose cleared at once (release_from_visit).
	_stage(ramen, mob, Vector2(-200, 60))
	if ramen.try_depart_mob(true) == mob and await _wait_phase(ramen, mob, "eat"):
		var picked = ambient.claim_observer(_spot(ramen), 80.0)
		_check(picked == mob and mob.pose_animation.is_empty(), "event takes the eating mob and clears the pose")
		await _frames(2)
		_check(not ramen.mob_guests.has(mob) and mob.sprite.animation != "eat_S", "eat visit released for the event")
		ambient.release_observer(mob)
	# 7. 60 s with every resident visible and visits rolling every check: no flip storm, no stall with a route, no
	# booth stay; at most max_mob_guests per venue at once.
	for actor in ambient.actors:
		actor.visible = true
		actor.collision_layer = 8
		actor.pause_remaining = 0.0
	for venue in [shop, ramen]:
		venue.data.mob_chance = 1.0
		venue.data.mob_gap_seconds = 6.0
		venue.data.mob_cooldown_seconds = 10.0
		venue.data.mob_pick_distance = 900.0
	var count: int = ambient.actors.size()
	var last := []
	var windows := []
	var still := []
	var previous := []
	for index in range(count):
		last.append(0)
		windows.append([])
		still.append(0)
		previous.append(ambient.actors[index].position)
	var worst := 0
	var longest_still := 0
	var booth_frames := 0 # standing still inside a booth rect
	var booth_walk_frames := 0 # any frame inside a booth rect (walking along its painted edge included)
	var over_cap := false
	var departs_before: int = world.debug_overlay.village_events.filter(func(event): return event.event_id.ends_with("_mob_visit") and event.status == "출발").size()
	for frame in range(60 * 60):
		await physics_frame
		for venue in [shop, ramen]:
			over_cap = over_cap or venue.mob_guests.size() > int(venue.data.max_mob_guests)
		for index in range(count):
			var walker = ambient.actors[index]
			if not walker.is_visible_in_tree():
				continue
			if ambient.in_booth(walker.position, 0.0):
				booth_walk_frames += 1
			if ambient.in_booth(walker.position, 0.0) and walker.position.distance_to(previous[index]) < 0.05:
				booth_frames += 1
				if booth_frames % 60 == 1:
					print("in booth: %s at %s visiting=%s route_end=%s yield=%s" % [walker.name, walker.position, ambient.visiting.get(walker, ""), walker.route[-1] if not walker.route.is_empty() else null, walker.yield_target])
			var side := 1 if walker.facing.contains("E") else -1 if walker.facing.contains("W") else 0
			if side != 0 and last[index] != 0 and side != last[index]:
				windows[index].append(frame)
			if side != 0:
				last[index] = side
			windows[index] = windows[index].filter(func(f): return frame - f < 300)
			worst = maxi(worst, windows[index].size())
			still[index] = still[index] + 1 if walker.route_index < walker.route.size() and walker.yield_target == Vector2.INF and walker.position.distance_to(previous[index]) < 0.05 else 0
			longest_still = maxi(longest_still, still[index])
			previous[index] = walker.position
	var departs: int = world.debug_overlay.village_events.filter(func(event): return event.event_id.ends_with("_mob_visit") and event.status == "출발").size() - departs_before
	_check(departs >= 2, "mobs visited during the busy minute (%d)" % departs)
	_check(not over_cap, "mob cap held")
	_check(worst <= MAX_FLIPS_PER_5S, "flipped left/right %d times within 5 s" % worst)
	_check(longest_still < 60 * 3, "stuck with a route for %.1f s" % (longest_still / 60.0))
	_check(booth_frames == 0, "a resident stood still inside a booth for %d frames" % booth_frames)
	# 8. Map change lets every visit go (hidden mobs shown, collision back).
	world.map_switcher.apply_map_comparison(false, false)
	await _frames(3)
	_check(ambient.visiting.is_empty() and shop.mob_guests.is_empty() and ramen.mob_guests.is_empty(), "map change released visits")
	_check(ambient.actors.all(func(actor): return actor.collision_layer == 8), "collision restored after the map change")
	# 9. F2 rows (browse/eat rows are checked where they happen: the log keeps only the last MAX_ENTRIES).
	var rows: Array = world.debug_overlay.village_events.filter(func(event): return event.event_id in ["pochette_mob_visit", "ramen_mob_visit"])
	_check(not rows.any(func(event): return event.event_id == "ramen_mob_visit" and event.status == "착석"), "ramen mobs never sit inside")
	print("VENUE MOBS %s: busy_departs=%d worst_flips_5s=%d longest_still=%.1fs booth_still_frames=%d booth_walk_frames=%d f2_rows=%d failures=%d" % ["PASS" if failures == 0 else "FAIL", departs, worst, longest_still / 60.0, booth_frames, booth_walk_frames, rows.size(), failures])
	main.free()
	quit(1 if failures else 0)
