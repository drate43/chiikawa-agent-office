extends "res://tests/test_idle_resident_relationships.gd"

const Memories := preload("res://scripts/idle_game/idle_encounter_memories.gd")
const CAST := ["R01", "chiikawa", "hachiware"]
const WAITING := {"chiikawa+hachiware": "R01"}


func _run() -> void:
	var weather := OS.get_environment("CHIIKAWA_WEATHER")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	var world := _spawn("memories")
	_catalog(world)
	_observe_study(world)
	world.free()
	world = _spawn("memories")
	_check(world.encounter_memories.snapshot() == WAITING and world.pair_session.is_empty(),
		"reload restores the pending event without starting a visit")
	_interrupted_visits(world)
	world.free()
	world = _spawn("memories")
	_completed_visit(world)
	world.free()
	world = _spawn("memories")
	_check(world.encounter_memories.snapshot().is_empty() and world.relationships.shared_count(CAST[1], CAST[2]) == 1,
		"the completed exchange stays consumed across a restart")
	world._refresh_journal_panel()
	var row: Dictionary = world.encounter_memories.story("R01", CAST.slice(1))
	_check(world.journal_contents.text.contains(row.title) and world.journal_contents.text.contains(row.lines[0])
		and world.journal_contents.text.contains(row.lines[1]), "the diary reads both lines from the catalog after reload")
	_visit(world)
	_step_visit(world, 12)
	_check(world.pair_session.get("memory", {}).is_empty() and world.pair_session.get("speaker", {}).has("pose"),
		"the next visit uses the ordinary meeting script and gestures")
	_dispose(world)
	OS.set_environment("CHIIKAWA_WEATHER", weather)
	print("IDLE ENCOUNTER MEMORIES: %d/%d" % [checked - failures, checked])
	quit(0 if failures == 0 else 1)


func _catalog(world: Node) -> void:
	var history := Memories.new()
	var events := {}
	for event: Dictionary in world.world_event_catalog.events:
		events[event.id] = event
	for row: Dictionary in Memories.Catalog.data.stories:
		var pair: Array = row.ids
		var event: Dictionary = events.get(row.event, {})
		var leads: Array = event.actor if event.get("actor") is Array else [event.get("actor")]
		var witnesses: Array = event.get("witnesses", [])
		var valid_cast: bool = (pair[0] in leads and pair[1] in witnesses) or (pair[1] in leads and pair[0] in witnesses)
		_check(pair.size() == 2 and not world.relationships.pair(pair[0], pair[1]).is_empty()
			and world.relationships.can_invite(pair[0], pair[1], "friend")
			and valid_cast and not row.title.is_empty()
			and row.lines.size() == 2 and row.lines.all(func(line): return line is String and not line.is_empty())
			and history.observe(row.event, pair) and history.pending(pair[1], pair[0]) == row,
			"%s %s has two named speakers in authored order" % [row.event, pair])
	for row: Dictionary in Memories.Catalog.data.journal_only:
		var pair: Array = row.ids
		var key := Memories.Relationships._key(pair[0], pair[1])
		history.restore({key: row.event})
		_check(history.story(row.event, pair) == row and not history.observe(row.event, pair)
			and history.pending(pair[1], pair[0]).is_empty(), "%s stays in the diary without scheduling a reunion" % row.event)
	history.restore(null)
	_check(not history.observe("V28", ["usagi", "chiikawa"]) and history.snapshot().is_empty(),
		"two possible witnesses without the lead do not share a story")
	history.observe("V28", ["usagi", "hachiware"])
	var older := history.pending("hachiware", "usagi")
	history.observe("V28", ["chiikawa", "hachiware"])
	history.observe("X19", ["hachiware", "usagi"])
	history.consume(older)
	_check(history.snapshot() == {"chiikawa+hachiware": "V28", "hachiware+usagi": "X19"},
		"each pair keeps just its latest event even if an old exchange finishes later")
	history.restore({"chiikawa+hachiware": "R01", "hachiware+usagi": "R01", "unknown+usagi": "V28",
		"kani+momonga": {"lines": ["forged"]}, "chiikawa+rakko": 4, "kurimanju+shisa": "unknown"})
	_check(history.snapshot() == WAITING and history.story("R01", ["usagi", "hachiware"]).is_empty(),
		"load and diary reject foreign casts, unknown events and injected dialogue")


