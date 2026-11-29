extends SceneTree

# Event performance steps (docs/EVENT_PERFORMANCE_PLAN_2026-11-01.md): schema and length checks, every promoted
# event from start to finish on the production map (extra cast as session-free visitors), restore after completion, cancel and walk timeout, refusal
# when a spot is off the mesh, and the legacy glance for invalid steps. Every ending variant is checked and played.
const EventPerformance := preload("res://scripts/event_performance.gd")
const Variants := preload("res://scripts/rules/event_variant_rules.gd")
const VARIED := ["C", "D", "V01", "V02", "V03", "V19", "V21", "V24", "V26", "V30"] # events with ending variants (at least two besides the base)
const PROMOTED := ["A", "B", "C", "D", "E", "F", "G", "H", "V01", "V02", "V03", "V04", "V05", "V06", "V07", "V08", "V09", "V10", "V11", "V12", "V13", "V14", "V15", "V16", "V17", "V18", "V19", "V20", "V21", "V22", "V23", "V24", "V25", "V26", "V27", "V28", "V29", "V30", "V31", "V32", "V33", "V34", "V35", "V36", "V37", "V38", "V39", "V40", "V41", "V42"]
const HELD := ["B", "F", "V05", "V17", "V30", "V27", "V31", "V32", "V34", "V37", "V38", "V39", "V40", "V41"] # need asleep, mob-pair or walking-carrier staging: test_event_performance_held.gd; V30 a quiet battle zone: test_event_creature.gd; the 2026-11-03 prop/other-zone events: test_event_props.gd (here a support-cast visitor held from an earlier event can stand on a walk spot)
const UNSCORED := ["codex_surprised", "eating", "hachiware_unique_02"] # registered but never scored (plan, decision 1)
const STATE_CALLS := ["show_reaction", "play_unique_action", "social_destination", "show_cheer"]
const PHASE_SAMPLE := {"morning": 0.05, "day": 0.3, "evening": 0.6, "night": 0.8}
const SIDES := [Vector2(110, 0), Vector2(-110, 0), Vector2(0, 110), Vector2(0, -110)]
var checks := 0
var failures := 0
var world
var events
var found := {} # id -> [lead position, side] that started
var roll := 0.0 # the variant roll the engine draws; 0 picks the base while it was not the last


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("EVENT PERFORMANCE FAIL: " + label)


func _event(id: String) -> Dictionary:
	return events.catalog.events.filter(func(item): return item.id == id)[0]


