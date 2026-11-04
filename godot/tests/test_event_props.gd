extends SceneTree

# 2026-11-03 prop and other-zone events on the production map, base and expanded: V27 kani greeting, V31 falling
# konjac, V32 special ice, V34 square movie, V37 drifting watermelon, V38/V39 special work in the forest/meadow.
# Each plays to the end with its scene-owned prop (creature) inside its zones and away from the request board and
# reward counter, then frees it; its cooldown holds; new work or an approval wait cancels it at once and frees the
# prop; V38/V39 never start while their zone has real work and yield with zone_work when it arrives.
const EventPerformance := preload("res://scripts/event_performance.gd")
const IDS := ["V27", "V31", "V32", "V34", "V37", "V38", "V39", "V40"]
const PHASE_SAMPLE := {"morning": 0.05, "day": 0.3, "evening": 0.6, "night": 0.8}
const SIDES := [Vector2(110, 0), Vector2(-110, 0), Vector2(0, 110), Vector2(0, -110)]
const QUIET := {"V38": ["forest_marron", "researching"], "V39": ["meadow", "coding"], "V40": ["battle", "debugging"]}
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
		push_error("EVENT PROPS FAIL: " + label)


func _event(id: String) -> Dictionary:
	return events.catalog.events.filter(func(item): return item.id == id)[0]


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	world = main.get_node("World")
	var prefix := "/private/tmp/event-props-%d" % OS.get_process_id()
	world.map_settings_path = prefix + ".cfg"
	world.restoration_save_path = prefix + "-restoration"
	root.add_child(main)
	world.live_bridge.set_process(false)
	events = world.world_events
	events.variant_roll = func() -> float: return 0.0
	world.guest_visitors.drop_in_remaining = 1e9
	world.venue_visits.set_process(false)
	world.ramen_visits.set_process(false)
	for _frame in range(30):
		await physics_frame
	_schema()
	for expanded in [false, true]:
		world.map_switcher.apply_map_comparison(expanded, false)
		for _frame in range(10):
			await physics_frame
		var label := "expanded " if expanded else "base "
		_stage_spots(label)
		for id in IDS:
			await _play(label, id)
			await _yield(label, id)
		for id in QUIET:
			await _quiet(label, id)
	events.cancel_all("test_end")
	main.free()
	print("EVENT PROPS: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _schema() -> void:
	for id in IDS:
		var event := _event(id)
		_check(EventPerformance.invalid(event).is_empty(), id + " steps valid: " + EventPerformance.invalid(event))
		_check(EventPerformance.planned_seconds(event) <= float(event.duration_seconds), id + " fits its cap")
		if event.has("creature"):
			var sheet: Dictionary = event.creature.sheet
			var image := Image.load_from_file(sheet.path)
			_check(image != null and image.get_width() == int(sheet.cell_size[0]) and image.get_height() == int(sheet.cell_size[1]), id + " prop picture is one [w, h] cell: " + sheet.path)
			_check(String(event.note).contains("creature.sheet.path") and String(event.asset_review).contains("임시"), id + " names its stand-in picture and swap point")
	# A prop without a stage is fine; a venue stage still is not (the prop needs zone bounds).
	var sheet := {"path": "res://x.png", "columns": 1, "cell_size": [10, 10], "fps": 1, "foot_pivot": [5, 10]}
	var free := {"witnesses": [], "creature": {"sheet": sheet}, "performance": {"steps": [{"who": "creature", "do": "appear", "target": "lead", "offset": [0, -90], "seconds": 0.3}]}}
	_check(EventPerformance.invalid(free).is_empty(), "a prop needs no stage")
	free.stage = {"venue": "ramen", "offsets": [[140, -20]]}
	_check(not EventPerformance.invalid(free).is_empty(), "a prop never takes a venue stage")


# V37-V39 stage points pass the walk-spot rules on both maps and leave a witness side free.
func _stage_spots(label: String) -> void:
	var check = EventPerformance.new(events)
	for id in ["V37", "V38", "V39", "V40"]:
		var event := _event(id)
		var bounds: Rect2 = world.ZONE_INFO[event.stage.zone].bounds
		for point in event.stage.points:
			var spot := Vector2(point[0], point[1])
			var where: String = label + id + " " + str(spot)
			_check(bounds.has_point(spot) and check._spot_free(spot, true), where + " is a free spot inside " + event.stage.zone)
			_check(check._spot_free(spot + Vector2(56, 0), true) or check._spot_free(spot - Vector2(56, 0), true), where + " has a free witness side")


func _put(index: int, position: Vector2) -> void:
	var actor = world.agents[index]
	world.cast.stop_waiting_roam(index)
	world.controllers[index].clear_assignment()
	actor.route.clear()
	actor.route_index = 0
	actor.velocity = Vector2.ZERO
	actor.global_position = position


func _reset(event: Dictionary) -> void:
	events.cancel_all("fixture")
	events.cooldowns.clear()
	events.global_cooldown = 0.0
	events.last_event = ""
	events.daily_used.clear()
	events.attempt_remaining = 1e9
	# Stage spots must have nobody else within 96 px (_stage_points reads the background mobs too): park them in a corner so
	# where a wandering mob happens to stand never decides whether a scene can start.
	if world.ambient_villagers != null:
		world.ambient_villagers.set_process(false)
		for mob in world.ambient_villagers.actors:
			mob.global_position = Vector2(24, 24)
	# Support cast held in place by an earlier visit (_visit) and not part of this event would stand on its stage spot.
	var cast_ids: Array = (event.actor if event.actor is Array else [event.actor]) + event.witnesses
	for index in range(3, world.agents.size()):
		if world.agents[index].visible and not cast_ids.has(world.agents[index].behavior_profile.character_id):
			world.agents[index].global_position = Vector2(24, 48)
	# Earlier checks leave state behind (an approval wait from _yield, a resting character that fell asleep after 10 s) and a
	# character in either never leads (_eligible), so the later an event runs the fewer leads it finds: start each from idle.
	for index in range(3):
		var actor = world.agents[index]
		world.controllers[index].pending_activity = ""
		world.controllers[index].clear_assignment()
		world.controllers[index].agent_activity = "idle"
		actor.task_state = "idle"
		if actor.sleeping:
			actor.set_sleeping(false)
	var phase: float = PHASE_SAMPLE[event.get("phase", "day")]
	world.day_night.set_phase(phase)
	events.previous_day_phase = phase


func _lead(event: Dictionary) -> int:
	return events._index(String(event.actor[0] if event.actor is Array else event.actor))


# Support cast (momonga, kani) is in the village only while visiting; the visit is held in place.
func _visit(event: Dictionary) -> void:
	for character in (event.actor if event.actor is Array else [event.actor]) + event.witnesses:
		var index: int = events._index(String(character))
		if index < 3 or world.agents[index].visible:
			continue
		var arrived: Array = world.guest_visitors.start_drop_in([character])
		for visitor in arrived:
			world.guest_visitors.drop_ins[visitor].phase = "stay"
			world.guest_visitors.drop_ins[visitor].hop = 1e9
			world.guest_visitors.drop_ins[visitor].remaining = 1e9
		_check(world.agents[index].visible, event.id + " visitor arrives: " + character)


# The first lead spot in its zones (grid order) where the event starts with its witness beside it.
func _start(event: Dictionary) -> bool:
	_visit(event)
	var lead := _lead(event)
	for zone in event.zones:
		if not world.ZONE_INFO.has(zone):
			continue
		var bounds: Rect2 = world.ZONE_INFO[zone].bounds
		for x in range(int(bounds.position.x) + 24, int(bounds.end.x) - 24, 24):
			for y in range(int(bounds.position.y) + 24, int(bounds.end.y) - 24, 24):
				var point := Vector2(x, y)
				_reset(event)
				_put(lead, point)
				if not events._place_allowed(world.agents[lead], event):
					continue
				for side in SIDES:
					for index in range(3):
						if index != lead:
							_put(index, point - side * (2.0 + index))
					if not event.witnesses.is_empty():
						_put(events._index(event.witnesses[0]), point + side)
					if events.try_start(event.id):
						return true
	return false


func _creatures() -> int:
	return root.find_children("EventCreature", "", true, false).size()


func _near_desk(spot: Vector2) -> bool:
	for info in world.ZONE_INFO.values():
		for name in ["requestBoard", "rewardCounter"]:
			if info.has(name) and info[name].position.distance_to(spot) < 96.0:
				return true
	return false


func _play(label: String, id: String) -> void:
	var event := _event(id)
	var where := label + id + " "
	_check(_start(event), where + "starts on the production map")
	if events.active.is_empty():
		return
	var performance = events.active.performance
	var registry: Dictionary = world.registry.records.duplicate(true)
	var bounds := Rect2()
	if event.has("stage"):
		bounds = world.ZONE_INFO[event.stage.zone].bounds
	else:
		for zone in event.zones:
			bounds = world.ZONE_INFO[zone].bounds if not bounds.has_area() else bounds.merge(world.ZONE_INFO[zone].bounds)
	var walks: Array = []
	for steps in performance.groups:
		for step in steps:
			if step.do == "walk_to":
				for actor in step.actors:
					walks.append({"step": step, "actor": actor, "seen": false, "miss": -1.0})
	var speeds := {}
	for participant in events.active.participants:
		speeds[participant.actor] = performance.speeds.get(participant.actor, participant.actor.move_speed)
	var seen := false
	var inside := true
	var clean := true
	var elapsed := 0.0
	while not events.active.is_empty() and elapsed < 20.0:
		await process_frame
		elapsed += world.get_process_delta_time()
		if is_instance_valid(performance.creature) and performance.creature.visible:
			seen = true
			inside = inside and bounds.has_point(performance.creature.position) and not _near_desk(performance.creature.position)
		clean = clean and world.registry.records == registry
		for walk in walks:
			if is_same(performance.walking.get(walk.actor), walk.step):
				walk.seen = true
			elif walk.seen and walk.miss < 0.0:
				walk.miss = walk.actor.global_position.distance_to(walk.step.spots[walk.actor])
	var last: Dictionary = world.debug_overlay.village_events[-1]
	_check(last.get("event_id") == id and last.get("status") == "종료", where + "completes (%s after %.1fs)" % [last, elapsed])
	_check(elapsed <= float(event.duration_seconds) + 0.1, where + "ends within its cap (%.1fs)" % elapsed)
	_check(clean, where + "registry untouched")
	if event.has("creature"):
		_check(seen and inside, where + "the prop shows inside its zones, off the board and counter")
	await process_frame
	_check(not is_instance_valid(performance.creature) and _creatures() == 0 and performance.tweens.is_empty(), where + "no prop or tween left")
	for walk in walks:
		_check(walk.seen and walk.miss >= 0.0 and walk.miss <= 12.0, where + "walker reaches its spot (miss %.1fpx)" % walk.miss)
	for participant in performance.active.participants:
		var index: int = participant.index
		_check(world.social_effects[index].text.is_empty(), where + "labels cleared %d" % index)
		_check(participant.actor.move_speed == speeds[participant.actor] and participant.actor.sprite.visible and participant.actor.sprite.offset == Vector2.ZERO, where + "speed, sprite and offset restored %d" % index)
		_check(world.controllers[index].is_processing() and (world.cast.waiting_roam.has(index) if index < 3 else world.guest_visitors.drop_ins.has(index)), where + "hands %d back to roaming or its visit" % index)
	events.global_cooldown = 0.0
	events.last_event = ""
	_check(not events.try_start(id) and float(events.cooldowns.get(id, 0.0)) > 0.0, where + "cooldown blocks a repeat")
	print("EVENT PROPS %s%s %.2fs" % [label, id, elapsed])


# New work for the lead, or an approval wait for the other, ends the scene at once and frees its prop.
func _yield(label: String, id: String) -> void:
	var event := _event(id)
	for mutation in ["new_work", "approval"]:
		var where: String = label + id + " " + mutation + " "
		_check(_start(event), where + "setup")
		if events.active.is_empty():
			continue
		var performance = events.active.performance
		for _frame in range(50):
			await process_frame
		var target: int = events.active.participants[-1].index if mutation == "approval" else events.active.participants[0].index
		world.controllers[target].pending_activity = "coding" if mutation == "new_work" else "waiting_approval"
		await process_frame
		await process_frame
		_check(events.active.is_empty() and world.debug_overlay.village_events[-1].get("status") == "중단", where + "yields at once (%s)" % [world.debug_overlay.village_events[-1]])
		world.controllers[target].pending_activity = ""
		await process_frame
		_check(not is_instance_valid(performance.creature) and _creatures() == 0 and performance.tweens.is_empty(), where + "cancel frees the prop")


# Real work in the special-work zone always wins: a reserved slot or pending zone work blocks the start, and work
# arriving mid-scene cancels it with zone_work.
func _quiet(label: String, id: String) -> void:
	var event := _event(id)
	var zone: String = QUIET[id][0]
	var activity: String = QUIET[id][1]
	var where := label + id + " "
	_check(world.LAYOUT.activity_zones.get(activity) == zone, where + activity + " is " + zone + " work")
	_check(_start(event), where + "quiet setup")
	events.cancel_all("fixture")
	var slot = world.interactions[zone][0]
	_check(slot.reserve(7, activity), where + "fixture reserves a slot")
	events.cooldowns.clear()
	events.global_cooldown = 0.0
	events.last_event = ""
	_check(not events.try_start(id), where + "a reserved slot blocks the start")
	slot.release(7)
	var worker: int = events._index("kani")
	world.controllers[worker].pending_activity = activity
	_check(not events.try_start(id), where + "pending zone work blocks the start")
	world.controllers[worker].pending_activity = ""
	_check(_start(event), where + "a quiet zone starts it")
	if events.active.is_empty():
		return
	var performance = events.active.performance
	for _frame in range(60):
		await process_frame
	world.controllers[worker].pending_activity = activity
	await process_frame
	await process_frame
	var last: Dictionary = world.debug_overlay.village_events[-1]
	_check(events.active.is_empty() and last.get("reason") == "zone_work", where + "zone work cancels with zone_work (%s)" % [last])
	world.controllers[worker].pending_activity = ""
	await process_frame
	_check(not is_instance_valid(performance.creature) and _creatures() == 0, where + "cancel frees the prop")
