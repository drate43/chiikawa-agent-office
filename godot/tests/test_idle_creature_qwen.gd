extends SceneTree

const Rules := preload("res://scripts/rules/idle_creature_rules.gd")
const Decision := preload("res://scripts/idle_game/idle_creature_choice.gd")
const SKY := {"period": "day", "raining": false}
const ROUTE := [Vector2(64.0, 0.0)]
var checks := 0
var failures := 0


class Fixture extends "res://scripts/idle_game/idle_local_qwen.gd":
	var last_prompt := ""

	func submit(id: String, context: Array, actions: Array[String], _partner: String, prompt: String) -> void:
		submitted += 1
		last_prompt = prompt
		_inflight = {"id": id, "seq": submitted, "context": context, "actions": actions,
			"sent": Time.get_ticks_msec()}
		_offers[id] = submitted

	func reply(index: int) -> void:
		_receive({"seq": submitted, "index": index})


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)


func _initialize() -> void:
	_catalog()
	_decisions()
	_timing()
	print("IDLE CREATURE QWEN %s (%d checks)" % ["PASS" if failures == 0 else "FAIL", checks])
	quit(1 if failures else 0)


func _catalog() -> void:
	var seen := {}
	var scenes := 0
	var props := []
	for source in ["res://data/world_events.json", "res://data/idle_game/wildlife_world_events.json",
			"res://data/idle_game/expanded_world_events.json"]:
		var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(source))
		for scene: Dictionary in catalog.events:
			if not scene.has("creature"):
				continue
			var kind := Rules.species(scene)
			if kind.is_empty():
				props.append(scene.id)
				continue
			seen[kind] = true
			scenes += 1
			var options := Rules.choices(kind, scene.id)
			_check(options.size() >= 2 and options.size() <= 5, "bounded choices for " + scene.id)
			for action in options:
				_check(Rules.REACTIONS.has(action), "known response for " + scene.id)
	_check(scenes == 36 and seen.size() == 13, "all creature scenes and practice variants have profiles")
	_check(props == ["V31", "V32", "V34", "V37", "V38", "V39", "V40"], "stage props are never assigned a mind")
	_check("dash" not in Rules.choices("bug", "W04"), "do not rush the observation scene")
	_check(not Rules.choices("anoko", "X30").has("check") and "watch" in Rules.choices("anoko", "X27"),
		"an ongoing departure must differ from watching a recall")
	_check(not Rules.choices("anoko", "W01", "check").has("check"), "vary a recent response when there are enough options")


func _decisions() -> void:
	var ai := Fixture.new()
	var decision := Decision.new()
	var scene := {"event_id": "key", "id": "W01", "resident_ids": ["lead", "witness"],
		"definition": {"title": "Encounter", "creature": {"sheet": {"path": "anoko.png"}}},
		"session": "PRIVATE_TEXT"}
	var path := PackedVector2Array(ROUTE)
	decision.notice(ai, scene, SKY, 80)
	_check(ai.submitted == 0, "no model means ordinary motion")
	ai.ready = true
	ai._inflight = {"id": "resident"}
	decision.notice(ai, scene, SKY, 80)
	_check(ai.submitted == 0, "a resident already using the worker is not interrupted")
	ai._inflight.clear()
	decision.poll()
	_check(ai.submitted == 1 and not ai.last_prompt.contains("PRIVATE_TEXT") and ai.last_prompt.contains("close by"), "submit only observed conditions")
	decision.clear()
	ai.reply(0)
	_check(ai.take("creature").is_empty(), "cancellation discards late answers")
	decision.notice(ai, scene, SKY, 140)
	ai.reply(0)
	decision.poll()
	_check(decision.begin_walk("new", Vector2.ZERO, path, 82, 2).is_empty(), "a new event cannot inherit another choice")
	decision.notice(ai, scene, SKY, 80)
	_check(decision.begin_walk("key", Vector2.ZERO, path, 82, 2).is_empty(), "the first step never waits for a reply")
	ai.reply(0)
	decision.poll()
	_check(decision.begin_walk("key", Vector2.ZERO, path, 82, 2).is_empty(), "late reply must not affect departure")
	decision.notice(ai, scene, SKY, 80)
	ai.reply(0)
	decision.poll()
	var first := decision.begin_walk("key", Vector2.ZERO, path, 82, 2)
	var second := decision.begin_walk("key", Vector2.ZERO, path, 82, 2)
	_check(not first.is_empty() and first != second and ai.creature_accepted == 1 and ai.accepted == 0,
		"two legs of one encounter count as one creature decision")
	decision.clear()
	decision.notice(ai, scene, SKY, 140)
	_check(ai.last_prompt.contains("Last encounter") and ai.last_prompt.contains("at a distance"), "local encounter memory and distance")
	ai.reply(1)
	decision.poll()
	ai.stop()
	_check(decision.begin_walk("key", Vector2.ZERO, path, 82, 2).is_empty(), "turning AI off invalidates a prepared choice")


func _timing() -> void:
	for action in Rules.REACTIONS:
		for exiting in [false, true]:
			var motion := Rules.motion(action, exiting, 105.0, 64.0, 3.25)
			for dt in [0.016, 0.10, 0.25]:
				var elapsed := 0.0
				var distance := 0.0
				var peak := 0.0
				while distance < 105.0 and elapsed < 3.25:
					elapsed += dt
					var budget := Rules.travel_budget(motion, elapsed, dt)
					peak = maxf(peak, budget / dt)
					distance += budget
				_check(elapsed <= 3.25 and distance >= 105.0 and peak <= 240.001, "bounded travel for " + action)
	var watch := Rules.motion("watch", false, 64, 80, 2)
	_check(Rules.travel_budget(watch, 0.25, 0.25) == 0.0, "watch before moving")
	var check := Rules.motion("check", false, 64, 80, 2)
	_check(Rules.travel_budget(check, 0.5, 0.1) == 0.0, "pause partway along the path")
	_check(Rules.motion("unknown", false, 64, 80, 2).is_empty(), "no arbitrary motion")
