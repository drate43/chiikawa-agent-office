extends SceneTree

const Rules := preload("res://scripts/rules/idle_world_event_rules.gd")
const Events := preload("res://scripts/idle_game/idle_world_events.gd")
const Variants := preload("res://scripts/rules/event_variant_rules.gd")
const ALL_STEPS := ["face", "say", "clip", "wait", "hop", "shake", "walk_to", "appear", "vanish"]
var checks := 0
var failures := 0


func _initialize() -> void:
	_run()


func _check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error("IDLE WORLD EVENTS FAIL: " + message)


func _fixture(event: Dictionary) -> Dictionary:
	var primary: String = event.actor[0] if event.actor is Array else event.actor
	var spacing := (float(event.min_distance) + float(event.max_distance)) * 0.5
	var residents: Array = []
	for id in Rules.ACTORS:
		residents.append({"id": id, "position": Vector2.ZERO if id == primary else Vector2(spacing, 0),
			"zone": event.zones[0], "available": true, "visible": true, "ai_busy": false,
			"stationary": not event.has("actor_motion_octants") if id == primary else event.get("witness_passing", "") != "required",
			"motion_octant": 1, "sleeping": true, "assigned": false, "food_visible": false})
	var context := {"phase": event.get("phase", "day"), "weather": "rain", "rain_serial": 1,
		"game_day": 1, "local_date": "2026-11-13", "quiet_zones": [event.get("zone_quiet", "")],
		"restoration_stages": [event.get("restoration_stage", "")], "props": [], "anchors": {},
		"roles": {"mob": {"id": "mob", "position": Vector2(120, 0), "available": true, "interacting": true, "zone": event.zones[0]},
			"mob2": {"id": "mob2", "position": Vector2(140, 0), "available": true},
			"staff": {"id": "staff", "anchor": event.get("staff_anchor", ""), "position": Vector2(180, 0), "available": true},
			"worker": {"id": "worker", "position": Vector2(spacing, 0), "available": true, "activity": event.get("worker_activity", "coding")},
			"creature": {"id": "creature", "position": Vector2(200, 0), "available": true}}}
	if event.has("creature"):
		context.props.append(event.creature.sheet.path)
	if event.has("stage"):
		var key := "venue:" + String(event.stage.venue) if event.stage.has("venue") else "zone:" + String(event.stage.zone)
		context.anchors[key] = {"position": Vector2(300, 0), "safe": true}
	return {"residents": residents, "context": context}


func _find(source: Dictionary, id: String) -> Dictionary:
	for event in source.events:
		if event.id == id:
			return event
	return {}


