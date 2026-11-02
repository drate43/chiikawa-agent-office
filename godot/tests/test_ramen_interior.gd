extends SceneTree
# Ramen shop interior and cast visits (scripts/ramen_visits.gd): measured stools, door outside the booth
# and on the mesh, walk -> hidden -> seated -> back out, guest cap, immediate release on a real state change
# or a nap, no stall/flip after leaving, the room view at 900x600 and 1440x810, all eight eating clips.
const MAX_FLIPS_PER_5S := 6
const CAST := ["chiikawa", "hachiware", "usagi", "momonga", "kurimanju", "rakko", "shisa", "kani"]
var failures := 0
var world
var ramen


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("RAMEN INTERIOR FAIL: " + message)


func _frames(count: int) -> void:
	for frame in range(count):
		await physics_frame


# Sends index to the ramen door from a spot the roam already uses, then waits until it sits inside.
func _visit(index: int) -> bool:
	var actor = world.agents[index]
	world.cast.stop_waiting_roam(index)
	actor.position = ramen.entrance() + Vector2(-260, 60)
	world.cast.waiting_roam[index] = {"moving": false, "pause": 999.0}
	ramen.last_depart_s = -INF
	ramen.last_visit_s.erase(index)
	var others := []
	for other in range(world.agents.size()):
		if other != index and not ramen.guests.has(other):
			others.append(other)
			world.cast.stop_waiting_roam(other)
			if world.agents[other].position.distance_to(ramen.entrance()) < 160.0:
				world.agents[other].position = Vector2(200 + other * 90, 1180)
	if ramen.try_depart(true) != index:
		_check(false, "%d did not depart (guests %s) visible=%s reaction=%s free=%s greeter_free=%s activity=%s long=%s sleep=%s ctrl=%s clearing=%s" % [index, ramen.guests, actor.visible, actor.reaction_kind, ramen._free(index), world.cast._greeter_free(index), world.controllers[index].agent_activity, world.controllers[index].long_rest, actor.sleeping, actor.controlled, world.cast._roam_clearing_available(ramen.entrance(), index)])
		return false
	_check(ramen.guests[index].phase == "walk" and actor.visible, "walking guest visible")
	for frame in range(60 * 45):
		await physics_frame
		if ramen.seated(index):
			return true
	_check(false, "%d never reached the ramen door: at %s, route %s" % [index, actor.position, actor.route])
	return false


