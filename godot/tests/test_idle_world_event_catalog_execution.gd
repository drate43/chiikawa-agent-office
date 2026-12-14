extends SceneTree

# Headless native scene integration, not an art review or natural-frequency test.
# Fixtures place real scene actors on real graph nodes and supply explicit local
# weather/sleep/Provider conditions. No completion acknowledgements are faked.
const SCENE := preload("res://scenes/idle_village.tscn")
const Rules := preload("res://scripts/rules/idle_world_event_rules.gd")
const LIFE_IDS := ["V22", "V23"]
var results: Array[Dictionary] = []


class TracedEvents extends "res://scripts/idle_game/idle_world_events.gd":
	var last_result := {}
	var issued := 0
	var acknowledged := {}

	func advance(delta: float, residents: Array, context: Dictionary, now: float,
			acks: Dictionary = {}, observed: bool = true) -> Dictionary:
		for token in acks:
			if acks[token] in ["done", "arrived"]:
				acknowledged[token] = acks[token]
		last_result = super.advance(delta, residents, context, now, acks, observed)
		issued += last_result.get("commands", []).size()
		return last_result


class TracedAdapter extends "res://scripts/idle_game/idle_world_event_adapter.gd":
	var rejected: Array = []

	func submit(commands: Array, event: Dictionary) -> Array[Dictionary]:
		var submitted := super.submit(commands, event)
		for result in submitted:
			if result.status == "unsupported":
				rejected.append(result.duplicate(true))
		return submitted


func _initialize() -> void:
	call_deferred("_run")


func _place(village, id: String, node_id: int, action: String = "home", phase: String = "act") -> int:
	for index in range(village.resident_states.size()):
		if village.resident_states[index].id != id:
			continue
		var state: Dictionary = village.resident_states[index]
		state.action = action
		state.phase = phase
		state.remaining = 1000.0
		state.goal_id = node_id
		state.position = village.path_graph.get_point_position(node_id)
		state.night_mat_sleeping = false
		village.resident_states[index] = state
		village.resident_nodes[index].position = state.position
		village.resident_nodes[index].show()
		village.resident_nodes[index].play_action(action, Vector2.DOWN)
		return index
	return -1


# Completion fixtures keep nonparticipants indoors through the production visit
# model. Crowded streets and occupied final goals are covered by the traffic world
# test, rather than freezing every unrelated resident at a doorway for 1000 s.
func _settle_nonparticipants(village, bindings: Dictionary) -> void:
	var participant_ids: Array = []
	for binding: Dictionary in bindings.values():
		participant_ids.append(String(binding.id))
	for index in range(village.resident_states.size()):
		var id: String = String(village.resident_states[index].id)
		if participant_ids.has(id) or village.live_requests.has(index):
			continue
		_place(village, id, int(village.content.residents[index].home_node))
		village.venue_visits.cancel(id)
		assert(village.venue_visits.reserve(id, "home", "home_" + id, 1) >= 0)
		assert(village.venue_visits.arrive(id))
	village._refresh_presentation_visibility()


