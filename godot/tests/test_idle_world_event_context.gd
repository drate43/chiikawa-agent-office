extends SceneTree

const Context := preload("res://scripts/idle_game/idle_world_event_context.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	_run()


func _check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error("IDLE WORLD EVENT CONTEXT FAIL: " + message)


func _actor(id: String, extra: Dictionary = {}) -> Dictionary:
	var fact := {"id": id, "present": true, "visible": true, "available": true,
		"position": Vector2(10, 20), "zone": "rest", "velocity": Vector2.ZERO}
	fact.merge(extra, true)
	return fact


func _run() -> void:
	var empty := Context.build([], {})
	_check(empty.residents.is_empty() and empty.context.roles.is_empty(), "empty facts do not fabricate residents or roles")
	_check(empty.context.anchors.is_empty() and empty.context.props.is_empty() and empty.context.quiet_zones.is_empty(), "missing scene state does not invent V1 scenery")
	_check(not empty.context.has("rain_serial") and empty.context.phase.is_empty() and empty.context.weather.is_empty(), "unknown environment is not reported as morning or clear")
	var actors := [_actor("chiikawa"), _actor("hachiware"), _actor("usagi")]
	var facts := {"environment": {"period": "day", "raining": false}, "game_day": 2,
		"local_date": "2026-11-13", "roles": {"staff": {"id": "made_up"}},
		"anchors": {"zone:battle": {"position": Vector2(1430, 712), "safe": true}},
		"props": [{"path": "unloaded.png"}]}
	var original_actors := actors.duplicate(true)
	var original_facts := facts.duplicate(true)
	var result := Context.build(actors, facts)
	_check(result.residents.size() == 3 and result.context.roles.is_empty(), "three real residents do not imply staff, worker, mob or creature")
	_check(result.context.anchors.is_empty() and result.context.props.is_empty(), "legacy coordinate or file path alone does not prove an available scene object")
	_check(result.context.game_day == 2 and result.context.local_date == "2026-11-13", "explicit current date and game day are retained")
	_check(actors == original_actors and facts == original_facts, "projection does not modify input snapshots")
	result.residents[0].position = Vector2.INF
	_check(actors[0].position.is_finite(), "returned observations do not expose input dictionaries")
	var invalid := Context.build([_actor("duplicate"), _actor("duplicate"), {"id": "missing"},
		_actor("broken", {"position": Vector2(INF, 0)}), null], {})
	_check(invalid.residents.size() == 1 and invalid.rejected.size() == 4, "duplicate, absent and invalid position records are rejected individually")
	var moving := Context.build([_actor("chiikawa", {"velocity": Vector2(20, 20), "stationary": true})], {})
	_check(not moving.residents[0].stationary and moving.residents[0].motion_octant == 1, "actual velocity overrides stale stationary/facing labels")
	for octant in range(8):
		var velocity := Vector2.RIGHT.rotated(octant * PI / 4.0) * 20
		_check(Context.motion_state(velocity).octant == octant, "velocity octant matches V1: %d" % octant)
	_check(Context.motion_state(Vector2(1, 0)).stationary and Context.motion_state(Vector2(1, 0)).octant == -1, "V1's one-pixel velocity threshold is stationary")
	_check(Context.motion_state(Vector2(NAN, 0)).octant == -1 and Context.motion_state(null).octant == -1, "unknown motion never guesses a direction")
	var passing := _actor("hachiware", {"stationary": false})
	passing.erase("velocity")
	result = Context.build([passing], {})
	_check(not result.residents[0].stationary and result.residents[0].motion_octant == -1, "explicit passing without velocity does not invent an octant")
	var worker := _actor("usagi", {"activity": "debugging", "activity_source": "provider",
		"activity_confirmed": true, "activity_current": true, "available": false, "ai_busy": true})
	result = Context.build([worker], {})
	_check(result.context.roles.worker.id == "usagi" and result.context.roles.worker.activity == "debugging", "confirmed current real work can be observed as a target")
	_check(not result.residents[0].available and result.residents[0].ai_busy, "worker role never clears actual work ownership")
	for change in [{"activity_source": "virtual_life"}, {"activity_confirmed": false},
			{"activity_current": false}, {"activity": "completed"}, {"visible": false}, {"present": false}]:
		var candidate := worker.duplicate(true)
		candidate.merge(change, true)
		_check(not Context.build([candidate], {}).context.roles.has("worker"), "no worker target from stale, virtual or absent fact: " + str(change))
	var roles := [_actor("pochette", {"kind": "staff", "anchor": "pochette_armor"}),
		_actor("mob_a", {"kind": "mob", "interacting": true}), _actor("mob_b", {"kind": "mob"}),
		_actor("prop_a", {"kind": "creature"})]
	result = Context.build(roles, {"role_ids": {"staff": "pochette", "mob": "mob_b", "mob2": "mob_a", "creature": "prop_a"}})
	_check(result.residents.is_empty() and result.context.roles.size() == 4, "actual background objects remain separate from resident participants")
	_check(result.context.roles.staff.anchor == "pochette_armor" and result.context.roles.mob.id == "mob_b" and result.context.roles.mob2.id == "mob_a", "explicit selectors bind actual NPCs and distinct mob witnesses")
	result = Context.build(roles, {"role_ids": {"worker": "pochette", "staff": "unknown", "mob": "prop_a"}})
	_check(not result.context.roles.has("staff") and not result.context.roles.has("worker") and not result.context.roles.has("mob"), "role selectors cannot turn an unrelated actor into staff, work or mob")
	_check(result.rejected.size() == 3, "unresolved explicit roles report diagnostic reasons")
	var quiet := {"present": true, "reserved": false, "work_active": false, "pending_work": false}
	facts = {"zones": {"rest": quiet, "unknown": {"present": true}, "absent": {"present": false},
		"reserved": {"present": true, "reserved": true, "work_active": false, "pending_work": false}},
		"props": [{"path": "loaded.png", "ready": true}, {"path": "loaded.png", "ready": true}, {"path": "not_loaded.png", "ready": false}],
		"anchors": {"venue:ramen": {"present": true, "safe": false, "position": Vector2(82, 0)},
			"zone:forest": {"present": true, "safe": true, "position": Vector2(164, 0)},
			"zone:old_map": {"present": false, "safe": true, "position": Vector2(1000, 1000)}},
		"restoration_stages": ["shared_shade", "shared_shade", "", 3]}
	result = Context.build([], facts)
	_check(result.context.quiet_zones == ["rest"], "quiet needs an actual zone and known absence of reservations, work and pending work")
	_check(result.context.props == ["loaded.png"], "only explicitly ready resource paths are projected once")
	_check(result.context.anchors.size() == 2 and not result.context.anchors["venue:ramen"].safe \
		and result.context.anchors["zone:forest"].safe, "unsafe existing stage remains unsafe; absent old stage is omitted")
	_check(result.context.restoration_stages == ["shared_shade"] and not result.context.restoration_stages.has("lanterns"), "new shade completion does not fabricate V1 lantern restoration")
	_check(Context.build([worker], facts).context.quiet_zones.is_empty(), "actual work overrides a stale quiet-zone observation")
	worker.visible = false
	_check(Context.build([worker], facts).context.quiet_zones.is_empty(), "hidden actual work still prevents false quiet status")
	var state := Context.weather_state(true)
	_check(state.rain_serial == 0 and state.raining, "initial rain is baseline, not an invented observed transition")
	state = Context.weather_state(true, state)
	_check(state.rain_serial == 0, "repeated same rain does not increment serial")
	state = Context.weather_state(false, state)
	state = Context.weather_state(true, state)
	_check(state.rain_serial == 1, "observed clear-to-rain increments serial exactly once")
	state = Context.weather_state(null, state)
	_check(not state.current_known and state.known and state.rain_serial == 1, "unknown weather preserves last observed episode without pretending current weather")
	state = Context.weather_state(true, state)
	_check(state.rain_serial == 1, "unknown gap is not a fabricated clear-to-rain transition")
	state = Context.weather_state(false, state)
	state = Context.weather_state(true, state)
	_check(state.rain_serial == 2, "second observed shower gets a distinct serial")
	result = Context.build([], {"environment": {"period": "night", "raining": true}}, state)
	_check(result.context.phase == "night" and result.context.weather == "rain" and result.context.rain_serial == 2, "observed environment and serial feed event conditions")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(result.weather_state))
	_check(Context.build([], {"environment": {"raining": true}}, saved).context.rain_serial == 2, "weather state survives JSON round trip without a new shower")
	for date in ["2026-02-30", "2026-13-01", "2026-00-12", "text", "2026-2-1"]:
		_check(not Context.build([], {"local_date": date}).context.has("local_date"), "invalid date cannot open a daily event cap: " + date)
	_check(Context.build([], {"local_date": "2028-02-29"}).context.local_date == "2028-02-29", "leap date is valid")
	# The entire legacy catalog remains an INPUT; its old places and props are
	# never interpreted as proof that the new scene contains those objects.
	var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world_events.json"))
	_check(source.events.size() == 50, "actual V1 50-event catalog is used for the absence boundary")
	result = Context.build(actors, {"environment": {"period": "day", "raining": false}})
	var checked_stages := 0
	var checked_props := 0
	for event in source.events:
		if event.has("stage"):
			var key := "zone:" + String(event.stage.zone) if event.stage.has("zone") else "venue:" + String(event.stage.venue)
			_check(not result.context.anchors.has(key), "missing new-map stage is not synthesized for " + event.id)
			checked_stages += 1
		if event.has("creature"):
			_check(not result.context.props.has(event.creature.sheet.path) and not result.context.roles.has("creature"), "candidate prop reference does not fabricate an actual creature for " + event.id)
			checked_props += 1
	_check(checked_stages == 7 and checked_props == 8, "all original stage and creature dependencies are covered")
	print("IDLE WORLD EVENT CONTEXT: %s (%d checks)" % ["PASS" if failures == 0 else "FAIL", checks])
	print("AGENT_RESULT=" + JSON.stringify({"status": "PASS" if failures == 0 else "FAIL", "checks": checks, "failures": failures}))
	quit(0 if failures == 0 else 1)
