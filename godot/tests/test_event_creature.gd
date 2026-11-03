extends SceneTree

# V30 "토벌 숲 가장자리의 들짐승" (docs/EVENT_PERFORMANCE_PLAN_2026-11-01.md 8차) on the production map, base and
# expanded: the creature prop's schema, each ending played to the end (usagi_rush only under an usagi lead), real
# work always first (a reserved battle slot or anyone doing/about to do debugging blocks the start, and work that
# arrives mid-scene cancels it with zone_work while the worker reaches its own slot), the registry and the battle
# reservations untouched every frame, and no creature node or tween left after an end, a cancel or a map change.
const EventPerformance := preload("res://scripts/event_performance.gd")
const Variants := preload("res://scripts/rules/event_variant_rules.gd")
const RESULT_CLIPS := ["hunting", "celebrating", "surprised", "disappointed"] # mapped to real results (action_clips.gd)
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
		push_error("EVENT CREATURE FAIL: " + label)


func _event() -> Dictionary:
	return events.catalog.events.filter(func(item): return item.id == "V30")[0]


func _run() -> void:
	_schema()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	world = main.get_node("World")
	var prefix := "/private/tmp/event-creature-%d" % OS.get_process_id()
	world.map_settings_path = prefix + ".cfg"
	world.restoration_save_path = prefix + "-restoration"
	root.add_child(main)
	world.live_bridge.set_process(false)
	events = world.world_events
	world.guest_visitors.drop_in_remaining = 1e9
	world.venue_visits.set_process(false)
	for _frame in range(30):
		await physics_frame
	for expanded in [false, true]:
		world.map_switcher.apply_map_comparison(expanded, false)
		for _frame in range(10):
			await physics_frame
		var label := "expanded " if expanded else "base "
		await _play(label, "chiikawa", "base")
		await _play(label, "chiikawa", "creature_near")
		await _play(label, "usagi", "usagi_rush")
		await _quiet(label)
	await _map_change()
	events.cancel_all("test_end")
	main.free()
	print("EVENT CREATURE: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _schema() -> void:
	var sheet := {"path": "res://x.png", "columns": 4, "cell_size": 160, "fps": 5, "foot_pivot": [80, 130]}
	var zone := {"zone": "battle", "points": [[1430, 712]]}
	var appear := {"who": "creature", "do": "appear", "target": "stage", "offset": [0, 62], "seconds": 0.5}
	var base := {"witnesses": ["usagi"], "stage": zone, "creature": {"sheet": sheet}}
	var with_steps := func(steps: Array) -> Dictionary:
		var event: Dictionary = base.duplicate(true)
		event.performance = {"steps": steps}
		return event
	_check(EventPerformance.invalid(with_steps.call([appear, {"who": "creature", "do": "shake", "seconds": 0.3}, {"who": "creature", "do": "walk_to", "target": "stage", "offset": [0, 150], "timeout": 0.8}, {"who": "creature", "do": "vanish", "seconds": 0.4}, {"who": "lead", "do": "face", "target": "creature"}])).is_empty(), "appear, shake, slide, vanish and facing it are valid")
	var bad := {
		"a creature step before it appears": [{"who": "creature", "do": "shake", "seconds": 0.3}],
		"a creature step after it vanished": [appear, {"who": "creature", "do": "vanish", "seconds": 0.3}, {"who": "creature", "do": "shake", "seconds": 0.3}],
		"the creature cannot speak": [appear, {"who": "creature", "do": "say", "text": "!", "seconds": 1.0}],
		"the creature cannot walk away": [appear, {"who": "creature", "do": "walk_to", "target": "away", "distance": 40, "timeout": 1.0}],
		"appear needs seconds": [{"who": "creature", "do": "appear", "target": "stage"}],
		"only the creature appears": [{"who": "lead", "do": "appear", "target": "stage", "seconds": 0.5}],
		"nobody walks to the creature": [appear, {"who": "lead", "do": "walk_to", "target": "creature", "timeout": 1.0}],
	}
	for label in bad:
		_check(not EventPerformance.invalid(with_steps.call(bad[label])).is_empty(), label)
	var no_sheet: Dictionary = with_steps.call([appear])
	no_sheet.erase("creature")
	_check(not EventPerformance.invalid(no_sheet).is_empty(), "creature steps need event.creature.sheet")
	var venue_stage: Dictionary = with_steps.call([appear])
	venue_stage.stage = {"venue": "ramen", "offsets": [[140, -20]]}
	_check(not EventPerformance.invalid(venue_stage).is_empty(), "creature steps need a zone stage")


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
	events.daily_used.clear()
	events.attempt_remaining = 1e9
	world.day_night.phase = 0.3 # V30 is a day scene
	events.previous_day_phase = 0.3


func _roll(pool: Array, variant: String) -> float:
	for step in range(100):
		if Variants.pick(pool, "", step / 100.0).id == variant:
			return step / 100.0
	return -1.0


# A resting lead on the east trail, its witness beside it, the third protagonist and the residents far away.
func _arrange(lead: int, witness: int, other: int) -> bool:
	_put(other, Vector2(400, 300))
	for mob in world.ambient_villagers.actors:
		mob.global_position = Vector2(300, 900)
	var bounds: Rect2 = world.ZONE_INFO.east_trail.bounds
	for x in range(int(bounds.position.x) + 24, int(bounds.end.x) - 24, 24):
		for y in range(int(bounds.position.y) + 24, int(bounds.end.y) - 24, 24):
			_put(lead, Vector2(x, y))
			if not events._place_allowed(world.agents[lead], _event()):
				continue
			for side in [Vector2(96, 0), Vector2(-96, 0), Vector2(72, 72), Vector2(-72, 72), Vector2(0, 96), Vector2(0, -96)]:
				_put(witness, Vector2(x, y) + side)
				if events._place_allowed(world.agents[witness], _event()) and events._eligible(witness) and events._eligible(lead):
					return true
	return false


func _battle_state() -> Array:
	return world.interactions.battle.map(func(slot): return [slot.reserved_by, slot.reservation_state])


func _play(label: String, lead_id: String, variant: String) -> void:
	_reset()
	var lead: int = events._index(lead_id)
	var witness: int = events._index("hachiware")
	var other: int = events._index("usagi" if lead_id == "chiikawa" else "chiikawa")
	var where := label + lead_id + "/" + variant + " "
	_check(_arrange(lead, witness, other), where + "a resting lead and witness on the east trail")
	var pool: Array = Variants.candidates(_event().performance).filter(func(candidate): return candidate.id != "usagi_rush" or lead_id == "usagi")
	events.variant_roll = func() -> float: return _roll(pool, variant)
	var registry: Dictionary = world.registry.records.duplicate(true)
	var battle := _battle_state()
	_check(events.try_start("V30") and events.active.get("variant") == variant, where + "starts with that ending (%s)" % events.active.get("variant"))
	if events.active.is_empty():
		return
	var performance = events.active.performance
	var lead_actor = world.agents[lead]
	var stage: Vector2 = performance.groups[3][0].spots.get(lead_actor, Vector2.INF) # the lead's walk ends on the stage point
	var nearest := INF
	var said := {}
	var creature_seen := false
	var creature_inside := true
	var clean := true
	var elapsed := 0.0
	while not events.active.is_empty() and elapsed < 16.0:
		await process_frame
		elapsed += world.get_process_delta_time()
		nearest = minf(nearest, lead_actor.global_position.distance_to(stage))
		for index in [lead, witness]:
			said[world.social_effects[index].text] = true
			var animation := String(world.agents[index].sprite.animation)
			clean = clean and not RESULT_CLIPS.any(func(name): return animation.contains(name))
		if is_instance_valid(performance.creature) and performance.creature.visible:
			creature_seen = true
			creature_inside = creature_inside and world.ZONE_INFO.battle.bounds.has_point(performance.creature.position)
		clean = clean and world.registry.records == registry and _battle_state() == battle and not world.controllers.any(func(controller): return controller.agent_activity == "debugging")
	var last: Dictionary = world.debug_overlay.village_events[-1]
	_check(last.get("event_id") == "V30" and last.get("status") == "종료", where + "completes (%s after %.1fs)" % [last, elapsed])
	_check(stage != Vector2.INF and world.ZONE_INFO.battle.bounds.has_point(stage) and stage.y < 751.0, where + "stage on the battle north strip %s" % stage)
	_check(nearest <= 12.0, where + "the lead reaches the stage (%.0f px)" % nearest)
	_check(creature_seen and creature_inside, where + "the creature shows inside the battle zone")
	_check(clean, where + "registry, battle reservations and activities untouched; no result clip")
	var lines: Array = ["앗…!", "같이 가자!"] + {"base": ["♪"], "creature_near": ["…!", "휴우…"], "usagi_rush": ["야하!", "…!"]}[variant]
	for line in lines:
		_check(said.has(line), where + "says " + line)
	await process_frame
	_check(not is_instance_valid(performance.creature) and _creatures() == 0, where + "no creature node left")
	_check(performance.tweens.is_empty(), where + "no tween left")
	_check(world.social_effects[lead].text.is_empty() and world.social_effects[witness].text.is_empty(), where + "labels cleared")
	# A chiikawa lead never draws usagi's solo rush.
	if lead_id == "chiikawa" and variant == "base":
		var drawn := {}
		for step in range(0, 100, 5):
			_reset()
			_arrange(lead, witness, other)
			events.variant_roll = func() -> float: return step / 100.0
			if events.try_start("V30"):
				drawn[events.active.variant] = true
		_check(not drawn.has("usagi_rush") and drawn.has("base") and drawn.has("creature_near"), where + "chiikawa lead draws only base/creature_near %s" % [drawn.keys()])
		events.cancel_all("fixture")


func _creatures() -> int:
	return root.find_children("EventCreature", "", true, false).size()


func _quiet(label: String) -> void:
	var lead: int = events._index("chiikawa")
	var witness: int = events._index("hachiware")
	var worker: int = events._index("usagi")
	events.variant_roll = func() -> float: return 0.0
	# A reserved battle slot (a resident hunting there) blocks the start without spending the cooldown.
	_reset()
	_arrange(lead, witness, worker)
	var slot = world.interactions.battle[0]
	_check(slot.reserve(7, "debugging"), label + "fixture reserves a battle slot")
	_check(not events.try_start("V30") and float(events.cooldowns.get("V30", 0.0)) == 0.0, label + "a reserved battle slot blocks the start")
	slot.release(7)
	# Someone about to debug blocks it too.
	world.controllers[worker].pending_activity = "debugging"
	_check(not events.try_start("V30"), label + "a pending debugging blocks the start")
	world.controllers[worker].pending_activity = ""
	_check(events.try_start("V30"), label + "a quiet battle zone starts the scene")
	# Work arriving mid-walk: the scene yields at once and the worker reaches its own slot.
	var performance = events.active.get("performance")
	for _frame in range(120):
		await process_frame
	world.cast.assign_agent_state(worker, "debugging")
	await process_frame
	await process_frame
	var last: Dictionary = world.debug_overlay.village_events[-1]
	_check(events.active.is_empty() and last.get("status") == "중단" and last.get("reason") == "zone_work", label + "new debugging work cancels with zone_work (%s)" % [last])
	await process_frame
	_check(performance != null and not is_instance_valid(performance.creature) and _creatures() == 0, label + "cancel frees the creature")
	await _arrives(worker, label + "the worker reaches its battle slot")
	world.cast.assign_agent_state(worker, "idle")
	# The lead itself called to work: it leaves the scene and reaches its slot.
	for _frame in range(60):
		await process_frame
	_reset()
	_check(_arrange(lead, witness, worker) and events.try_start("V30"), label + "scene restarts once the zone is quiet again")
	for _frame in range(120):
		await process_frame
	world.cast.assign_agent_state(lead, "debugging")
	await process_frame
	_check(events.active.is_empty(), label + "the lead's own debugging ends the scene")
	await _arrives(lead, label + "the lead reaches its battle slot")
	world.cast.assign_agent_state(lead, "idle")
	for _frame in range(60):
		await process_frame


func _arrives(index: int, label: String) -> void:
	var controller = world.controllers[index]
	var actor = world.agents[index]
	var elapsed := 0.0
	var arrived := false
	while elapsed < 20.0 and not arrived:
		await process_frame
		elapsed += world.get_process_delta_time()
		var point = controller.action_point
		arrived = point != null and world.interactions.battle.has(point) and point.reserved_by == index and actor.global_position.distance_to(point.action_position) <= 12.0
	_check(arrived, label + " (%.1fs)" % elapsed)


func _map_change() -> void:
	world.map_switcher.apply_map_comparison(false, false)
	for _frame in range(10):
		await physics_frame
	_reset()
	_arrange(events._index("chiikawa"), events._index("hachiware"), events._index("usagi"))
	_check(events.try_start("V30"), "map change fixture starts")
	var performance = events.active.get("performance")
	for _frame in range(40):
		await process_frame
	_check(performance != null and is_instance_valid(performance.creature), "the creature exists mid-scene")
	world.map_switcher.apply_map_comparison(true, false)
	await process_frame
	var last: Dictionary = world.debug_overlay.village_events[-1]
	_check(events.active.is_empty() and last.get("reason") == "map_changed", "a map change cancels the scene (%s)" % [last])
	_check(not is_instance_valid(performance.creature) and _creatures() == 0 and performance.tweens.is_empty(), "a map change leaves no creature or tween")
	world.map_switcher.apply_map_comparison(false, false)