func _fixture(village, event: Dictionary) -> Dictionary:
	var lead: String = String(event.actor[0]) if event.actor is Array else String(event.actor)
	var witness := ""
	for id in event.get("witnesses", []):
		if id != lead:
			witness = String(id)
			break
	for index in range(village.resident_states.size()):
		village.resident_states[index].phase = "recover"
		village.resident_states[index].remaining = 1000.0
	village.game_seconds = {"morning": 60.0, "day": 150.0, "evening": 420.0, "night": 550.0}.get(event.get("phase", "day"))
	village.lanterns_built = event.get("restoration_stage", "") == "lanterns"
	OS.set_environment("CHIIKAWA_WEATHER", "rain" if event.get("weather", "") == "rain" else "clear")
	if event.get("look_at", "") == "worker":
		var worker := _place(village, "hachiware", 40, "live", "live_act")
		village.live_requests[worker] = {"key": "fixture-catalog-worker", "state": {
			"status": "working", "activity": event.get("worker_activity", "coding")}}
	var nodes: Array = [53, 69, 50, 47, 5, 6, 12, 9, 10, 38, 1003, 1005, 1804, 2010, 2015, 2012, 2011]
	if event.id == "X01":
		nodes = village.content.activities.rest.sleep_bays
	if event.id == "X12":
		nodes = [1003, 1005]
	if event.id == "V18":
		# Observe the worker from the open north road, not through the protected passage.
		nodes = [10, 70, 77, 61]
	if event.id in ["V13", "X08"]:
		village.materials = 4
		village.place_prop("snack_basket")
		nodes = [53, 69]
	if event.id == "B":
		village.materials = 2
		village.place_prop("cushion")
		nodes = [54]
	nodes = nodes.filter(func(node_id: int) -> bool: return village.path_graph.has_point(node_id))
	for node_id in nodes:
		for action in ["home", "rest", "east_walk", "event_walk"]:
			var lead_index := _place(village, lead, node_id, action)
			if lead_index < 0:
				return {"status": "blocked", "reason": "fixture_cast_missing:" + lead}
			if event.id == "X01":
				_place(village, lead, node_id, "rest", "wake")
				village.resident_states[lead_index].night_mat_sleeping = true
				village.resident_states[lead_index].remaining = 2.0
			if event.id == "B":
				_place(village, lead, node_id, "cushion")
			if event.get("requires_sleep", false) and event.id != "B":
				village.resident_states[lead_index].night_mat_sleeping = action == "rest"
			if event.has("actor_motion_octants"):
				village.resident_states[lead_index].phase = "travel"
				village.world_event_last_positions[lead] = village.resident_nodes[lead_index].position - Vector2.DOWN * 4.0
			for witness_node in (nodes if not witness.is_empty() else [node_id]):
				if not witness.is_empty() and witness_node == node_id:
					continue
				if not witness.is_empty():
					var witness_index := _place(village, witness, witness_node, action)
					if event.get("require_recent_companion", false):
						village.resident_states[lead_index].last_companion = witness
						village.resident_states[witness_index].last_companion = lead
					if event.get("requires_sleep", false):
						village.resident_states[witness_index].night_mat_sleeping = action == "rest"
					if event.get("witness_passing", "") == "required":
						village.resident_states[witness_index].phase = "travel"
						village.world_event_last_positions[witness] = village.resident_nodes[witness_index].position - Vector2.RIGHT * 4.0
				if LIFE_IDS.has(event.id):
					var selected: Array = preload("res://scripts/rules/idle_life_event_rules.gd").participants(
						event, village._event_observations(), String(village._environment_state().period))
					if not selected.is_empty():
						return {"status": "ready", "lead": lead, "node": node_id, "witness_node": witness_node}
				else:
					if event.has("creature"):
						village.world_event_creatures.prepare(String(event.id), "creature", Vector2.ZERO)
					var projection: Dictionary = village._world_event_projection(String(event.id), 0.25)
					var plan := Rules.assess(event, projection.residents, projection.context, village.world_event_adapter.capabilities())
					if plan.status == "eligible":
						_settle_nonparticipants(village, plan.bindings)
						return {"status": "ready", "lead": lead, "node": node_id, "witness_node": witness_node}
	return {"status": "blocked", "reason": "no_eligible_graph_fixture"}


