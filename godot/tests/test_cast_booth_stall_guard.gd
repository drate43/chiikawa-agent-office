extends SceneTree
# Cast roaming and V20 never aim under a shop booth's art; a cast walking near the ramen booth does not
# flip left/right in place (docs/AMBIENT_MOTION_AUDIT_2026-10-31.md, 2차 수정).
const MAX_FLIPS_PER_5S := 6
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("CAST BOOTH STALL GUARD FAIL: " + message)

func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	var world = main.get_node("World")
	world.map_settings_path = "/private/tmp/cast-booth-stall-%d.cfg" % OS.get_process_id()
	root.add_child(main)
	world.live_bridge.set_process(false)
	world.map_switcher.apply_map_comparison(true, false)
	world.day_night.set_phase(0.55)
	for frame in range(10):
		await physics_frame
	var ambient = world.ambient_villagers
	var cast = world.cast
	var staff: Vector2 = world.world_events._staff_position("ramen_armor")
	var booth_point := staff + Vector2(30, -40) # behind the ramen counter, inside the booth art
	_check(ambient.in_booth(booth_point, 0.0), "fixture: %s is inside the ramen booth" % booth_point)
	for index in range(world.agents.size()):
		world.agents[index].position = Vector2(200 + index * 90, 1400)
	# 1. Clearing check (cast roam and guest visits share it) refuses booth points, keeps the east clearings.
	_check(not cast._roam_clearing_available(booth_point, 0), "clearing inside the booth accepted")
	for point: Vector2 in world.ZONE_INFO.east_trail.leisurePoints:
		_check(not ambient.in_booth(point, 20.0) and cast._roam_clearing_available(point, 0), "east clearing %s unusable" % point)
	# 2. Waiting-roam destinations (lanes and clearings) stay out of the booth and on the mesh.
	var map: RID = world.navigation_region.get_navigation_map()
	cast.roam_random.seed = 7
	var actor = world.agents[0]
	cast.stop_waiting_roam(0)
	world.controllers[0].clear_assignment()
	for attempt in range(300):
		actor.position = staff + Vector2(-180 + (attempt % 7) * 60, 120)
		cast.waiting_roam[0] = {"moving": false, "pause": 0.0}
		if cast._route_waiting_actor(0) and not actor.route.is_empty():
			var destination: Vector2 = actor.route[actor.route.size() - 1]
			_check(not ambient.in_booth(destination, 20.0), "roam destination %s inside a booth" % destination)
			_check(NavigationServer2D.map_get_closest_point(map, destination).distance_to(destination) <= 8.0, "roam destination %s off the mesh" % destination)
	cast.stop_waiting_roam(0)
	# 3. V20's walk toward the ramen staff stops in front of the booth.
	var performance = load("res://scripts/event_performance.gd").new(world.world_events)
	var step := {"who": "lead", "do": "walk_to", "target": "staff", "fraction": 0.35, "timeout": 2.5, "subject": staff}
	var sampled := 0
	for x in range(int(staff.x) - 240, int(staff.x) + 241, 16):
		for y in range(int(staff.y) - 240, int(staff.y) + 241, 16):
			var from := Vector2(x, y)
			if from.distance_to(staff) < 96.0 or from.distance_to(staff) > 240.0 or ambient.in_booth(from, 20.0):
				continue
			var spot: Vector2 = performance._spot(step, actor, from, {}, [actor], null, {})
			if spot != Vector2.INF:
				sampled += 1
				_check(not ambient.in_booth(spot, 20.0), "V20 spot %s from %s inside the booth" % [spot, from])
	_check(sampled > 20, "fixture: V20 spots sampled (%d)" % sampled)
	# 4. A sidestep around another walker (mock_agent._begin_yield) never ends under a booth or cuts its corner;
	# event spots (offset/away) refuse booth points too (3차 수정).
	_check(not performance._spot_free(booth_point, false), "event spot inside the booth accepted")
	var other = world.agents[1]
	var yields := 0
	for booth in world.get_node("DistrictScenery").booths:
		var area: Rect2 = booth.rect.grow(80.0)
		for x in range(int(area.position.x), int(area.end.x), 12):
			for y in range(int(area.position.y), int(area.end.y), 12):
				var from := Vector2(x, y)
				if ambient.in_booth(from, 0.0) or NavigationServer2D.map_get_closest_point(map, from).distance_to(from) > 2.0:
					continue
				actor.position = from
				for direction: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
					other.position = from + direction * 90.0
					actor.yield_target = Vector2.INF
					if actor._begin_yield(other, direction, direction.rotated(PI / 2.0) * 64.0):
						yields += 1
						for t in range(11):
							var point: Vector2 = from.lerp(actor.yield_target, t / 10.0)
							var passing: Vector2 = actor.yield_target.lerp(actor.yield_pass_target, t / 10.0)
							_check(not ambient.in_booth(point, 0.0) and not ambient.in_booth(passing, 0.0), "sidestep from %s via %s to %s enters a booth" % [from, actor.yield_target, actor.yield_pass_target])
	actor.yield_target = Vector2.INF
	actor.yield_pass_target = Vector2.INF
	_check(yields > 50, "fixture: sidesteps sampled near booths (%d)" % yields)
	# 5. Three protagonists roaming from the ramen front for 60 s: no in-place left/right flipping.
	cast.roam_random.seed = 11
	for index in range(3):
		world.agents[index].position = staff + Vector2(-120 + index * 120, 110)
		world.controllers[index].clear_assignment()
		cast.start_waiting_roam(index)
	var last := [0, 0, 0]
	var windows := [[], [], []]
	var worst := 0
	var booth_frames := 0
	for frame in range(60 * 60):
		await physics_frame
		for index in range(3):
			# Venue/event walks also use task_state "idle"; measure only this fixture's waiting roam.
			if not cast.waiting_roam.has(index) or (not world.agents[index].route.is_empty() and not world.agents[index].booth_safe_stroll):
				continue
			if ambient.in_booth(world.agents[index].position, 0.0):
				booth_frames += 1
				if booth_frames <= 3:
					print("CAST BOOTH STALL GUARD in booth: agent %d at %s route=%s yield=%s" % [index, world.agents[index].position, world.agents[index].route, world.agents[index].yield_target])
			var facing: String = world.agents[index].facing
			var side := 1 if facing.contains("E") else -1 if facing.contains("W") else 0
			if side != 0 and last[index] != 0 and side != last[index]:
				windows[index].append(frame)
			if side != 0:
				last[index] = side
			windows[index] = windows[index].filter(func(f): return frame - f < 300)
			worst = maxi(worst, windows[index].size())
	_check(worst <= MAX_FLIPS_PER_5S, "cast flipped left/right %d times within 5 s" % worst)
	_check(booth_frames == 0, "cast stood under a booth's art for %d frames" % booth_frames)
	print("CAST BOOTH STALL GUARD %s: v20_spots=%d worst_flips_5s=%d booth_frames=%d failures=%d" % ["PASS" if failures == 0 else "FAIL", sampled, worst, booth_frames, failures])
	main.free()
	quit(1 if failures else 0)