func _observe_study(world: Node) -> void:
	var event: Dictionary = world.world_event_catalog.events.filter(func(row): return row.id == "R01")[0]
	var trace := TracedEvents.new()
	world.world_events = trace
	for mode in ["cancelled", "unobserved", "observed"]:
		_prepare(world, trace, event, CAST)
		world.observing_enabled = mode != "unobserved"
		world._tick_world_events(STEP)
		_check(trace.participant_ids() == CAST.slice(1) and world.encounter_memories.snapshot().is_empty(),
			"starting a study session does not award a memory")
		if mode == "cancelled":
			world._settle_world_event(trace.cancel(world.game_seconds, "user"))
		else:
			for tick in 220:
				if trace.snapshot().is_empty():
					break
				world.game_seconds += STEP
				world._tick_world_events(STEP)
			_check(trace.last_result.get("status") == "completed", "study reaches completion " + mode)
		_check(world.encounter_memories.snapshot() == (WAITING if mode == "observed" else {}),
			"only the observed, completed study records its two participants " + mode)


func _visit(world: Node) -> void:
	world.environment_elapsed_offset = 155.0 - world.game_seconds
	var first := _place(world, CAST[1], 59, "rest", "dwell")
	var second := _place(world, CAST[2], 60, "rest", "dwell")
	_settle_nonparticipants(world, {"lead": {"id": CAST[1]}, "friend": {"id": CAST[2]}})
	for index in [first, second]:
		world.resident_states[index].last_meal_at = world.game_seconds
		world.resident_states[index].last_rest_at = world.game_seconds
	_check(world._request_pair(first, "friend") and world.pair_session.indices == [first, second],
		"the regular invitation selects both actors in reverse dialogue order")
	for tick in 640:
		if world.pair_session.is_empty() or world.pair_session.phase == "act":
			break
		_step_visit(world, 1)
	_check(world.pair_session.get("phase") == "act", "both actors reach the meeting place")


func _step_visit(world: Node, steps: int) -> void:
	for tick in steps:
		world.game_seconds += STEP
		world._tick_pair_session(STEP)
		for actor in world.resident_nodes:
			actor._process(STEP)


func _interrupted_visits(world: Node) -> void:
	_visit(world)
	_step_visit(world, 12)
	world._cancel_pair()
	_check(world.encounter_memories.snapshot() == WAITING and world.relationships.snapshot().is_empty(),
		"stopping after one line keeps the exchange pending")
	_visit(world)
	_step_visit(world, 12)
	world.window_lifecycle.focused = false
	_step_visit(world, 12)
	world.window_lifecycle.focused = true
	_step_visit(world, 14)
	_check(not world.pair_session.get("memory_spoken", false) and world.encounter_memories.snapshot() == WAITING,
		"regaining focus after a missed reply cannot finish the exchange")
	world._cancel_pair()
	_visit(world)
	_step_visit(world, 24)
	var slot: int = world.pair_session.indices[0]
	world.live_sessions.on_connection(true)
	world.live_sessions.on_snapshot([])
	world.live_sessions.preferences["codex:memory"] = slot
	world.live_sessions.on_session({"key": "codex:memory", "provider": "codex", "sessionId": "memory",
		"eventSequence": 1, "lastEvent": "turn_started", "lifecycle": "running", "currentActivity": "coding",
		"connected": true, "taskProgress": {"startedAt": 1}})
	_check(world.pair_session.is_empty() and world.live_requests.has(slot)
		and world.encounter_memories.snapshot() == WAITING and world.relationships.snapshot().is_empty()
		and world.journal.entry_count() == 1, "a live session preempts the reply without recording the meeting")
	world._save_game()


func _completed_visit(world: Node) -> void:
	_visit(world)
	var row: Dictionary = world.pair_session.memory
	for turn in 2:
		_step_visit(world, 12)
		var actor: Node2D = world.resident_nodes[world.pair_session.indices[1 - turn]]
		_check(actor.character_id == row.ids[turn] and actor.cue_label.visible and actor.cue_label.text == row.lines[turn]
			and not actor.has_node("PairEncounterPose"), "the correct speaker recalls the study without unrelated props")
	_step_visit(world, 14)
	_check(world.pair_session.get("memory_spoken", false) and world.encounter_memories.snapshot() == WAITING,
		"both replies end before the meeting commits")
	_step_visit(world, 18)
	var entries: Array = world.journal.recent_entries().filter(func(entry): return entry.get("recollection") == "R01")
	_check(world.pair_session.is_empty() and world.encounter_memories.snapshot().is_empty()
		and entries.size() == 1 and entries[0].action == "friend" and not entries[0].has("lines")
		and world.relationships.shared_count(CAST[1], CAST[2]) == 1,
		"the ordinary pair completion consumes once and records one diary reference")