func _run() -> void:
	var original_weather := OS.get_environment("CHIIKAWA_WEATHER")
	var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world_events.json"))
	var requested_ids := OS.get_cmdline_user_args()
	var variants_only := requested_ids.has("--variants")
	var base_only := requested_ids.has("--base")
	var alternate_stage := requested_ids.has("--alternate-stage")
	if variants_only:
		requested_ids.remove_at(requested_ids.find("--variants"))
	if base_only:
		requested_ids.remove_at(requested_ids.find("--base"))
	if alternate_stage:
		requested_ids.remove_at(requested_ids.find("--alternate-stage"))
	var cases: Array = []
	var declared_variant_count := 0
	for definition: Dictionary in source.events:
		declared_variant_count += definition.performance.get("variants", []).size()
		if variants_only:
			for variant: Dictionary in definition.performance.get("variants", []):
				cases.append({"event": definition, "variant": String(variant.id)})
		else:
			cases.append({"event": definition, "variant": "base" if base_only and not LIFE_IDS.has(definition.id) else ""})
	for case: Dictionary in cases:
		var event: Dictionary = case.event
		if not requested_ids.is_empty() and not requested_ids.has(event.id):
			continue
		var village := SCENE.instantiate()
		var path := "/private/tmp/idle-catalog-%s-%d.json" % [event.id, OS.get_process_id()]
		village.save_path = path
		village.live_bridge_enabled = false
		root.add_child(village)
		village.set_process(false)
		village.set_map_mode("full")
		if alternate_stage and event.get("stage", {}).has("zone"):
			var primary_node: int = int(village.map_zones[event.stage.zone].stage_nodes[0])
			# Remove the unavailable stage's dead-end approach as well, so the
			# fixture does not leave an orphan node closer than the reachable stage.
			for neighbor in village.path_graph.get_point_connections(primary_node):
				if village.path_graph.get_point_connections(neighbor).size() == 1:
					village.path_graph.remove_point(neighbor)
			village.path_graph.remove_point(primary_node)
		var adapter := TracedAdapter.new()
		village.world_event_adapter = adapter
		village._configure_world_event_adapter()
		village.pair_session.clear()
		village.life_events.configure({"events": [event] if LIFE_IDS.has(event.id) else []})
		var selected: Array = village.world_event_catalog.events.filter(func(row: Dictionary) -> bool: return row.id == event.id)
		if not selected.is_empty():
			event = selected[0]
		village.world_event_catalog.events = selected
		var traced := TracedEvents.new()
		village.world_events = traced
		traced.configure(village.world_event_catalog, village.world_event_adapter.capabilities())
		var fixture := _fixture(village, event)
		if fixture.status == "ready" and not String(case.variant).is_empty():
			var phase: String = village._environment_state().period
			var selected_seed := false
			var initial_seconds := int(village.game_seconds)
			for day in range(1000):
				var seed := initial_seconds + day * 720 + (day % 8) * 15
				village.game_seconds = float(seed)
				if village._environment_state().period != phase:
					continue
				var roll: float = float(absi(("%s:%d" % [event.id, seed]).hash()) % 10000) / 10000.0
				# The time-based cast tie break may choose a different valid lead.
				# Find the requested variant using the same actual binding as runtime.
				var projection: Dictionary = village._world_event_projection(String(event.id), 0.25)
				var plan := Rules.assess(event, projection.residents, projection.context, village.world_event_adapter.capabilities())
				if plan.status != "eligible":
					continue
				if traced.choose_variant(event, String(plan.bindings.lead.id), roll).get("id", "") == case.variant:
					selected_seed = true
					break
			if not selected_seed:
				fixture = {"status": "blocked", "reason": "requested_variant_not_selectable"}
		var row := {"id": String(event.id), "engine": "life_view" if LIFE_IDS.has(event.id) else "scene_adapter",
			"stage_fixture": "primary_stage_absent" if alternate_stage else "original_graph",
			"requested_variant": String(case.variant),
			"fixture": fixture, "status": "blocked", "reason": fixture.get("reason", ""),
			"commands_issued": 0, "commands_acknowledged": 0, "journal": false, "creature_seen": false,
			"life_visual_ids": [], "provider": "fixture" if event.get("look_at", "") == "worker" else "none"}
		var materials: int = village.materials
		var scenes: Dictionary = village.discovered_scenes.duplicate(true)
		if fixture.status == "ready":
			village.ambient_next_start = 0.0
			village.world_event_next_attempt = 0.0
			if LIFE_IDS.has(event.id):
				village._tick_life_events(0.25)
			elif event.get("practice_only", false):
				village.request_training_observation("V30")
			else:
				village._tick_world_events(0.25)
			var active: Dictionary = village.life_events.snapshot() if LIFE_IDS.has(event.id) else traced.snapshot()
			row.status = "started" if active.get("id", "") == event.id else "blocked"
			row.variant = active.get("variant_id", "dedicated")
			if active.get("bindings", {}).get("stage") is Dictionary:
				var stage_binding: Dictionary = active.bindings.stage
				row.stage_binding = {"id": stage_binding.id,
					"node": village.path_graph.get_closest_point(stage_binding.position),
					"point": [stage_binding.position.x, stage_binding.position.y]}
			var started_at: float = village.game_seconds
			var participants: Array = active.get("resident_ids", [])
			for step in range(1200):
				if active.is_empty():
					break
				village.game_seconds += 0.25
				if LIFE_IDS.has(event.id):
					village._tick_life_events(0.25)
					for id in village.life_event_view._participants:
						var visual: Dictionary = village.life_event_view._participants[id]
						if is_instance_valid(visual.overlay) and visual.overlay.is_visible_in_tree() and not row.life_visual_ids.has(id):
							row.life_visual_ids.append(id)
					active = village.life_events.snapshot()
				else:
					village._tick_world_events(0.25)
					row.creature_seen = row.creature_seen or bool(village.world_event_creatures.status("creature").visible)
					active = traced.snapshot()
			for entry in village.journal.snapshot().entries:
				if entry.action == "ambient_" + String(event.id) and entry.status == "completed":
					row.journal = true
			row.commands_issued = traced.issued
			row.elapsed_seconds = village.game_seconds - started_at
			row.commands_acknowledged = traced.acknowledged.size()
			row.adapter_rejections = adapter.rejected.duplicate(true)
			row.status = "completed" if row.journal else "failed"
			row.reason = traced.last_result.get("reason", "not_recorded") if not row.journal else ""
			if not String(case.variant).is_empty() and row.variant != case.variant:
				row.status = "failed"
				row.reason = "requested_variant_not_started"
			if row.journal and (LIFE_IDS.has(event.id) and row.life_visual_ids.size() != participants.size() \
					or not LIFE_IDS.has(event.id) and (traced.issued == 0 or traced.issued != traced.acknowledged.size())):
				row.status = "failed"
				row.reason = "incomplete_native_visual_evidence"
			if event.has("creature") and not row.creature_seen:
				row.status = "failed"
				row.reason = "creature_not_seen:" + String(row.reason)
		row.virtual_rewards_unchanged = village.materials == materials and village.discovered_scenes == scenes
		if not row.virtual_rewards_unchanged:
			row.status = "failed"
			row.reason = "virtual_reward_changed"
		results.append(row)
		print("CATALOG CASE " + JSON.stringify(row))
		if alternate_stage:
			# The missing-stage fixture is not a drawable production map.
			village.free()
		else:
			village.queue_free()
		await process_frame
		for suffix in ["", ".tmp", ".bak"]:
			DirAccess.remove_absolute(path + suffix)
	OS.set_environment("CHIIKAWA_WEATHER", original_weather)
	var failures := results.filter(func(row: Dictionary) -> bool: return row.status != "completed")
	var report := {"catalog_count": source.events.size(), "selected_count": results.size(), "completed": results.size() - failures.size(),
		"mode": "variants" if variants_only else "base" if base_only else "catalog", "declared_variant_count": declared_variant_count,
		"failed": failures.size(), "scope": "headless native fixture execution; no live Provider or art acceptance", "results": results}
	var evidence := "/private/tmp/idle-world-event-catalog-execution-%d.json" % OS.get_process_id()
	var file := FileAccess.open(evidence, FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "\t"))
	file.close()
	print("IDLE WORLD EVENT CATALOG EXECUTION: %d/%d selected completed; catalog=%d; report=%s" % [report.completed, results.size(), source.events.size(), evidence])
	quit(0 if failures.is_empty() and source.events.size() == 50 and not results.is_empty() else 1)
