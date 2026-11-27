extends "res://tests/test_idle_world_events.gd"

const Selection := preload("res://scripts/rules/idle_world_event_selection.gd")


func _run() -> void:
	var entries := []
	for count in 8:
		entries.append({"action": "ambient_old", "status": "completed", "resident_ids": ["chiikawa"]})
	for invalid in [{"status": "cancelled"}, {"observed": false}, {"source": "provider"}]:
		var entry := {"action": "ambient_false", "resident_ids": ["usagi"]}
		entry.merge(invalid, true)
		entries.append(entry)
	_check(Selection.cast_counts(entries) == {"chiikawa": 8}, "only observed completed virtual events count toward cast history")
	var definitions := [{"id": "A", "actor": ["chiikawa", "usagi", "shisa"], "witnesses": ["kani"], "weight": 1.0},
		{"id": "B", "actor": "hachiware", "weight": 1.0}, {"id": "C", "actor": "usagi", "weight": 100.0}]
	var plans := {"A": {"status": "eligible", "resident_ids": ["chiikawa"]},
		"B": {"status": "eligible", "resident_ids": ["hachiware"]}, "C": {"status": "blocked"}}
	var original := [definitions.duplicate(true), plans.duplicate(true), entries.duplicate(true)]
	var ranked := Selection.ordered_plans(definitions, plans, entries, 5)
	_check(ranked[0].id == "B" and ranked[-1].id == "C", "actual fresh participant wins and an ineligible high-weight candidate stays last")
	var narrowed := definitions.duplicate(true)
	narrowed[0].actor = "chiikawa"
	narrowed[0].witnesses = []
	for attempt in 20:
		_check(Selection.ordered_plans(definitions, plans, entries, attempt).map(func(row): return row.id)
			== Selection.ordered_plans(narrowed, plans, entries, attempt).map(func(row): return row.id),
			"unselected cast cannot grant a fresh-cast bonus at attempt %d" % attempt)
	_check([definitions, plans, entries] == original, "ranking preserves definitions, plans and journal inputs")
	_check(Selection.ordered_plans(definitions, {}, entries, 5).size() == definitions.size(), "unavailable plans remain present for caller reassessment")
	var long_history := entries.duplicate(true)
	for count in 24:
		long_history.append({"action": "ambient_new", "resident_ids": ["hachiware"]})
	_check(Selection.cast_counts(long_history) == {"hachiware": 24}, "cast balance uses only the latest twenty-four qualifying events")

	var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world_events.json"))
	var worker_event := _find(source, "V18")
	var worker_fixture := _fixture(worker_event)
	worker_fixture.context.recent_event_cast_counts = {"chiikawa": 9}
	worker_fixture.context.event_selection_attempt = 5
	var worker_plan := Rules.assess(worker_event, worker_fixture.residents, worker_fixture.context, {"steps": ALL_STEPS})
	_check(worker_plan.status == "eligible" and worker_plan.bindings.lead.id == "chiikawa",
		"fresh but too-close worker observer cannot hide the later distance-eligible lead")
	var event := _find(source, "C").duplicate(true)
	event.actor = ["chiikawa", "hachiware", "usagi"]
	event.witnesses = event.actor.duplicate()
	event.min_distance = 0.0
	event.max_distance = 500.0
	event.cooldown_seconds = 5.0
	event.performance = {"steps": [{"who": "both", "do": "wait", "seconds": 0.2}]}
	var fixture := _fixture(event)
	fixture.context.recent_event_cast_counts = {"chiikawa": 9, "hachiware": 4, "usagi": 0}
	fixture.context.event_selection_attempt = 5
	var before := fixture.duplicate(true)
	var plan := Rules.assess(event, fixture.residents, fixture.context, {"steps": ALL_STEPS})
	_check(plan.status == "eligible" and plan.bindings.lead.id == "usagi" and plan.bindings.witness.id == "hachiware",
		"lead and witness choose less recently participating actual eligible residents")
	_check(fixture == before, "binding balance does not mutate observations or preferences")
	for resident in fixture.residents:
		if resident.id == "usagi":
			resident.ai_busy = true
	plan = Rules.assess(event, fixture.residents, fixture.context, {"steps": ALL_STEPS})
	_check(plan.status == "eligible" and not plan.resident_ids.has("usagi"), "fresh actor cannot bypass actual AI ownership")
	for resident in fixture.residents:
		if resident.id in event.actor:
			resident.available = false
	_check(Rules.assess(event, fixture.residents, fixture.context, {"steps": ALL_STEPS}).status == "blocked", "balance never promotes an unavailable cast")
	fixture = before.duplicate(true)
	fixture.context.recent_event_cast_counts = {}
	var leads := {}
	var witnesses := {}
	for attempt in 24:
		fixture.context.event_selection_attempt = attempt
		plan = Rules.assess(event, fixture.residents, fixture.context, {"steps": ALL_STEPS})
		leads[plan.bindings.lead.id] = true
		witnesses[plan.bindings.witness.id] = true
	_check(leads.size() == 3 and witnesses.size() == 3, "equal-count eligible leads and witnesses rotate across deterministic attempts")
	fixture = before.duplicate(true)
	var model := Events.new()
	model.configure({"events": [event], "first_attempt_seconds": 0.0, "global_cooldown_seconds": 0.0, "reaction_mark_seconds": 0.0}, {"steps": ALL_STEPS})
	var started := model.start(event.id, fixture.residents, fixture.context, 0.0)
	_check(started.status == "started" and started.event.resident_ids == ["usagi", "hachiware"], "scheduler admits the same balanced cast as assessment")
	fixture.context.recent_event_cast_counts = {"usagi": 100, "hachiware": 100, "chiikawa": 0}
	fixture.context.event_selection_attempt = 500
	var update := model.advance(1.0, fixture.residents, fixture.context, 1.0)
	_check(update.status == "running" and update.event.resident_ids == started.event.resident_ids and not update.commands.is_empty(),
		"history and attempt changes cannot replace the cast of an active event")
	for resident in fixture.residents:
		if resident.id == "hachiware":
			resident.ai_busy = true
	_check(model.advance(0.1, fixture.residents, fixture.context, 1.1).status == "cancelled", "fixed witness still cancels immediately on actual AI preemption")
	fixture = before.duplicate(true)
	_check(model.start(event.id, fixture.residents, fixture.context, 1.2).reason == "cooldown", "balanced cast cannot bypass the event cooldown")
	_check(model.start(event.id, fixture.residents, fixture.context, 5.0).status == "started", "cast remains startable when the original cooldown expires")
	for resident in fixture.residents:
		if resident.id == "usagi":
			resident.visible = false
	_check(model.advance(0.1, fixture.residents, fixture.context, 5.1).status == "cancelled", "fixed lead must still remain actually visible")
	print("IDLE WORLD EVENT CAST BALANCE: %s (%d/%d checks)" % ["PASS" if failures == 0 else "FAIL", checks - failures, checks])
	quit(0 if failures == 0 else 1)