func _run() -> void:
	root.size = Vector2i(900, 600)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	world = main.get_node("World")
	world.map_settings_path = "/private/tmp/ramen-interior-%d.cfg" % OS.get_process_id()
	root.add_child(main)
	world.live_bridge.set_process(false)
	ramen = world.ramen_visits
	ramen.set_process(false)
	var map: RID = world.navigation_region.get_navigation_map()
	# 1. Both maps have the booth; the door is outside booth+20 px and on the mesh; stools inside the picture.
	for expanded in [true, false]:
		world.map_switcher.apply_map_comparison(expanded, false)
		await _frames(10)
		_check(ramen.available(), "ramen booth missing (expanded=%s)" % expanded)
		_check(not world.ambient_villagers.in_booth(ramen.entrance(), 20.0), "door inside booth+20 (expanded=%s)" % expanded)
		_check(NavigationServer2D.map_get_closest_point(map, ramen.entrance()).distance_to(ramen.entrance()) <= 8.0, "door off the mesh (expanded=%s)" % expanded)
	world.day_night.set_phase(0.55)
	var image := Rect2(Vector2.ZERO, Vector2(ramen.data.image_size[0], ramen.data.image_size[1]))
	_check(ramen.texture != null and ramen.texture.get_size() == image.size, "imported ramen picture 1536x1024")
	_check(ramen.data.stools.size() == 8, "8 stools")
	for stool in ramen.data.stools:
		_check(image.has_point(Vector2(stool[0], stool[1])), "stool %s inside the picture" % [stool])
	# 2. Every cast member resolves an eating clip; the five v1 extras use their v1 ramen clip.
	for index in range(world.agents.size()):
		var actor = world.agents[index]
		var id: String = ramen._character(index)
		var animation: String = ramen.eating_animation(actor)
		_check(not animation.is_empty() and actor.clips.frames.get_frame_count(animation) == 6, "%s eating clip %s" % [id, animation])
		if id in ["momonga", "kurimanju", "rakko", "shisa", "kani"]:
			_check(animation.contains(id + "_v1_ramen"), "%s uses its v1 ramen clip, got %s" % [id, animation])
	var ids := range(world.agents.size()).map(func(index): return ramen._character(index))
	for id in CAST:
		_check(ids.has(id), "cast has " + id)
	# 3. Walk -> hidden at the door -> seated -> natural end back out at the door, roaming again.
	ramen.set_process(true)
	for index in range(world.agents.size()):
		world.agents[index].position = Vector2(200 + index * 90, 1180)
	var actor = world.agents[0]
	if await _visit(0):
		_check(not actor.visible and not actor.is_physics_processing(), "seated guest hidden and still")
		var seated_at: Vector2 = actor.position
		_check(seated_at.distance_to(ramen.entrance()) <= 24.0, "seated at the door %s" % seated_at)
		world.actor_visibility.apply()
		_check(not actor.visible, "V visibility pass keeps a seated guest inside")
		await _frames(60)
		_check(actor.position == seated_at and ramen.seated(0), "stays inside")
		ramen.guests[0].remaining = 0.01
		await _frames(3)
		_check(not ramen.guests.has(0) and actor.visible and actor.is_physics_processing(), "guest came back out")
		_check(actor.position.distance_to(ramen.entrance()) <= 24.0, "came out at the door")
		_check(world.cast.waiting_roam.has(0), "strolling again")
	# 4. Cap: three seated guests block a fourth.
	var fake := {}
	for seat in range(3):
		fake[10 + seat] = {"phase": "seated", "seat": seat, "remaining": 99.0, "clip_time": 0.0}
	var kept: Dictionary = ramen.guests
	ramen.guests = fake
	world.cast.waiting_roam[1] = {"moving": false, "pause": 999.0}
	_check(ramen.try_depart(true) == -1, "fourth guest refused at the cap")
	ramen.guests = kept
	# 5. A real state change while seated: released at once, shown at the door, heading to work.
	if await _visit(1):
		var one = world.agents[1]
		world.cast.assign_agent_state(1, "coding")
		_check(not ramen.guests.has(1) and one.visible and one.is_physics_processing(), "state change releases at once")
		_check(one.position.distance_to(ramen.entrance()) <= 24.0, "released guest stands at the door")
		_check(world.controllers[1].agent_activity == "coding", "released guest keeps the new activity")
		_check(not world.cast.waiting_roam.has(1), "released guest is not sent roaming")
		await _frames(5)
		_check(not ramen.guests.has(1) and one.visible, "release holds")
		world.cast.assign_agent_state(1, "idle")
		world.controllers[1].clear_assignment()
		world.cast.start_waiting_roam(1)
	# 6. A nap (long_rest) while seated also releases it.
	if await _visit(2):
		world.controllers[2].long_rest = true
		await _frames(2)
		_check(not ramen.guests.has(2) and world.agents[2].visible, "long rest releases")
		world.controllers[2].long_rest = false
	# 7. Guard: without the booth nobody goes and a guest is let go.
	var staff_id: String = ramen.data.booth_staff
	if await _visit(0):
		ramen.data.booth_staff = "no_such_booth"
		await _frames(2)
		_check(not ramen.guests.has(0) and actor.visible, "missing booth releases")
		world.cast.waiting_roam[0] = {"moving": false, "pause": 999.0}
		_check(ramen.try_depart(true) == -1, "missing booth: no departure")
		ramen.data.booth_staff = staff_id
	# 8. After leaving, the three protagonists roam 40 s without sticking at the booth or flipping.
	for index in range(3):
		world.cast.stop_waiting_roam(index)
		world.agents[index].position = ramen.entrance() + Vector2(index * 30 - 30, 0)
		world.controllers[index].clear_assignment()
		world.cast.start_waiting_roam(index)
	ramen.set_process(false)
	var last := [0, 0, 0]
	var windows := [[], [], []]
	var worst := 0
	var still := [0, 0, 0]
	var longest_still := 0
	var previous := [world.agents[0].position, world.agents[1].position, world.agents[2].position]
	for frame in range(60 * 40):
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
			# Still while it still has a route = stuck (pauses at clearings have no route).
			still[index] = still[index] + 1 if not walker.route.is_empty() and walker.position.distance_to(previous[index]) < 0.05 else 0
			longest_still = maxi(longest_still, still[index])
			previous[index] = walker.position
	_check(worst <= MAX_FLIPS_PER_5S, "flipped left/right %d times within 5 s" % worst)
	_check(longest_still < 60 * 3, "stuck with a route for %.1f s" % (longest_still / 60.0))
	# 9. Room view: fits 900x600 and 1440x810, guests drawn on stools inside the picture, Esc closes.
	for size in [Vector2i(900, 600), Vector2i(1440, 810)]:
		root.size = size
		await process_frame
		world.house_interior.open_ramen()
		await process_frame
		var room = world.house_interior.room
		_check(room.visible and world.house_interior.room_kind == "ramen", "ramen room opens at %s" % size)
		var fitted: Rect2 = ramen.picture_rect(room.size)
		var bounds := Rect2(Vector2.ZERO, room.size)
		_check(bounds.grow(0.5).encloses(fitted) and (is_equal_approx(fitted.size.x, room.size.x) or is_equal_approx(fitted.size.y, room.size.y)), "picture fits %s: %s in %s" % [size, fitted, room.size])
		for seat in range(8):
			_check(fitted.has_point(ramen.stool_position(seat, room.size)), "stool %d inside the fitted picture at %s" % [seat, size])
		var button: Button = world.house_interior.back_button
		_check(bounds.encloses(Rect2(button.position, button.size)), "back button inside the room at %s" % size)
		_check(world.house_interior.caption.text.begins_with("라멘 가게"), "ramen caption")
		var escape := InputEventKey.new()
		escape.keycode = KEY_ESCAPE
		escape.pressed = true
		Input.parse_input_event(escape)
		await process_frame
		await process_frame
		_check(not room.visible, "Esc closes the ramen room at %s" % size)
	# 10. F2 log has the visits.
	var logged: Array = world.debug_overlay.village_events.filter(func(event): return event.event_id == "ramen_visit")
	_check(logged.size() >= 4, "ramen_visit rows in F2 log (%d)" % logged.size())
	print("RAMEN INTERIOR %s: f2_rows=%d worst_flips_5s=%d longest_still=%.1fs failures=%d" % ["PASS" if failures == 0 else "FAIL", logged.size(), worst, longest_still / 60.0, failures])
	main.free()
	quit(1 if failures else 0)
