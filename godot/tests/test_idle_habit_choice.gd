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


var client := Fixture.new()


func _run() -> void:
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	var village := _habit_world()
	var habits: RefCounted = village.resident_habits
	village.resident_qwen = client
	client.ready = true
	village.settings.resident_qwen = true
	var stops := {"kurimanju": "rest", "chiikawa": "rest", "hachiware": "rest", "shisa": "exam_study",
		"kani": "bookshop_visit", "rakko": "rest", "usagi": "east_walk", "momonga": "river_lookout"}
	for id: String in stops:
		var counted := client.accepted
		var recent: String = Catalog.HABITS[id].key
		habits._last_key[id] = recent
		_prepare(village, id, stops[id])
		_check(client._inflight.get("id") == "habit/" + id and habits._active.is_empty(),
			id + " offers a gesture before playback")
		if client._inflight.is_empty():
			continue
		var actions: Array = client._inflight.actions
		_check(client.question.contains(Catalog.profiles[id].personality) and client.question.contains(stops[id])
			and client.question.contains("Last gesture: " + recent), id + " uses profile, place and memory")
		_check(actions.size() >= 2 and actions.size() <= 5 and not actions.has("waiting"),
			id + " offers a bounded set")
		var pick := 0 if actions.has("defer") else 1
		client.reply(pick)
		habits.tick(village)
		_check(habits._active.get("habit", {}).get("key") == actions[pick] and client.accepted == counted + 1
			and client.habit_accepted == client.accepted, id + " plays the selected motion and counts it once")
		habits.cancel(id)
	_check(client.accepted == 8, "each of the eight residents ran a selected motion")
	_test_fallbacks(village, habits)
	_dispose(village)
	print("IDLE HABIT CHOICE: %s (%d/%d)" % ["PASS" if failures == 0 else "FAIL", checks - failures, checks])
	quit(int(failures > 0))


func _prepare(village: Node, id: String, action: String) -> void:
	var habits: RefCounted = village.resident_habits
	for state: Dictionary in village.resident_states:
		state.phase = "recover"
		village.resident_nodes[_index(village, state.id)].visible = state.id == id
	habits.cancel(id)
	habits.ready_at.clear()
	village.game_seconds += 10.0
	var index := _index(village, id)
	_place_for_habit(village, index, action)
	village.resident_nodes[index].show_cue("", 0.0)
	village.resident_states[index].remaining = 20.0
	habits.tick(village)
	village.game_seconds += Rules.MIN_IDLE_SECONDS + 0.1
	habits.tick(village)


func _test_fallbacks(village: Node, habits: RefCounted) -> void:
	var count := client.accepted
	_prepare(village, "shisa", "exam_study")
	_check(client._inflight.get("actions") == ["study", "defer"], "single motion offers a choice to abstain")
	var asked := client.submitted
	client.reply(1)
	habits.tick(village)
	village.game_seconds += 1.0
	habits.tick(village)
	_check(habits._active.is_empty() and client.submitted == asked, "a pass holds only for the same stop")
	_prepare(village, "shisa", "exam_study")
	client.reply(0)
	village.resident_states[_index(village, "shisa")].remaining = 0.3
	habits.tick(village)
	_check(habits._active.is_empty() and client.available("habit/shisa"), "reject an expired motion")
	_prepare(village, "shisa", "exam_study")
	habits.cancel("shisa")
	client.reply(0)
	_check(client.available("habit/shisa"), "cancelled requests cannot affect a later visit")
	client._inflight = {"id": "routine"}
	_prepare(village, "shisa", "exam_study")
	_check(habits._active.is_empty(), "briefly yield to the busy worker")
	client._inflight.clear()
	habits.tick(village)
	_check(client._inflight.get("id") == "habit/shisa", "retry the same stop when the worker frees up")
	habits._choice._sent -= client.RESPONSE_MS + 1
	habits.tick(village)
	_check(habits._active.get("id") == "shisa", "timeout returns to the authored rotation")
	client.reply(0)
	habits.cancel("shisa")
	village.settings.resident_qwen = false
	_prepare(village, "shisa", "exam_study")
	_check(habits._active.get("id") == "shisa" and client.available("habit/shisa"),
		"disabling the model keeps normal behavior")
	_check(client.accepted == count and client.habit_accepted == count, "only applied gestures count")