func _run() -> void:
	var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world_events.json"))
	_check(source.events.size() == 50, "original catalog contains 50 definitions")
	var supported := 0
	var variant_model := Events.new()
	for event in source.events:
		var fixture := _fixture(event)
		var plan := Rules.assess(event, fixture.residents, fixture.context, {"steps": ALL_STEPS})
		_check(plan.id == event.id and plan.source_ref == "res://data/world_events.json#" + event.id, "audit preserves ID and original source: " + event.id)
		if event.id == "V17":
			_check(plan.status == "unsupported" and plan.unsupported_actors == ["mob"], "background mob cast is not silently replaced by an eight-cast actor")
		else:
			_check(plan.status == "eligible", "fully supplied supported world can plan " + event.id + ": " + str(plan.get("reason")))
			if plan.status == "eligible":
				supported += 1
				_check(not plan.steps.is_empty(), "eligible scene has actual executable steps: " + event.id)
				for ending: Dictionary in Variants.candidates(event.performance):
					var staged: Dictionary = variant_model.staged_definition(event, String(ending.id))
					var ending_plan: Dictionary = Rules.assess(staged, fixture.residents,
						fixture.context, {"steps": ALL_STEPS})
					_check(ending_plan.status == "eligible",
						"authored ending remains executable: %s/%s: %s" % [event.id, ending.id, ending_plan.get("reason", "")])
	var event := _find(source, "C")
	var fixture := _fixture(event)
	var original := fixture.duplicate(true)
	var plan := Rules.assess(event, fixture.residents, fixture.context)
	var expanded := event.duplicate(true)
	expanded.id = "X01"
	expanded.source_ref = "res://data/idle_game/expanded_world_events.json#X01"
	var expanded_plan := Rules.assess(expanded, fixture.residents, fixture.context, {"steps": ALL_STEPS})
	_check(expanded_plan.status == "eligible" and expanded_plan.source_ref == expanded.source_ref,
		"expanded catalog preserves its explicit source instead of attributing it to V1")
	_check(plan.status == "unsupported" and plan.unsupported_steps[0].do == "walk_to", "default in-place adapter reports unsupported motion rather than completing it")
	_check(fixture == original, "rules do not mutate actor or world observations")
	var dynamic := _find(source, "V18")
	fixture = _fixture(dynamic)
	plan = Rules.assess(dynamic, fixture.residents, fixture.context, {"steps": ALL_STEPS})
	_check(plan.status == "eligible" and plan.resident_ids == ["chiikawa"], "actor alternatives choose one lead without reserving actual worker")
	fixture.context.roles.worker.activity = "waiting"
	_check(Rules.assess(dynamic, fixture.residents, fixture.context, {"steps": ALL_STEPS}).reason == "worker_missing", "unconfirmed work is not a work target")
	var rain := _find(source, "V33")
	fixture = _fixture(rain)
	fixture.context.weather = "clear"
	_check(Rules.assess(rain, fixture.residents, fixture.context, {"steps": ALL_STEPS}).reason == "weather", "rain event requires actual rain context")
	fixture.context.weather = "rain"
	fixture.context.roles.staff.anchor = "wrong"
	_check(Rules.assess(rain, fixture.residents, fixture.context, {"steps": ALL_STEPS}).reason.begins_with("staff_anchor_missing"), "staff role must match original venue anchor")
	var stage := _find(source, "V38")
	fixture = _fixture(stage)
	fixture.context.quiet_zones.clear()
	_check(Rules.assess(stage, fixture.residents, fixture.context, {"steps": ALL_STEPS}).reason.begins_with("zone_not_quiet"), "busy zone rejects a staged request")
	fixture = _fixture(stage)
	fixture.context.props.clear()
	_check(Rules.assess(stage, fixture.residents, fixture.context, {"steps": ALL_STEPS}).reason.begins_with("prop_unavailable"), "unavailable prop cannot be silently skipped")
	fixture = _fixture(stage)
	fixture.context.anchors.clear()
	_check(Rules.assess(stage, fixture.residents, fixture.context, {"steps": ALL_STEPS}).reason.begins_with("safe_stage_missing"), "old V1 absolute coordinates cannot become a new-map route")
	fixture = _fixture(_find(source, "V22"))
	var model := Events.new()
	model.configure(source, {"steps": ALL_STEPS})
	_check(model.audit(fixture.residents, fixture.context, 100).size() == 50, "audit returns an outcome for every catalog ID")
	var result := model.start("V22", fixture.residents, fixture.context, 100)
	_check(result.status == "started" and result.event.resident_ids.size() == 2, "waving reserves just the selected pair")
	result = model.advance(1, fixture.residents, fixture.context, 101)
	_check(result.commands.size() == 3, "with_previous groups face and initial clip together")
	var first_commands: Array = result.commands.duplicate(true)
	var acks := {}
	for command in first_commands:
		acks[command.token] = "done"
	result = model.advance(0.1, fixture.residents, fixture.context, 101.1, acks)
	_check(result.commands.is_empty() and result.status == "running", "ack alone does not shorten a timed clip")
	result = model.advance(2, fixture.residents, fixture.context, 103.1, acks)
	_check(not result.commands.is_empty() and result.commands[0].token != first_commands[0].token, "acknowledged timed group advances exactly once")
	var rounds := 0
	var clock := 103.1
	while result.get("status") == "running" and rounds < 30:
		acks.clear()
		for command in result.get("commands", []):
			acks[command.token] = "done"
		clock += 2
		result = model.advance(2, fixture.residents, fixture.context, clock, acks)
		rounds += 1
	_check(result.status == "completed" and result.event.source == "virtual_life", "all acknowledged groups and reaction complete once")
	_check(model.advance(1, fixture.residents, fixture.context, clock + 1).is_empty(), "completed script has no second completion")
	model.configure(source, {"steps": ALL_STEPS})
	model.start("V22", fixture.residents, fixture.context, 100)
	model.advance(1, fixture.residents, fixture.context, 101)
	result = model.advance(20, fixture.residents, fixture.context, 121)
	_check(result.status == "cancelled" and result.reason.begins_with("step_timeout"), "missing adapter ack cancels instead of fabricating completion")
	model.configure(source, {"steps": ALL_STEPS})
	model.start("V22", fixture.residents, fixture.context, 100)
	result = model.advance(1, fixture.residents, fixture.context, 101)
	acks = {result.commands[0].token: "failed"}
	result = model.advance(0.1, fixture.residents, fixture.context, 101.1, acks)
	_check(result.status == "cancelled" and not result.cancel_tokens.is_empty(), "failed step returns outstanding tokens for external cleanup")
	model.configure(source, {"steps": ALL_STEPS})
	model.start("V22", fixture.residents, fixture.context, 100)
	fixture.residents[0].ai_busy = true
	result = model.advance(1000, fixture.residents, fixture.context, 1100)
	_check(result.status == "cancelled" and result.reason.begins_with("condition_changed"), "AI ownership wins before any elapsed-time completion")
	var morning := _find(source, "G")
	fixture = _fixture(morning)
	model.configure(source)
	model.start("G", fixture.residents, fixture.context, 100)
	model.cancel(101)
	_check(model.start("G", fixture.residents, fixture.context, 5000).reason.begins_with("already_used"), "once-per-day cap survives interrupted scene")
	fixture.context.game_day = 2
	_check(model.start("G", fixture.residents, fixture.context, 5001).status == "started", "new game day reopens the daily scene after cooldown")
	model.cancel(5002)
	fixture = _fixture(rain)
	model.configure(source, {"steps": ALL_STEPS})
	model.start("V33", fixture.residents, fixture.context, 100)
	fixture.context.weather = "clear"
	_check(model.advance(1, fixture.residents, fixture.context, 101).status == "cancelled", "weather ending cancels in-flight weather scene")
	fixture.context.weather = "rain"
	_check(model.start("V33", fixture.residents, fixture.context, 5000).reason.begins_with("already_used"), "same shower cannot retrigger its scene")
	fixture.context.rain_serial = 2
	_check(model.start("V33", fixture.residents, fixture.context, 5001).status == "started", "new actual shower allows a new weather scene")
	model.cancel(5002)
	var other := _fixture(_find(source, "V23"))
	other.context.erase("rain_serial")
	model.start("V23", other.residents, other.context, 8000)
	model.cancel(8001)
	_check(model.start("V33", fixture.residents, fixture.context, 9999).reason.begins_with("already_used"), "unrelated context cannot erase an earlier shower cap")
	var saved := model.save_snapshot(10000)
	var restored := Events.new()
	restored.configure(source, {"steps": ALL_STEPS})
	restored.load_snapshot(JSON.parse_string(JSON.stringify(saved)), 0)
	_check(restored.snapshot().is_empty() and restored.advance(999, fixture.residents, fixture.context, 999).is_empty(), "restore drops ongoing commands without offline completion")
	_check(restored.start("V33", fixture.residents, fixture.context, 9999).reason.begins_with("already_used"), "JSON restore preserves once-per-shower consumption")
	restored.load_snapshot({"cooldowns": {"C": "bad"}, "used": [], "start_remaining": INF}, 0)
	_check(restored.snapshot().is_empty(), "damaged optional state does not revive commands")
	fixture = _fixture(_find(source, "C"))
	model.configure(source, {"steps": ALL_STEPS})
	model.start("C", fixture.residents, fixture.context, 100)
	result = model.advance(1, fixture.residents, fixture.context, 101)
	_check(result.commands[0].do == "walk_to", "C issues actual V1 walk command instead of an in-place replacement")
	for resident in fixture.residents:
		if resident.id == "hachiware":
			resident.position = Vector2(60, 0)
	acks = {result.commands[0].token: "arrived"}
	result = model.advance(0.1, fixture.residents, fixture.context, 101.1, acks)
	_check(result.status == "running" and not result.commands.is_empty(), "event-owned arrival may change the initial distance without cancelling")
	model.configure(source, {"steps": ALL_STEPS})
	fixture = _fixture(_find(source, "C"))
	model.start("C", fixture.residents, fixture.context, 100)
	result = model.advance(1, fixture.residents, fixture.context, 101)
	acks = {result.commands[0].token: "arrived"}
	result = model.advance(10, fixture.residents, fixture.context, 111, acks)
	_check(result.status == "cancelled" and result.reason.begins_with("step_timeout"), "late movement ack cannot turn a timed-out route into success")
	for invalid_timeout in [-1.0, 0.0, INF, NAN, "12"]:
		model.configure(source, {"steps": ALL_STEPS})
		fixture = _fixture(_find(source, "C"))
		model.start("C", fixture.residents, fixture.context, 100)
		result = model.advance(1, fixture.residents, fixture.context, 101)
		model.accept_started_commands([{"status": "started", "token": result.commands[0].token,
			"timeout_seconds": invalid_timeout}])
		result = model.advance(10, fixture.residents, fixture.context, 111)
		_check(result.status == "cancelled" and result.reason.begins_with("step_timeout"),
			"invalid measured timeout cannot extend missing acknowledgement: " + str(invalid_timeout))
	for scenario: Dictionary in [
		{"ack": "arrived", "elapsed": 7.0, "expected": "running", "duplicate": false},
		{"ack": "arrived", "elapsed": 13.0, "expected": "cancelled", "duplicate": false},
		{"ack": "failed", "elapsed": 0.1, "expected": "cancelled", "duplicate": false},
		{"ack": "", "elapsed": 13.0, "expected": "cancelled", "duplicate": true},
	]:
		model.configure(source, {"steps": ALL_STEPS})
		fixture = _fixture(_find(source, "C"))
		model.start("C", fixture.residents, fixture.context, 100)
		result = model.advance(1, fixture.residents, fixture.context, 101)
		var token: String = result.commands[0].token
		model.accept_started_commands([{"status": "started", "token": token + ":foreign", "timeout_seconds": 120.0}])
		model.accept_started_commands([{"status": "started", "token": token, "timeout_seconds": 12.0}])
		if scenario.duplicate:
			result = model.advance(7, fixture.residents, fixture.context, 108)
			_check(result.status == "running" and result.commands.is_empty(), "measured route start never acknowledges arrival")
			model.accept_started_commands([{"status": "started", "token": token, "timeout_seconds": 120.0}])
			result = model.advance(6, fixture.residents, fixture.context, 114)
		else:
			result = model.advance(scenario.elapsed, fixture.residents, fixture.context,
				101 + float(scenario.elapsed), {token: scenario.ack})
		_check(result.status == scenario.expected, "measured budget preserves arrival/failure/timeout boundary: " + str(scenario))
	# Fixture adapters explicitly acknowledge each command. This proves scheduler
	# coverage, not that a native renderer/path adapter has been integrated.
	var executed := 0
	for definition in source.events:
		if definition.id == "V17":
			continue
		fixture = _fixture(definition)
		model.configure(source, {"steps": ALL_STEPS})
		result = model.start(definition.id, fixture.residents, fixture.context, 100)
		clock = 100.0
		rounds = 0
		while result.get("status") in ["started", "running"] and rounds < 1500:
			acks.clear()
			for command in result.get("commands", []):
				acks[command.token] = "arrived" if command.do == "walk_to" else "done"
			clock += 0.1
			result = model.advance(0.1, fixture.residents, fixture.context, clock, acks)
			rounds += 1
		_check(result.status == "completed", "fixture-acknowledged base steps complete " + definition.id + ": " + str(result.get("reason")))
		if result.status == "completed":
			executed += 1
	_check(executed == 49, "all 49 supported base scripts execute with explicit fixture adapters")
	print("FULL CATALOG AUDIT: %d/50 plan-capable with eight cast and explicit full adapters; V17 requires background mob cast" % supported)
	print("IDLE WORLD EVENTS: %s (%d checks)" % ["PASS" if failures == 0 else "FAIL", checks])
	print("AGENT_RESULT=" + JSON.stringify({"status": "PASS" if failures == 0 else "FAIL", "checks": checks, "failures": failures}))
	quit(0 if failures == 0 else 1)
