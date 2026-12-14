extends "res://tests/test_idle_armor_requests_world.gd"

const Profiles := preload("res://scripts/idle_game/idle_resident_habit_catalog.gd")

class Local extends "res://scripts/idle_game/idle_local_qwen.gd":
	var question := ""

	func submit(id: String, context: Array, actions: Array[String], partner: String, prompt: String) -> void:
		submitted += 1
		question = prompt
		_inflight = {"id": id, "seq": submitted, "context": context, "actions": actions,
			"partner": partner, "sent": Time.get_ticks_msec()}
		_offers[id] = submitted

	func choose(action: String) -> void:
		_receive({"seq": submitted, "index": _inflight.actions.find(action)})


func _run() -> void:
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	var w := _spawn()
	var ai := Local.new()
	w.resident_qwen = ai
	w.settings.resident_qwen = true
	ai.ready = true
	w.environment_elapsed_offset = 550.0
	w._update_environment()
	w._open_venue_panel()
	for i in w.resident_states.size():
		var state: Dictionary = w.resident_states[i]
		var actor: Node2D = w.resident_nodes[i]
		var slot: String = "pose/" + state.id
		state.phase = "act"
		state.remaining = 12.0
		state.action = "home"
		state.session = "PRIVATE_INPUT"
		w.pose_choice.tick(w, i)
		_check(ai._inflight.is_empty(), state.id + " cannot sleep at a home marker without entering")
		state.phase = "travel"
		state.goal_id = w.content.residents[i].home_node
		actor.position = w.path_graph.get_point_position(state.goal_id)
		state.position = actor.position
		state.route = PackedVector2Array([actor.position])
		state.route_index = 0
		w._tick_resident(i, STEP)
		w.venue_selector.select(i + 1)
		w._refresh_venue_panel()
		w._tick_resident(i, STEP)
		_check(ai._inflight.get("id") == slot and ai.question.contains(Profiles.profiles[state.id].personality)
			and ai.question.contains("night") and not ai.question.contains("PRIVATE_INPUT"), state.id + " private bedroom decision")
		var sleep_now: bool = i % 2 == 0
		ai.choose("sleep" if sleep_now else "awake")
		w._tick_resident(i, STEP)
		_check(w.pose_choice.sleeping(w, i) == sleep_now and not actor.visible and not w.venue_actors.is_empty()
			and (w.venue_actors[0].animation == actor.sleep_animation()) == sleep_now,
			state.id + " room displays the selected posture")
		w._finish_action(i)
		state.action = "rest"
		state.remaining = 8.0
		actor.play_action("leisure", Vector2.DOWN)
		w._tick_resident(i, STEP)
		_check(ai._inflight.get("id") == slot and "sleep" not in ai._inflight.actions
			and "mat" not in ai._inflight.actions, state.id + " outdoor decisions exclude lying down")
		ai.choose("stay")
		w._tick_resident(i, STEP)
		_check(actor.sprite.animation.begins_with("idle_"), state.id + " upright outdoors")
		state.phase = "recover"
		w.pose_choice.tick(w, i)
	_check(ai.pose_accepted == w.resident_states.size() * 2, "only applied decisions count")
	var before := ai.pose_accepted
	var first: Dictionary = w.resident_states[0]
	first.phase = "act"
	w.pose_choice.tick(w, 0)
	ai.choose("homeward")
	w.live_requests[0] = {}
	w.pose_choice.tick(w, 0)
	w.live_requests.clear()
	_check(ai.pose_accepted == before and not ai.has_reply("pose/" + first.id), "live request cancels the pending pose")
	w.pose_choice.tick(w, 0)
	ai.choose("homeward")
	w.resident_nodes[0].position += Vector2(30, 0)
	w.pose_choice.tick(w, 0)
	_check(ai.pose_accepted == before, "motion during inference invalidates the pose")
	first.action = "work"
	first.work_variant_started = false
	first.remaining = w._duration("work") - 1.5
	w.pose_choice.tick(w, 0)
	ai.choose("work_hard")
	w._tick_resident(0, 0.6)
	_check(w.resident_nodes[0].current_action == "work_hard", "chosen work gesture is played")
	for i in 2:
		var state: Dictionary = w.resident_states[i]
		state.action = "rest"
		state.phase = "act"
		state.remaining = 10.0
		state.goal_id = w.content.activities.rest.sleep_bays[i]
		w.resident_nodes[i].position = w.path_graph.get_point_position(state.goal_id)
		w.resident_nodes[i].play_action("leisure", Vector2.DOWN)
	for i in 2:
		w.pose_choice.tick(w, i)
		_check(ai._inflight.get("actions", []).has("mat"), "a real pair of mats is available")
		ai.choose("mat")
		w.pose_choice.tick(w, i)
		_check(first.night_mat_sleeping == (i == 1), "both residents must opt in")
	_check(w.resident_nodes[0].current_action == "sleep" and w.resident_nodes[1].current_action == "sleep",
		"both actors lie down only after consent on separate bedding")
	_dispose(w)
	print("IDLE POSE QWEN: %d/%d" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)
