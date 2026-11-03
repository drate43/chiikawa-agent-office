extends SceneTree

# Performance steps of the four events test_event_performance.gd cannot stage with its generic arrangement
# (docs/EVENT_PERFORMANCE_PLAN_2026-11-01.md 7차): B and V05 on characters already asleep at a RestSpot, V17 on two
# background residents, F on usagi still walking south under its bundle sheet. Each plays on the production map and
# must show every line, keep the sleepers asleep on their reservation (B/V05) or the carrier on its route (F), and
# leave no label, offset or claimed resident behind.
const BehaviorController := preload("res://scripts/behavior_controller.gd")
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
		push_error("EVENT PERFORMANCE HELD FAIL: " + label)


func _event(id: String) -> Dictionary:
	return events.catalog.events.filter(func(item): return item.id == id)[0]


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	world = main.get_node("World")
	var isolated_prefix := "/private/tmp/event-performance-held-%d" % OS.get_process_id()
	world.map_settings_path = isolated_prefix + ".cfg"
	world.restoration_save_path = isolated_prefix + "-restoration"
	root.add_child(main)
	world.live_bridge.set_process(false)
	events = world.world_events
	world.guest_visitors.drop_in_remaining = 1e9
	world.ramen_visits.set_process(false)
	for _frame in range(30):
		await physics_frame
	await _sleep_event("B", ["hachiware"])
	await _sleep_event("V05", ["chiikawa", "hachiware"])
	await _mob_pair()
	await _carrier()
	events.cancel_all("test_end")
	main.free()
	print("EVENT PERFORMANCE HELD: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _reset_gates() -> void:
	events.cancel_all("fixture")
	events.cooldowns.clear()
	events.global_cooldown = 0.0
	events.last_event = ""
	events.daily_used.clear()
	events.last_variant.clear()
	events.attempt_remaining = 1e9


func _put(index: int, position: Vector2) -> void:
	var actor = world.agents[index]
	world.cast.stop_waiting_roam(index)
	world.controllers[index].clear_assignment()
	actor.set_sleeping(false)
	actor.route.clear()
	actor.route_index = 0
	actor.velocity = Vector2.ZERO
	actor.global_position = position


# The real idle-rest path to sleep (test_rest_sleep_hard_pull.gd): reserved RestSpot, resting without food, then
# the controller's own uninterrupted-idle threshold.
func _asleep(index: int, slot) -> bool:
	_put(index, slot.action_position)
	if not slot.reserve(index, "idle"):
		return false
	var controller = world.controllers[index]
	controller.action_point = slot
	controller.agent_activity = "idle"
	controller.behavior_state = "Resting"
	world.agents[index].task_state = "idle"
	slot.animation_state = "working"
	slot.food_visible = false
	controller.rest_idle_seconds = 0.0
	controller._process(BehaviorController.REST_SLEEP_SECONDS + 0.1)
	return world.agents[index].sleeping and controller._can_sleep()


func _wake(index: int) -> void:
	world.controllers[index].clear_assignment()
	world.agents[index].set_sleeping(false)


func _rest_slots(event: Dictionary) -> Array:
	var slots: Array = []
	for zone in event.zones:
		slots.append_array(world.interactions.get(zone, []).filter(func(slot): return slot.kind == "RestSpot" and slot.reserved_by == -1))
	return slots


func _sleep_event(id: String, cast: Array) -> void:
	var event := _event(id)
	var indices: Array = cast.map(func(character): return events._index(character))
	var slots := _rest_slots(event)
	var mob = world.ambient_villagers.actors[0]
	var started := false
	var chosen: Array = []
	for first in slots:
		for second in (slots if indices.size() > 1 else [null]):
			if second == first or (second != null and not (first.action_position.distance_to(second.action_position) <= float(event.max_distance))):
				continue
			_reset_gates()
			if event.has("phase"):
				world.day_night.set_phase(0.8)
			chosen = [first] if second == null else [first, second]
			var asleep := true
			for slot_index in range(indices.size()):
				asleep = _asleep(indices[slot_index], chosen[slot_index]) and asleep
			if asleep and event.get("mob_observer", "") == "optional":
				world.ambient_villagers.release_observer(mob)
				mob.show()
				mob.yield_target = Vector2.INF
				mob.velocity = Vector2.ZERO
				for offset in [Vector2(0, 120), Vector2(120, 0), Vector2(-120, 0), Vector2(0, -120)]:
					mob.global_position = first.action_position + offset
					if events._place_allowed(mob, event):
						break
			if asleep and events.try_start(id):
				started = true
				break
			for index in indices:
				_wake(index)
		if started:
			break
	_check(started, id + " starts on characters already asleep at a RestSpot")
	if not started:
		return
	_check(events.active.has("performance") and events.active.phase == "performance", id + " plays its steps")
	var observers: Array = events.active.observers.duplicate()
	if event.get("mob_observer", "") == "optional":
		_check(observers == [mob], id + " the nearby resident watches (%s)" % [observers])
	var seen := await _play(id)
	for step in event.performance.steps:
		if step.do == "say" and (step.who != "mob" or not observers.is_empty()):
			_check(seen.has(step.text), id + " shows '%s' (%s)" % [step.text, seen])
	for slot_index in range(indices.size()):
		var index: int = indices[slot_index]
		var actor = world.agents[index]
		_check(actor.sleeping and world.controllers[index].action_point == chosen[slot_index] and chosen[slot_index].reserved_by == index, id + " %d stays asleep on its reservation" % index)
		_check(actor.sprite.visible and actor.sprite.offset == Vector2.ZERO and world.social_effects[index].text.is_empty(), id + " %d keeps its sleeping sprite and no label" % index)
	for observer in observers:
		_check(not observer.observing and observer.get_children().filter(func(child): return child is Label and not child.is_queued_for_deletion()).is_empty(), id + " frees its resident and label")
	for index in indices:
		_wake(index)


# Runs the active event to its end; returns every line shown on a participant or resident.
func _play(id: String) -> Dictionary:
	var event := _event(id)
	var participants: Array = events.active.participants.duplicate()
	var observers: Array = events.active.observers.duplicate()
	var seen := {}
	var elapsed := 0.0
	var neutral := true
	while not events.active.is_empty() and elapsed < 20.0:
		await process_frame
		elapsed += world.get_process_delta_time()
		for participant in participants:
			seen[world.social_effects[participant.index].text] = true
			neutral = neutral and participant.actor.reaction_kind.is_empty() and participant.actor.unique_action.is_empty() and participant.actor.social_destination == Vector2.INF
		for observer in observers:
			for child in observer.get_children():
				if child is Label and not child.is_queued_for_deletion():
					seen[child.text] = true
	var last: Dictionary = world.debug_overlay.village_events[-1]
	_check(last.get("event_id") == id and last.get("status") == "종료", id + " completes (log %s)" % [last])
	_check(elapsed <= float(event.duration_seconds) + 0.1, id + " ends within its %ss cap (%.2fs)" % [event.duration_seconds, elapsed])
	_check(neutral, id + " never sets reaction, unique action or social destination")
	print("EVENT PERFORMANCE HELD %s %.2fs lines=%s" % [id, elapsed, seen.keys()])
	return seen


func _mob_pair() -> void:
	var event := _event("V17")
	var mobs: Array = world.ambient_villagers.actors.slice(0, 2)
	var bounds: Rect2 = world.ZONE_INFO.rest.bounds
	var started := false
	for x in range(int(bounds.position.x) + 24, int(bounds.end.x) - 124, 24):
		for y in range(int(bounds.position.y) + 24, int(bounds.end.y) - 24, 24):
			_reset_gates()
			for index in range(mobs.size()):
				var mob = mobs[index]
				world.ambient_villagers.release_observer(mob)
				mob.show()
				mob.yield_target = Vector2.INF
				mob.velocity = Vector2.ZERO
				mob.global_position = Vector2(x + 100 * index, y)
			if events.try_start("V17"):
				started = true
				break
		if started:
			break
	_check(started, "V17 starts with two residents on the rest ground")
	if not started:
		return
	var observers: Array = events.active.observers.duplicate()
	_check(observers.size() == 2 and events.active.participants.is_empty() and events.active.has("performance"), "V17 plays its steps on two residents and no cast")
	var groups: Array = events.active.performance.groups
	_check(groups.all(func(group): return group.all(func(step): return step.actors.size() == 1)) and groups[1][0].actors[0] == observers[1], "V17 mob2 steps address the second resident")
	var seen := await _play("V17")
	for step in event.performance.steps:
		_check(seen.has(step.text), "V17 shows '%s'" % step.text)
	for observer in observers:
		_check(not observer.observing and observer.get_children().filter(func(child): return child is Label and not child.is_queued_for_deletion()).is_empty(), "V17 frees its resident and label")


# Usagi keeps walking south under the bundle sheet; only the stopped witness reacts.
func _carrier() -> void:
	var event := _event("F")
	var carrier_index: int = events._index("usagi")
	var witness_index: int = events._index("chiikawa")
	var carrier = world.agents[carrier_index]
	var points: Array = []
	for zone in event.zones:
		var bounds: Rect2 = world.ZONE_INFO[zone].bounds
		for x in range(int(bounds.position.x) + 24, int(bounds.end.x) - 24, 32):
			for y in range(int(bounds.position.y) + 24, int(bounds.end.y) - 24, 48):
				points.append(Vector2(x, y))
	var tried := 0
	for point in points:
		_reset_gates()
		_put(carrier_index, point)
		if not events._place_allowed(carrier, event, false, true):
			continue
		carrier.assign_task("idle", PackedVector2Array([point + Vector2(0, 700)]))
		for _frame in range(3):
			await physics_frame
		if not events._motion_allowed(carrier, event.actor_motion_octants):
			continue
		var started := false
		for side in [Vector2(120, 0), Vector2(-120, 0)]:
			_put(witness_index, carrier.global_position + side)
			if events.try_start("F"):
				started = true
				break
		if not started:
			continue
		tried += 1
		_check(events.active.has("performance") and is_instance_valid(events.active.participants[0].overlay), "F plays its steps over the bundle sheet")
		var elapsed := 0.0
		var seen := {}
		while not events.active.is_empty() and elapsed < 20.0:
			await process_frame
			elapsed += world.get_process_delta_time()
			seen[world.social_effects[witness_index].text] = true
		var last: Dictionary = world.debug_overlay.village_events[-1]
		if last.status == "중단" and last.reason == "unsupported_carry_direction":
			print("EVENT PERFORMANCE HELD F retry after a sideways navigation step at %s (%.2fs, velocity %s, route %s/%d)" % [point, elapsed, carrier.velocity, carrier.route_index, carrier.route.size()])
			continue # the guard working: navigation turned aside, so stage it elsewhere
		_check(last.event_id == "F" and last.status == "종료", "F completes (log %s)" % [last])
		_check(elapsed <= float(event.duration_seconds) + 0.1, "F ends within its cap (%.2fs)" % elapsed)
		for step in event.performance.steps:
			if step.do == "say":
				_check(seen.has(step.text), "F witness shows '%s'" % step.text)
		_check(not carrier.route.is_empty() and carrier.sprite.visible and carrier.get_children().filter(func(child): return child is AnimatedSprite2D and child != carrier.sprite and not child.is_queued_for_deletion()).is_empty(), "F carrier keeps walking with its own sprite after the sheet")
		_check(world.social_effects[witness_index].text.is_empty() and world.cast.waiting_roam.has(witness_index), "F witness label cleared and back to roaming")
		print("EVENT PERFORMANCE HELD F %.2fs after %d starts at %s lines=%s" % [elapsed, tried, point, seen.keys()])
		return
	_check(false, "F never completed on usagi walking south (%d starts)" % tried)
