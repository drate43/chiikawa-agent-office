extends SceneTree

const Rules := preload("res://scripts/rules/idle_world_event_rules.gd")
const Model := preload("res://scripts/idle_game/idle_world_events.gd")
const CAPABILITIES := {"actor_ids": ["chiikawa", "hachiware", "usagi", "rakko"],
	"steps": ["face", "say", "walk_to"]}

var checks := 0
var failures := 0


func _initialize() -> void:
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/expanded_world_events.json"))
	var event: Dictionary = catalog.events.filter(func(row: Dictionary): return row.id == "X12")[0]
	var residents := [_resident("rakko", Vector2(1600.25, 350)), _resident("hachiware", Vector2(1600, 495))]
	var context := {"phase": "day", "weather": "clear", "game_day": 1, "quiet_zones": ["battle"],
		"anchors": {"zone:battle": {"safe": true, "position": Vector2(2500, 250)}}}
	var plan := Rules.assess(event, residents, context, CAPABILITIES)
	_check(plan.status == "eligible", "X12 uses the safe full-map battle stage and a junior resident")
	if plan.status != "eligible":
		quit(1)
		return
	_check(plan.bindings.lead_origin.id != plan.bindings.lead.id \
		and plan.bindings.witness_origin.id != plan.bindings.witness.id, "return anchors have distinct non-actor IDs")
	for witness: String in ["chiikawa", "usagi"]:
		var alternatives := [residents[0], _resident(witness, Vector2(1600, 495))]
		_check(Rules.assess(event, alternatives, context, CAPABILITIES).status != "eligible",
			"X12 does not substitute " + witness)
	var alternate := context.duplicate(true)
	alternate.anchors["zone:battle"].position = Vector2(2400, 250)
	_check(Rules.assess(event, residents, alternate, CAPABILITIES).reason == "stage_anchor_mismatch:zone:battle",
		"the other stage anchor cannot misalign the two practice positions")
	var no_stage := context.duplicate(true)
	no_stage.anchors.clear()
	_check(Rules.assess(event, residents, no_stage, CAPABILITIES).reason == "safe_stage_missing:zone:battle",
		"the event cannot start without the full-map stage")
	var busy_zone := context.duplicate(true)
	busy_zone.quiet_zones.clear()
	_check(Rules.assess(event, residents, busy_zone, CAPABILITIES).reason == "zone_not_quiet:battle",
		"battle work blocks the practice")
	var raining := context.duplicate(true)
	raining.weather = "rain"
	_check(Rules.assess(event, residents, raining, CAPABILITIES).reason == "weather",
		"outdoor practice cannot start while raining")
	_check(Rules.usage_keys(event, context) == ["X12:game:1"],
		"clear practice needs only a daily cap, not a rain-serial cap")
	var model := Model.new()
	var source := {"events": [event], "first_attempt_seconds": 0}
	model.configure(source, CAPABILITIES)
	var result := model.start("X12", residents, context, 100.0)
	_check(result.status == "started", "model starts the practice")
	var now := 101.0
	result = model.advance(1.0, residents, context, now)
	var return_commands: Array = []
	var moved := residents.duplicate(true)
	var stage_steps: Array[Vector2] = []
	for group in range(15):
		var commands: Array = result.get("commands", [])
		if commands.is_empty():
			break
		if commands[0].get("return_origin", false):
			return_commands = commands
			break
		var acks := {}
		for cmd: Dictionary in commands:
			acks[cmd.token] = "arrived" if cmd.do == "walk_to" else "done"
			if cmd.do == "walk_to":
				var offset: Array = cmd.get("offset", [0, 0])
				var destination: Vector2 = cmd.target_position + Vector2(offset[0], offset[1])
				stage_steps.append(destination)
				moved[0 if cmd.who == "lead" else 1].position = destination
		var delay: float = 1.5 if commands[0].do == "say" else 0.25
		now += delay
		result = model.advance(delay, moved, context, now, acks)
	_check(stage_steps == [Vector2(2500, 250), Vector2(2400, 250), Vector2(2500, 278), Vector2(2400, 278)],
		"arrival, demonstration and following use the four real stage positions")
	_check(return_commands.size() == 2 and return_commands[0].target_position == residents[0].position \
		and return_commands[1].target_position == residents[1].position,
		"both return commands hold their exact original coordinates after the actors move")
	if return_commands.size() != 2:
		quit(1)
		return
	var lead_token: String = return_commands[0].token
	var witness_token: String = return_commands[1].token
	result = model.advance(0.25, moved, context, now + 0.25, {lead_token: "arrived", witness_token: "done"})
	_check(result.status == "running" and result.event.phase == "action",
		"only one real arrival plus a generic witness acknowledgement cannot complete")
	result = model.advance(0.25, moved, context, now + 0.5, {witness_token: "arrived"})
	_check(result.status == "running" and result.event.phase == "reaction", "both arrivals start the ending reaction")
	_check(model.advance(1.5, moved, context, now + 2.0).status == "completed", "practice completes after the reaction")
	model.configure(source, CAPABILITIES)
	model.start("X12", residents, context, 100.0)
	_check(model.advance(0.0, residents, busy_zone, 100.0).status == "cancelled", "battle work interrupts an active practice")
	model.configure(source, CAPABILITIES)
	model.start("X12", residents, context, 100.0)
	_check(model.advance(0.0, residents, raining, 100.0).status == "cancelled", "rain interrupts an outdoor practice")
	model.configure(source, CAPABILITIES)
	model.start("X12", residents, context, 100.0)
	moved[1].ai_busy = true
	_check(model.advance(0.0, moved, context, 100.0).status == "cancelled", "actual AI control interrupts either participant")
	print("IDLE RAKKO TRAINING %s (%d checks)" % ["PASS" if failures == 0 else "%d FAIL" % failures, checks])
	quit(0 if failures == 0 else 1)


func _resident(id: String, position: Vector2) -> Dictionary:
	return {"id": id, "position": position, "available": true, "visible": true, "stationary": true,
		"zone": "east_trail", "ai_busy": false}


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("IDLE RAKKO TRAINING FAIL: " + message)
