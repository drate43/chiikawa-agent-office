extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
const STEP := 0.25
const TARGET_SECONDS := 1800.0
var failures := 0


class EventTrace extends "res://scripts/idle_game/idle_world_events.gd":
	var starts: Array[Dictionary] = []

	func start(id: String, residents: Array, context: Dictionary, now: float, observed: bool = true,
			variant_id: String = "base") -> Dictionary:
		var result := super.start(id, residents, context, now, observed, variant_id)
		starts.append({"time": now, "id": id, "status": result.status, "reason": result.get("reason", ""),
			"event_id": result.get("event", {}).get("event_id", ""),
			"cast": result.get("event", {}).get("resident_ids", [])})
		return result


class VillageTrace extends "res://scripts/idle_game/idle_village.gd":
	const EventRules := preload("res://scripts/rules/idle_world_event_rules.gd")
	var scans: Array[Dictionary] = []
	var outcomes: Array[Dictionary] = []
	var observed_events := {}
	var opportunity := {}
	var _projections := {}
	var _scanning := false

	func _world_event_projection(event_id: String = "", delta: float = 0.0) -> Dictionary:
		var result := super._world_event_projection(event_id, delta)
		if _scanning and not event_id.is_empty():
			_projections[event_id] = result
		return result

	func _tick_world_events(delta: float) -> void:
		var previous_attempt := world_event_next_attempt
		_scanning = world_events.snapshot().is_empty()
		_projections.clear()
		# start() consumes usage and cooldown. Assess the exact projected scene against
		# the state before this attempt so scanning does not miscount the selected row.
		var before: Dictionary = world_events.save_snapshot(game_seconds) if _scanning and game_seconds >= previous_attempt 			and game_seconds >= ambient_next_start else {}
		super._tick_world_events(delta)
		_scanning = false
		if previous_attempt == world_event_next_attempt:
			return
		var considered := []
		var caps: Dictionary = world_event_adapter.capabilities()
		var definitions := {}
		for event in world_event_catalog.events:
			definitions[event.id] = event
		for event_id: String in _projections:
			var event: Dictionary = definitions[event_id]
			var projection: Dictionary = _projections[event_id]
			var context: Dictionary = projection.context.duplicate(true)
			var usage: Dictionary = context.get("used", {}).duplicate()
			usage.merge(before.get("used", {}), true)
			context.used = usage
			var assessment := EventRules.assess(event, projection.residents, context, caps)
			var gate := ""
			if assessment.status == "eligible":
				if float(before.get("cooldowns", {}).get(event.id, 0.0)) > 0.0:
					gate = "cooldown"
				elif float(before.get("start_remaining", 0.0)) > 0.0:
					gate = "global_cooldown"
			considered.append({"id": event.id, "status": assessment.status, "reason": assessment.get("reason", ""),
				"runtime_gate": gate, "cast": assessment.get("resident_ids", [])})
			for resident: Dictionary in projection.residents:
				var id: String = resident.id
				if not opportunity.has(id):
					continue
				var leads: Array = event.actor if event.actor is Array else [event.actor]
				var is_lead := leads.has(id)
				var is_witness: bool = event.get("witnesses", []).has(id) or event.get("witness_any", false)
				if not is_lead and not is_witness:
					continue
				var counts: Dictionary = opportunity[id]
				counts.scanned += 1
				if assessment.get("resident_ids", []).has(id):
					counts.admitted += 1
					_count(counts.admitted_events, event.id)
					if gate.is_empty():
						counts.startable += 1
					else:
						_count(counts.excluded, gate)
				else:
					var reason: String = assessment.reason if assessment.status != "eligible" else "another_cast_bound"
					if reason == "participants_unavailable":
						if not resident.available:
							reason = "resident_unavailable"
						elif not (is_lead and EventRules._resident_open(resident, event, true) 							or is_witness and EventRules._resident_open(resident, event, false)):
							reason = "resident_placement_or_behavior"
						else:
							reason = "other_cast_or_distance"
					_count(counts.excluded, reason.get_slice(":", 0))
		scans.append({"time": game_seconds, "considered": considered, "selected": world_events.snapshot().get("id", "")})

	func _settle_world_event(result: Dictionary) -> void:
		super._settle_world_event(result)
		if result.get("status", "") in ["completed", "cancelled"]:
			outcomes.append({"time": game_seconds, "id": result.event.id, "event_id": result.event.event_id,
				"cast": result.event.resident_ids, "status": result.status, "reason": result.get("reason", "")})
			if result.status == "completed":
				_find_journal_entry(String(result.event.event_id))

	func _tick_life_events(delta: float) -> void:
		var initial: Dictionary = life_events.snapshot()
		super._tick_life_events(delta)
		if not initial.is_empty() and life_events.snapshot().is_empty():
			_find_journal_entry(String(initial.event_id))

	func _find_journal_entry(event_id: String) -> void:
		# Accelerated activity shares real-time seconds with other diary entries.
		# Match IDs over the retained diary, even if a tied timestamp moved the row.
		for entry: Dictionary in journal.snapshot().entries:
			if entry.event_id == event_id and entry.status == "completed" and String(entry.action).begins_with("ambient_"):
				observed_events[event_id] = {"id": String(entry.action).trim_prefix("ambient_"),
					"cast": entry.resident_ids, "time": game_seconds}
				break

	func _count(counts: Dictionary, name: String) -> void:
		counts[name] = int(counts.get(name, 0)) + 1


