extends SceneTree

# Session-free drop-ins: an absent extra cast agent walks in, joins world events only while it is
# here, waits out a scene before leaving, yields to a real session and leaves no registry trace.
var failures := 0
var world


func _initialize() -> void:
	call_deferred("_run")


func _check(value: bool, label: String) -> void:
	if not value:
		failures += 1
		push_error("GUEST DROP IN FAIL: " + label)


# Events whose lead and (when listed) one witness are on screen now.
func _castable() -> Array:
	var visible := {}
	for actor in world.agents:
		if actor.visible:
			visible[String(actor.behavior_profile.character_id)] = true
	var ids: Array = []
	for event in world.world_events.catalog.events:
		var leads: Array = event.actor if event.actor is Array else [event.actor]
		var lead_ok: bool = leads.has("mob") or leads.any(func(character): return visible.has(character))
		var witnesses: Array = event.get("witnesses", [])
		if lead_ok and (witnesses.is_empty() or witnesses.any(func(character): return visible.has(character))):
			ids.append(event.id)
	return ids


func _frames(count: int, until: Callable = func(): return false) -> void:
	for _frame in range(count):
		await process_frame
		if until.call():
			return


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	world = main.get_node("World")
	var isolated_prefix := "/private/tmp/guest-drop-in-%d" % OS.get_process_id()
	world.map_settings_path = isolated_prefix + ".cfg"
	world.restoration_save_path = isolated_prefix + "-restoration"
	root.add_child(main)
	world.live_bridge.set_process(false)
	await _frames(6)
	var guests = world.guest_visitors
	var events = world.world_events
	guests.drop_in_remaining = 1.0e9
	events.attempt_remaining = 1.0e9
	world.ramen_visits.set_process(false) # a seated ramen guest is hidden and would change _castable()
	var records: Dictionary = world.registry.records.duplicate(true)
	_check(world.live_mode == 0 and guests.drop_ins.is_empty(), "Live 0 starts without visitors")
	var before := _castable()
	print("DROP IN castable before=%d %s" % [before.size(), before])
	# A pair the catalog pairs (shisa + kurimanju: E, V25) arrives together.
	var pair: Array = guests.start_drop_in(["shisa", "kurimanju"])
	_check(pair.size() == 2, "pair arrives: " + str(pair))
	if pair.size() != 2:
		quit(1)
		return
	for index in pair:
		_check(world.agents[index].visible and world.actor_keys[index].is_empty() and guests.drop_ins.has(index), "visitor %d is present without a session" % index)
	var after := _castable()
	print("DROP IN castable with shisa+kurimanju=%d %s" % [after.size(), after])
	_check(after.size() > before.size() and after.has("E") and after.has("V25") and after.has("V14"), "visitors make their events castable")
	_check(guests.start_drop_in(["shisa"]).is_empty(), "a present visitor is not started twice")
	await _frames(60 * 60, func(): return pair.all(func(index): return guests.drop_ins[index].phase == "stay"))
	_check(pair.all(func(index): return guests.drop_ins[index].phase == "stay"), "both visitors reach their clearing")
	# Hops are paused so the test sees the visitors standing still for the event checks.
	for index in pair:
		guests.drop_ins[index].hop = 1.0e9
		guests.drop_ins[index].remaining = 1.0e9
	await _frames(30)
	var started := ""
	for id in ["V25", "E", "V14", "V08", "V07"]:
		var event: Dictionary = events.catalog.events.filter(func(item): return item.id == id)[0]
		if event.has("phase"):
			world.day_night.set_phase({"morning": 0.05, "day": 0.3, "evening": 0.6, "night": 0.8}[event.phase])
		events.global_cooldown = 0.0
		events.last_event = ""
		events.cooldowns.clear()
		if events.try_start(id):
			started = id
			break
	print("DROP IN started=%s eligible=%s" % [started, pair.map(func(index): return events._eligible(index))])
	_check(not started.is_empty(), "a visitor-led event starts")
	if not started.is_empty():
		var lead: int = events.active.participants[0].index
		_check(pair.has(lead), "the event is led by a visitor")
		# Stay time runs out mid-scene: the visitor waits for the scene instead of walking off.
		guests.drop_ins[lead].remaining = 0.0
		await _frames(10)
		_check(not events.active.is_empty() and guests.drop_ins[lead].phase == "stay" and world.agents[lead].visible, "visit holds while the event owns the visitor")
		await _frames(60 * 15, func(): return events.active.is_empty())
		_check(events.active.is_empty(), "event finishes")
		await _frames(5)
		_check(guests.drop_ins.get(lead, {}).get("phase", "") == "leave" or not guests.drop_ins.has(lead), "visitor leaves after the scene")
	for index in pair:
		if guests.drop_ins.has(index):
			guests.drop_ins[index].remaining = 0.0
	await _frames(60 * 70, func(): return guests.drop_ins.is_empty())
	_check(guests.drop_ins.is_empty() and pair.all(func(index): return not world.agents[index].visible), "visitors walk out and hide")
	_check(_castable() == before, "their events are no longer castable after they leave")
	# A real session taking the slot keeps the actor and drops only the visit.
	var momonga: int = guests.start_drop_in(["momonga"])[0]
	world.live_sessions["test:drop_in"] = momonga
	world.actor_keys[momonga] = "test:drop_in"
	guests.tick_drop_ins(0.016)
	_check(not guests.drop_ins.has(momonga) and world.agents[momonga].visible, "a session keeps the visitor's actor")
	world.live_sessions.erase("test:drop_in")
	world.actor_keys[momonga] = ""
	world.cast.set_actor_presence(momonga, false)
	_check(guests.start_drop_in(["momonga"]).size() == 1, "slot is free again after the session")
	# Map change ends the visit at once.
	guests.drop_ins[momonga].expanded_map = not world.expanded_map
	guests.tick_drop_ins(0.016)
	_check(guests.drop_ins.is_empty() and not world.agents[momonga].visible, "map change sends the visitor away")
	# The timer picks visitors by itself and never a fixed protagonist.
	guests.drop_in_remaining = 0.0
	guests.tick_drop_ins(0.016)
	_check(not guests.drop_ins.is_empty() and guests.drop_ins.keys().all(func(index): return index >= 3), "timer starts a drop-in of extra cast: " + str(guests.drop_ins.keys()))
	for index in guests.drop_ins.keys():
		guests.end_drop_in(index)
	_check(world.registry.records == records, "drop-ins write no registry record")
	if failures == 0:
		print("GUEST DROP IN PASS")
	quit(1 if failures > 0 else 0)