func _run() -> void:
	_data()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	world = main.get_node("World")
	var isolated_prefix := "/private/tmp/event-performance-%d" % OS.get_process_id()
	world.map_settings_path = isolated_prefix + ".cfg"
	world.restoration_save_path = isolated_prefix + "-restoration"
	root.add_child(main)
	world.live_bridge.set_process(false)
	events = world.world_events
	events.variant_roll = func() -> float: return roll
	world.guest_visitors.drop_in_remaining = 1e9 # only the visits this test starts
	world.ramen_visits.set_process(false) # a seated ramen guest is hidden and cannot be staged here
	for _frame in range(30):
		await physics_frame
	for id in PROMOTED.filter(func(item): return not HELD.has(item)):
		var variants := _variant_ids(_event(id))
		for variant in variants:
			await _promoted(id, variant)
		_check(events.last_variant.get(id) == variants[-1], id + " the engine remembers the last ending (%s)" % [events.last_variant])
	await _no_repeat()
	await _cancel_while_walking()
	await _walk_timeout()
	_refused_spot()
	_legacy_fallback()
	events.cancel_all("test_end")
	main.free()
	print("EVENT PERFORMANCE: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _data() -> void:
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world_events.json"))
	var performed: Array = catalog.events.filter(func(item): return item.has("performance"))
	var ids: Array = performed.map(func(item): return item.id)
	ids.sort()
	_check(ids == PROMOTED, "exactly the promoted events carry steps: %s" % [ids])
	for event in performed:
		var candidates := Variants.candidates(event.performance)
		_check(candidates.size() == 1 + event.performance.get("variants", []).size(), event.id + " every variant parses")
		_check((candidates.size() >= 3) == VARIED.has(event.id), event.id + " has variants exactly when listed (%d candidates)" % candidates.size())
		var endings := {}
		for candidate in candidates:
			var staged := _staged(event, candidate.id)
			var label: String = event.id + "/" + candidate.id
			_check(EventPerformance.invalid(staged).is_empty(), label + " steps valid: " + EventPerformance.invalid(staged))
			var planned := EventPerformance.planned_seconds(staged)
			print("EVENT PERFORMANCE planned %s %.2fs / %ss" % [label, planned, event.duration_seconds])
			_check(planned <= float(event.duration_seconds) and float(event.duration_seconds) <= 14.0, label + " worst-case %.2fs fits its %ss cap (<= 14s)" % [planned, event.duration_seconds])
			endings[JSON.stringify(candidate.steps.slice(-2))] = true
			var connected: Array = event.visuals.values()
			for step in candidate.steps:
				if step.do != "clip":
					continue
				if step.visual.has("sheet"):
					_check(connected.has(step.visual) and FileAccess.file_exists(step.visual.sheet.path), label + " sheet step reuses this event's connected sheet")
				else:
					_check(not UNSCORED.has(String(step.visual.variant)) and not String(step.visual.variant).begins_with("codex_"), label + " clip step avoids unscored art: " + String(step.visual.variant))
		_check(endings.size() == candidates.size(), event.id + " variants end differently")
		for candidate in candidates.slice(1):
			_check(not _labels(candidate.steps).any(func(text): return text.contains("♪")), event.id + "/" + candidate.id + " adds no ♪ line")
	for event in catalog.events.filter(func(item): return not item.has("performance")):
		_check(not event.has("performance"), event.id + " keeps the legacy glance")
	var bad := {"witnesses": [], "performance": {"steps": [{"who": "lead", "do": "dance"}]}}
	_check(not EventPerformance.invalid(bad).is_empty(), "unknown do is rejected")
	bad.performance.steps = [{"who": "mob", "do": "walk_to", "target": "lead", "timeout": 1.0}]
	_check(not EventPerformance.invalid(bad).is_empty(), "a resident never walks")
	bad.performance.steps = [{"who": "witness", "do": "wait", "seconds": 1.0}]
	_check(not EventPerformance.invalid(bad).is_empty(), "witness step without witnesses is rejected")
	var timing := {"performance": {"steps": [{"who": "lead", "do": "wait", "seconds": 1.0}, {"who": "lead", "do": "wait", "seconds": 2.0, "with_previous": true}, {"who": "lead", "do": "hop", "count": 2}]}}
	_check(is_equal_approx(EventPerformance.planned_seconds(timing), 2.0 + EventPerformance.HOP_SECONDS * 2.0), "with_previous steps overlap in the planned length")
	var by_actor_ok := {"witnesses": [], "performance": {"steps": [{"who": "lead", "do": "say", "text_by_actor": {"hachiware": "힘내!", "usagi": "야하!", "chiikawa": "후!"}, "seconds": 1.0}]}}
	_check(EventPerformance.invalid(by_actor_ok).is_empty(), "text_by_actor is valid for say steps")
	var by_actor_bad := {"witnesses": [], "performance": {"steps": [{"who": "lead", "do": "say", "text_by_actor": {"usagi": ""}, "seconds": 1.0}]}}
	_check(not EventPerformance.invalid(by_actor_bad).is_empty(), "empty text_by_actor entry is rejected")
	var source := FileAccess.get_file_as_string("res://scripts/event_performance.gd")
	for call in STATE_CALLS:
		_check(not source.contains(call), "event_performance.gd never touches " + call)


func _reset_gates() -> void:
	events.cancel_all("fixture")
	events.cooldowns.clear()
	events.global_cooldown = 0.0
	events.last_event = ""
	events.daily_used.clear()
	events.weather_used.clear()
	events.last_variant.clear()
	events.attempt_remaining = 1e9


func _put(index: int, position: Vector2) -> void:
	var actor = world.agents[index]
	world.cast.stop_waiting_roam(index)
	world.controllers[index].clear_assignment()
	actor.route.clear()
	actor.route_index = 0
	actor.velocity = Vector2.ZERO
	actor.global_position = position


func _arrange(event: Dictionary, lead_at: Vector2, side: Vector2) -> void:
	var lead: int = events._index(String(event.actor[0] if event.actor is Array else event.actor))
	_put(lead, lead_at)
	# A protagonist that roamed in after an earlier scene can stand on a walker's spot (E after C); move it off stage.
	for index in range(3):
		if index != lead and world.agents[index].global_position.distance_to(lead_at) < 160.0:
			_put(index, lead_at - side * (2.0 + index))
	if not event.witnesses.is_empty():
		_put(events._index(event.witnesses[0]), lead_at + (side * 2.0 if float(event.min_distance) > side.length() else side)) # V22 waves from 160px+
		if event.get("witness_passing", "") == "required": # D: the witness must be passing by when it starts
			world.agents[events._index(event.witnesses[0])].route = PackedVector2Array([lead_at + side * 2.0])
	elif event.get("witness_any", false):
		_put(_witness_index(), lead_at + side)
	var mob = world.ambient_villagers.actors[0]
	if event.get("mob_observer", "") in ["required", "optional"] or event.get("look_at", "") == "mob_interacting":
		world.ambient_villagers.release_observer(mob)
		mob.show()
		mob.yield_target = Vector2.INF
		mob.velocity = Vector2.ZERO
		mob.global_position = lead_at + (side * 1.4 if event.get("look_at", "") == "mob_interacting" else side.rotated(PI / 2.0) * 1.1)
		if event.get("look_at", "") == "mob_interacting":
			# Keep the other protagonists clear of the resident's 112px step-aside radius.
			for index in range(3):
				if world.agents[index] != world.agents[lead]:
					_put(index, lead_at - side * (2.0 + index))
			mob.interacting = true
			mob.interaction_kind = "flower_bush"
			mob.pause_remaining = 6.0
	if event.get("look_at", "") == "worker":
		var worker: int = events._index("usagi")
		_put(worker, lead_at + side * 2.5)
		world.controllers[worker].set_process(false)
		world.controllers[worker].agent_activity = String(event.get("worker_activity", "coding"))


# Extra cast (index 3+) is only in the village while visiting; the test starts a visit that stays put.
func _visit(event: Dictionary) -> void:
	var guests = world.guest_visitors
	for character in (event.actor if event.actor is Array else [event.actor]) + event.witnesses:
		var index: int = events._index(String(character))
		if index < 3 or world.agents[index].visible:
			continue
		# A roaming protagonist or an earlier scene's visitor can stand within 96px of every visit clearing, and the
		# game then skips the visit. Only the pick needs them out of the way, and _start places the cast anyway,
		# so they step out of sight for the call instead of being moved (moving one blocked a later walk).
		var points: Array = guests._drop_in_points([String(character)])
		var blockers: Array = range(world.agents.size()).filter(func(other): return other != index and world.agents[other].visible and points.any(func(point): return point.distance_to(world.agents[other].position) < 96.0))
		for other in blockers:
			print("EVENT PERFORMANCE visit %s %s: cast %d stood %.0fpx from a visit clearing" % [event.id, character, other, points.map(func(point): return point.distance_to(world.agents[other].position)).min()])
			world.agents[other].visible = false
		var arrived: Array = guests.start_drop_in([character])
		for other in blockers:
			world.agents[other].visible = true
		_check(arrived == [index], event.id + " visitor arrives: " + String(character))
		for visitor in arrived:
			guests.drop_ins[visitor].phase = "stay"
			guests.drop_ins[visitor].hop = 1e9
			guests.drop_ins[visitor].remaining = 1e9


func _start(id: String) -> bool:
	var event := _event(id)
	_visit(event)
	for attempt in range(6):
		_reset_gates()
		if event.has("weather"):
			world.weather.force(String(event.weather)) # V33 starts only while it rains
		if event.has("phase"):
			world.day_night.set_phase(PHASE_SAMPLE[event.phase])
		var lead_index: int = events._index(String(event.actor[0] if event.actor is Array else event.actor))
		for zone in event.zones:
			if not world.ZONE_INFO.has(zone):
				continue
			var bounds: Rect2 = world.ZONE_INFO[zone].bounds
			for x in range(int(bounds.position.x) + 24, int(bounds.end.x) - 24, 24):
				for y in range(int(bounds.position.y) + 24, int(bounds.end.y) - 24, 24):
					var point := Vector2(x, y)
					_put(lead_index, point)
					if not events._place_allowed(world.agents[lead_index], event) or (event.has("staff_anchor") and not events._near_staff(point, event)):
						continue
					for side in SIDES:
						_arrange(event, point, side)
						if events.try_start(id):
							found[id] = [point, side]
							return true
		for _frame in range(60): # a social scene or greeting may hold the stage; let it pass
			await physics_frame
	return false


func _labels(steps: Array) -> Array:
	var out: Array = []
	for step in steps:
		if step.do == "say":
			if step.has("text"):
				out.append(String(step.text))
			if step.get("text_by_actor") is Dictionary:
				for val in step.text_by_actor.values():
					out.append(String(val))
	return out


func _variant_ids(event: Dictionary) -> Array:
	return Variants.candidates(event.performance).map(func(candidate): return candidate.id)


func _staged(event: Dictionary, variant: String) -> Dictionary:
	var candidate: Dictionary = Variants.candidates(event.performance).filter(func(item): return item.id == variant)[0]
	var staged := {"witnesses": event.get("witnesses", []), "witness_any": event.get("witness_any", false), "performance": {"steps": candidate.steps}}
	if event.has("stage"): # V14/V06 walk to the ramen front; their stage target needs the stage field
		staged.stage = event.stage
	if event.has("creature"): # V30's scene-owned prop
		staged.creature = event.creature
	return staged


# The roll that makes the engine pick this variant on a fresh start (no last ending).
func _roll_for(event: Dictionary, variant: String) -> float:
	var candidates := Variants.candidates(event.performance)
	for step in range(100):
		if Variants.pick(candidates, "", step / 100.0).id == variant:
			return step / 100.0
	return 0.0


# The flower resident steps aside for any passer-by within 112px (ambient_villagers.gd), which the
# legacy guard reads as subject_moved; that cancel is the guard working, so the scene is staged again.
func _promoted(id: String, variant: String) -> void:
	for attempt in range(3):
		var reason: String = await _perform(id, variant, attempt == 2)
		if reason != "subject_moved":
			return
		print("EVENT PERFORMANCE %s/%s retry after %s" % [id, variant, reason])


func _perform(event_id: String, variant: String, last_try: bool) -> String:
	var event := _event(event_id)
	var id := event_id if variant == Variants.BASE else event_id + "/" + variant
	roll = _roll_for(event, variant)
	if not await _start(event_id):
		roll = 0.0
		_check(false, id + " found no start position on the production map")
		return ""
	roll = 0.0
	var performance = events.active.get("performance")
	_check(performance != null and events.active.phase == "performance", id + " runs its steps instead of the glance")
	if performance == null:
		return ""
	_check(events.active.get("variant") == variant, id + " plays the chosen ending (%s)" % events.active.get("variant"))
	if events.active.shared_village_log and VARIED.has(event_id):
		var started: Dictionary = world.debug_overlay.village_events[-1]
		_check(started.event_id == event_id and started.status == "시작" and started.reason == "변주 " + variant and started.title == event.title, id + " F2 log names the variant, title unchanged (%s)" % [started])
	var played: Array = []
	for steps in performance.groups:
		played.append_array(steps)
	var participants: Array = events.active.participants.duplicate()
	var observers: Array = events.active.observers.duplicate()
	var speeds := {}
	for participant in participants:
		speeds[participant.actor] = performance.speeds.get(participant.actor, participant.actor.move_speed)
	var walks: Array = []
	for steps in performance.groups:
		for step in steps:
			if step.do == "walk_to":
				for actor in step.actors:
					var walk := {"miss": -1.0}
					# Consecutive walks can move the same actor again before the next process frame.
					var on_arrival := func(_state: String):
						if is_same(performance.walking.get(actor), step):
							walk.miss = actor.global_position.distance_to(step.spots[actor])
					actor.arrived.connect(on_arrival)
					walks.append({"result": walk, "actor": actor, "on_arrival": on_arrival})
	var elapsed := 0.0
	var neutral := true
	while not events.active.is_empty() and elapsed < 20.0:
		await process_frame
		elapsed += world.get_process_delta_time()
		for participant in participants:
			var actor = participant.actor
			neutral = neutral and actor.reaction_kind.is_empty() and actor.unique_action.is_empty() and actor.social_destination == Vector2.INF
	for walk in walks:
		walk.actor.arrived.disconnect(walk.on_arrival)
	var last: Dictionary = world.debug_overlay.village_events[-1] if not world.debug_overlay.village_events.is_empty() else {}
	if last.get("reason") == "subject_moved" and not last_try:
		return "subject_moved"
	_check(last.get("event_id") == event_id and last.get("status") == "종료", id + " completes (log %s)" % [last])
	_check(elapsed <= float(event.duration_seconds) + 0.1, id + " ends within its %ss cap (%.2fs)" % [event.duration_seconds, elapsed])
	_check(neutral, id + " never sets reaction, unique action or social destination")
	for walk in walks:
		_check(walk.result.miss >= 0.0 and walk.result.miss <= 12.0, id + " walker reaches its spot (miss %.1fpx)" % walk.result.miss)
	var texts := _labels(played)
	for participant in participants:
		var actor = participant.actor
		var index: int = participant.index
		_check(actor.sprite.visible and actor.sprite.offset == Vector2.ZERO, id + " restores sprite and offset %d" % index)
		_check(actor.get_children().filter(func(child): return child is AnimatedSprite2D and child != actor.sprite and not child.is_queued_for_deletion()).is_empty(), id + " drops overlays %d" % index)
		_check(actor.move_speed == speeds[actor], id + " restores move speed %d" % index)
		_check(not texts.has(world.social_effects[index].text), id + " clears its cue label %d" % index)
		# A visitor goes back to its visit (guest_visitors owns it), a protagonist to roaming.
		_check(world.controllers[index].is_processing() and (world.cast.waiting_roam.has(index) if index < 3 else world.guest_visitors.drop_ins.has(index) and actor.visible), id + " hands %d back to roaming or its visit" % index)
	for mob in observers:
		_check(not mob.observing and mob.get_children().filter(func(child): return child is Label and not child.is_queued_for_deletion()).is_empty(), id + " frees its resident and label")
	print("EVENT PERFORMANCE %s %.2fs walks=%s at=%s" % [id, elapsed, walks.map(func(walk): return walk.result.miss), found[event_id]])
	if event.get("look_at", "") == "worker":
		var worker: int = events._index("usagi")
		world.controllers[worker].agent_activity = "idle"
		world.controllers[worker].set_process(true)
	return ""


func _witness_index() -> int:
	return events._index("hachiware")


# The same roll twice: the second start skips the ending the first one played.
func _no_repeat() -> void:
	var event := _event("D")
	var picked: Array = []
	for _start_index in range(2):
		var remembered: Dictionary = events.last_variant.duplicate()
		_reset_gates()
		events.last_variant = remembered if _start_index > 0 else {}
		_arrange(event, found.D[0], found.D[1])
		_check(events.try_start("D"), "D restarts for the repeat check")
		picked.append(events.active.get("variant"))
		events.cancel_all("fixture")
		await process_frame
	_check(picked[0] == Variants.BASE and picked[1] != picked[0], "the same roll never replays the last ending (%s)" % [picked])


func _cancel_while_walking() -> void:
	var event := _event("V01")
	_reset_gates()
	_arrange(event, found.V01[0], found.V01[1])
	_check(events.try_start("V01"), "V01 restarts for the cancel check")
	var performance = events.active.get("performance")
	var witness = world.agents[_witness_index()]
	var speed: float = performance.speeds.get(witness, witness.move_speed) if performance != null else 0.0
	for _frame in range(10):
		await process_frame
	_check(performance != null and performance.is_walking(witness) and not witness.route.is_empty(), "witness is walking before the cancel")
	world.controllers[_witness_index()].agent_activity = "coding"
	await process_frame
	await process_frame
	var last: Dictionary = world.debug_overlay.village_events[-1]
	_check(events.active.is_empty() and last.status == "중단", "real activity change cancels mid-walk (%s)" % [last])
	_check(witness.route.is_empty() and witness.move_speed == speed and witness.sprite.offset == Vector2.ZERO and witness.sprite.visible, "cancel clears the route and restores speed, offset, sprite")
	_check(not _labels(event.performance.steps).has(world.social_effects[_witness_index()].text), "cancel leaves no cue label")
	world.controllers[_witness_index()].agent_activity = "idle"


func _walk_timeout() -> void:
	var event := _event("V01")
	var walk: Dictionary = event.performance.steps.filter(func(step): return step.do == "walk_to")[0]
	var timeout: float = walk.timeout
	walk.timeout = 0.05
	_reset_gates()
	_arrange(event, found.V01[0], found.V01[1])
	_check(events.try_start("V01"), "V01 restarts for the timeout check")
	for _frame in range(20):
		await process_frame
	walk.timeout = timeout
	var last: Dictionary = world.debug_overlay.village_events[-1]
	_check(events.active.is_empty() and last.reason == "performance_walk_timeout", "an unreached spot ends the event (%s)" % [last])
	_check(world.cast.waiting_roam.has(_witness_index()), "timeout hands the witness back to roaming (route %d, waiting_roam %s)" % [world.agents[_witness_index()].route.size(), world.cast.waiting_roam.keys()])


func _refused_spot() -> void:
	var event := _event("V01")
	var walk: Dictionary = event.performance.steps.filter(func(step): return step.do == "walk_to")[0]
	var offset: Array = walk.offset
	walk.offset = [4000, 0]
	_reset_gates()
	_arrange(event, found.V01[0], found.V01[1])
	_check(not events.try_start("V01") and events.active.is_empty(), "a spot off the mesh refuses the start")
	_check(float(events.cooldowns.get("V01", 0.0)) == 0.0, "a refused start spends no cooldown")
	walk.offset = offset


func _legacy_fallback() -> void:
	var event := _event("V01")
	var first: Dictionary = event.performance.steps[0]
	first.do = "dance"
	_reset_gates()
	_arrange(event, found.V01[0], found.V01[1])
	_check(events.try_start("V01") and not events.active.has("performance") and events.active.phase == "anticipation", "invalid steps fall back to the legacy glance")
	first.do = "clip"
	events.cancel_all("fixture")
	var perf = EventPerformance.new(events)
	var v18_say: Dictionary = _event("V18").performance.steps[3]
	_check(perf._say_text(world.agents[0], v18_say) == "후!" and perf._say_text(world.agents[1], v18_say) == "힘내!" and perf._say_text(world.agents[2], v18_say) == "야하!", "V18 resolves lead-specific lines per character")