func _initialize() -> void:
	call_deferred("_run")


func _sample(village: Node, rows: Dictionary, prior_positions: Dictionary) -> void:
	var projected: Dictionary = village._world_event_projection()
	for index in village.resident_states.size():
		var state: Dictionary = village.resident_states[index]
		var actor: Node2D = village.resident_nodes[index]
		var fact: Dictionary = projected.residents[index]
		var row: Dictionary = rows[state.id]
		var key := "%s/%s" % [state.phase, state.action]
		village._count(row.routine, key)
		if fact.available:
			row.available_seconds += 1
			village._count(row.available_routine, key)
		else:
			var reason := "hidden:" if not fact.visible else "phase_or_action:"
			if fact.ai_busy:
				reason = "actual_ai:"
			elif village.pair_session.get("indices", []).has(index):
				reason = "paired:"
			village._count(row.unavailable, reason + key)
		var prior: Vector2 = prior_positions.get(state.id, actor.position)
		if state.phase == "travel" and prior.distance_to(actor.position) < 1.0:
			row.stalled_travel_seconds += 1
			var waypoints: PackedVector2Array = state.route
			var route_index: int = state.route_index
			if route_index < waypoints.size():
				var target := waypoints[route_index]
				var foot: Vector2 = actor.position + actor.walking_lane_offset
				var next := foot.move_toward(target + actor.walking_lane_offset, 10.0)
				var blocker: int = village._land_step_blocker(index, foot, next)
				if blocker >= 0:
					village._count(row.stall_blockers, String(village.resident_states[blocker].id))
			row.stall_seconds += 1
			if row.stall_seconds > row.longest_stall_seconds:
				row.longest_stall_seconds = row.stall_seconds
				row.longest_stall_point = [actor.position.x, actor.position.y]
				row.longest_stall_action = state.action
		else:
			row.stall_seconds = 0
		prior_positions[state.id] = actor.position



func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("IDLE CAST OPPORTUNITY FAIL: " + message)


func _check_preview_selection(block_kani: bool) -> void:
	var name := "blocked" if block_kani else "rotation"
	var path := "/private/tmp/idle-cast-preview-%s-%d.json" % [name, OS.get_process_id()]
	var village := SCENE.instantiate()
	village.save_path = path
	village.settings_path = path + ".cfg"
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	village.game_seconds = 150.0
	village.environment_elapsed_offset = 0.0
	village.ambient_next_start = 0.0
	village.world_event_next_attempt = 0.0
	village.world_event_catalog.events = village.world_event_catalog.events.filter(func(event): return event.id in ["V01", "X08"])
	village._configure_world_event_adapter()
	village.life_events.configure({"events": []})
	village.materials = 3
	_check(village.place_prop("snack_basket"), "Kani has a source of food for X08")
	var nodes := {"chiikawa": 2024, "hachiware": 69, "kani": 53}
	var positions := {}
	var indices := {}
	for index in village.resident_states.size():
		var state: Dictionary = village.resident_states[index]
		var actor: Node2D = village.resident_nodes[index]
		actor.visible = nodes.has(state.id)
		state.phase = "recover"
		if not actor.visible:
			continue
		state.action = "rest"
		state.phase = "travel" if state.id == "kani" and block_kani else "act"
		state.goal_id = nodes[state.id]
		state.position = village.path_graph.get_point_position(state.goal_id)
		actor.position = state.position
		actor.play_action("rest", Vector2.DOWN)
		positions[state.id] = actor.position
		indices[state.id] = index
	for index in range(8):
		village.journal.record({"event_id": "preview-history:%d" % index, "source": "virtual_life",
			"status": "completed", "observed": true, "action": "ambient_V01",
			"resident_ids": ["chiikawa", "hachiware"], "at": int(Time.get_unix_time_from_system())})
	var before := [village.materials, village.discovered_scenes.duplicate(true), village.journal.entry_count()]
	village._tick_world_events(STEP)
	var active: Dictionary = village.world_events.snapshot()
	var expected := "V01" if block_kani else "X08"
	_check(active.get("id") == expected and active.get("phase") == "preview",
		"%s selects %s through actual candidate ranking (%s)" % [name, expected, active.get("id", "")])
	var looking := []
	for id: String in positions:
		var actor: Node2D = village.resident_nodes[indices[id]]
		_check(actor.position == positions[id], "preview preserves " + id + " feet")
		if actor.current_action == "explore_look":
			looking.append(id)
	var selected: Array = active.get("resident_ids", [])
	_check(looking.size() == 2 and selected.all(func(id): return looking.has(id)),
		"only the two actually selected residents turn toward one another")
	if not active.is_empty():
		var lead: String = active.bindings.lead.id
		var lead_index: int = indices[lead]
		village.live_sessions.on_connection(true)
		village.live_sessions.on_snapshot([])
		village.live_sessions.preferences["codex:cast-preview"] = lead_index
		village.live_sessions.on_session({"key": "codex:cast-preview", "provider": "codex", "sessionId": "cast-preview",
			"eventSequence": 1, "lastEvent": "turn_started", "lifecycle": "running", "currentActivity": "coding",
			"connected": true, "taskProgress": {"startedAt": 1}})
		_check(village.world_events.snapshot().is_empty() and village.live_requests.has(lead_index)
			and village.resident_nodes[lead_index].position == positions[lead],
			"actual AI assignment cancels the preview immediately at the existing feet")
		_check([village.materials, village.discovered_scenes, village.journal.entry_count()] == before,
			"a cancelled preview does not award materials or create an album or diary entry")
	village.free()
	for suffix in ["", ".tmp", ".bak", ".cfg"]:
		DirAccess.remove_absolute(path + suffix)

