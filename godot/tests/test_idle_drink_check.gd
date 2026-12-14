extends "res://tests/test_idle_resident_habits_world.gd"


class Fixture extends "res://scripts/idle_game/idle_local_qwen.gd":
	var question := ""

	func submit(id: String, context: Array, actions: Array[String], _partner: String, prompt: String) -> void:
		question = prompt
		submitted += 1
		_inflight = {"id": id, "seq": submitted, "context": context, "actions": actions,
			"sent": Time.get_ticks_msec()}
		_offers[id] = submitted

	func reply(index: int) -> void:
		_receive({"seq": submitted, "index": index})


func _run() -> void:
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	var village := _habit_world()
	village.observing_enabled = true
	village.window_lifecycle.focused = true
	var index := _index(village, "kurimanju")
	var actor: Node2D = village.resident_nodes[index]
	var habits: RefCounted = village.resident_habits
	var patrol: RefCounted = habits._drink_check
	var client := Fixture.new()
	village.resident_qwen = client
	client.ready = true
	village.settings.resident_qwen = true
	_pour(village, index, 0)
	_check(client.submitted == 1 and actor.has_node("DrinkCheck"), "check starts at the end of the sip")
	if actor.has_node("DrinkCheck"):
		village.game_seconds += 0.60
		habits.tick(village)
		_check(actor.get_node("DrinkCheck/Question").text == patrol.REQUEST and
			actor.get_node("DrinkCheck/Staff").texture != null, "officer asks to see the permit")
		village.game_seconds += 1.70
		habits.tick(village)
		_check(actor.get_node("DrinkCheck/Question").text == patrol.CONFIRM, "officer confirms the permit")
		village.game_seconds += 2.0
		habits.tick(village)
		_check(not actor.has_node("DrinkCheck") and actor.sprite.self_modulate.a == 1.0, "routine restored")
		_pour(village, index, -1)
		_check(client.submitted == 1 and not actor.has_node("DrinkCheck"), "cooldown blocks another offer")
		village.game_seconds = patrol.ready_at + 1.0
		_pour(village, index, 1)
		_check(client.submitted == 2 and not actor.has_node("DrinkCheck"), "pass means no visit")
		village.game_seconds = patrol.ready_at + 1.0
		_pour(village, index, 0)
		var other: Node2D = village.resident_nodes[_index(village, "hachiware")]
		var origin := other.position
		other.position = actor.position + Vector2(patrol._side * 96.0, 0)
		village.game_seconds += 0.6
		habits.tick(village)
		_check(not actor.has_node("DrinkCheck") and actor.sprite.self_modulate.a == 1.0, "yield to pedestrians")
		other.position = origin
		village.game_seconds = patrol.ready_at + 1.0
		_pour(village, index, 0)
		_check(actor.has_node("DrinkCheck"), "a later visit is possible")
		village.window_lifecycle.focused = false
		village.game_seconds += 0.6
		habits.tick(village)
		_check(not actor.has_node("DrinkCheck") and actor.sprite.self_modulate.a == 1.0, "hide while away")
		village.window_lifecycle.focused = true
		village.game_seconds = patrol.ready_at + 1.0
		_pour(village, index, 0)
		actor.position.x += 16.0
		habits.tick(village)
		_check(not actor.has_node("DrinkCheck") and actor.sprite.self_modulate.a == 1.0, "restore upon moving")
		village.game_seconds = patrol.ready_at + 1.0
		_place_for_habit(village, index, "river_lookout")
		var soup: Dictionary = Catalog.by_resident.kurimanju[3]
		var submitted := client.submitted
		_check(soup.key == "clam_soup" and habits._start(actor, village.resident_states[index], soup,
			village.game_seconds), "soup motion starts")
		village.game_seconds += Rules.duration(soup) - 0.8
		habits.tick(village)
		village.game_seconds += 0.6
		habits.tick(village)
		_check(client.submitted == submitted and not actor.has_node("DrinkCheck"), "clam soup never prompts a visit")
		_pour(village, index, 0)
		_check(actor.has_node("DrinkCheck"), "officer present before session")
		village.live_sessions.on_connection(true)
		village.live_sessions.on_snapshot([])
		village.live_sessions.preferences["codex:" + SESSION] = index
		_session(village, false)
		_check(not actor.has_node("DrinkCheck") and actor.sprite.self_modulate.a == 1.0, "release for live work")
		_session(village, true)
	_dispose(village)
	print("IDLE DRINK CHECK: %s (%d/%d)" % ["PASS" if failures == 0 else "FAIL", checks - failures, checks])
	quit(int(failures > 0))


func _pour(village: Node, index: int, choice: int) -> void:
	var habits: RefCounted = village.resident_habits
	habits.cancel("kurimanju")
	_place_for_habit(village, index, "rest")
	var state: Dictionary = village.resident_states[index]
	state.remaining = 20.0
	var actor: Node2D = village.resident_nodes[index]
	actor.show_cue("", 0.0)
	var cup: Dictionary = Catalog.HABITS.kurimanju
	var start: float = village.game_seconds
	_check(habits._start(actor, state, cup, start), "actual drinking motion starts")
	village.game_seconds = start + Rules.duration(cup) - 1.10
	habits.tick(village)
	_check(not actor.has_node("DrinkCheck") and (choice < 0 or village.resident_qwen._offers.has("drink_check")),
		"the permit request waits until after the sip")
	if choice >= 0:
		var prompt: String = village.resident_qwen.question
		_check(Catalog.profiles.kurimanju.personality in prompt and state.action in prompt
			and cup.key in prompt and "alone" not in prompt, "the officer sees the current activity and character")
		village.resident_qwen.reply(choice)
	village.game_seconds = start + Rules.duration(cup) - 0.15
	habits.tick(village)