func _run() -> void:
	if "--preview-only" in OS.get_cmdline_user_args():
		_check_preview_selection(false)
		_check_preview_selection(true)
		print("IDLE CAST PREVIEW: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
		quit(0 if failures == 0 else 1)
		return
	var progression := "--progression" in OS.get_cmdline_user_args()
	var save := "/private/tmp/idle-cast-opportunity-%d.json" % OS.get_process_id()
	var report_path := save.get_basename() + "-report.json"
	# Replacing the script on an instantiated village strands its unparented HUD.
	var village := VillageTrace.new()
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.position = Vector2(720, 405)
	village.add_child(camera)
	var ui := CanvasLayer.new()
	ui.name = "UI"
	village.add_child(ui)
	village.save_path = save
	village.settings_path = save + ".cfg"
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	village.set_map_mode("full")
	village.world_events = EventTrace.new()
	village._configure_world_event_adapter()
	var rows := {}
	for state: Dictionary in village.resident_states:
		rows[state.id] = {"available_seconds": 0, "available_routine": {}, "routine": {}, "unavailable": {},
			"stalled_travel_seconds": 0, "stall_seconds": 0, "longest_stall_seconds": 0, "stall_blockers": {},
			"longest_stall_point": [], "longest_stall_action": "", "started": {}, "completed": {}}
		village.opportunity[state.id] = {"scanned": 0, "admitted": 0, "startable": 0, "excluded": {}, "admitted_events": {}}
	var positions := {}
	for step in range(int(TARGET_SECONDS / STEP)):
		village.tick_game(STEP)
		if step % 20 == 0 and progression:
			for prop_id in ["cushion", "snack_basket", "tidy_basket"]:
				if not village.placed_props.has(prop_id):
					village.place_prop(prop_id)
			if village.game_snapshot().restoration_unlocked:
				village.restore_shared_shade()
		if (step + 1) % 4 == 0:
			_sample(village, rows, positions)
	var seen: Dictionary = village.observed_events
	for entry: Dictionary in seen.values():
		for id in entry.cast:
			if rows.has(id):
				village._count(rows[id].completed, entry.id)
	var trace: EventTrace = village.world_events
	for attempt in trace.starts:
		if attempt.status == "started":
			for id in attempt.cast:
				if rows.has(id):
					village._count(rows[id].started, attempt.id)
	var unique := {}
	var cast := {}
	var last_completion := 0.0
	var longest_gap := 0.0
	for entry in seen.values():
		longest_gap = maxf(longest_gap, float(entry.time) - last_completion)
		last_completion = float(entry.time)
		unique[entry.id] = true
		for id in entry.cast:
			if rows.has(id):
				cast[id] = true
	longest_gap = maxf(longest_gap, TARGET_SECONDS - last_completion)
	var report := {"seconds": TARGET_SECONDS, "weather": OS.get_environment("CHIIKAWA_WEATHER"),
		"longest_gap_seconds": longest_gap, "distinct_event_ids": unique.keys(), "completed_cast_ids": cast.keys(),
		"progression": progression, "residents": rows, "opportunity": village.opportunity, "scans": village.scans,
		"start_attempts": trace.starts, "outcomes": village.outcomes, "completions": seen.values()}
	var file := FileAccess.open(report_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "\t"))
	file.close()
	print("IDLE EVENT CAST OPPORTUNITY: %d completed, %d unique, %d cast, max_gap=%.2fs, %d scans, report=%s" % [
		seen.size(), unique.size(), cast.size(), longest_gap, village.scans.size(), report_path])
	village.free()
	for suffix in ["", ".tmp", ".bak", ".cfg"]:
		DirAccess.remove_absolute(save + suffix)
	quit()
