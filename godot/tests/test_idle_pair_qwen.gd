extends "res://tests/test_idle_relationship_world.gd"

const Meeting := preload("res://scripts/idle_game/idle_pair_encounters.gd")


class Choices extends "res://scripts/idle_game/idle_local_qwen.gd":
	var last_prompt := ""

	func submit(id: String, context: Array, actions: Array[String], partner: String, prompt: String) -> void:
		submitted += 1
		last_prompt = prompt
		_inflight = {"id": id, "seq": submitted, "context": context, "actions": actions,
			"partner": partner, "sent": Time.get_ticks_msec()}
		_offers[id] = submitted


func _break(world: Node, ids: Array, action: String) -> void:
	var indices: Array = ids.map(func(id): return _index(world, id))
	world.pair_session = {"action": action, "indices": indices}
	for index: int in indices:
		world.resident_nodes[index].visible = true
		world.resident_states[index].action = action
		world.resident_states[index].phase = "pair_arrived"
	world._start_pair(indices[0], indices[1])


func _run() -> void:
	var w := _spawn()
	var q := Choices.new()
	q.ready = true
	w.resident_qwen = q
	w.settings.resident_qwen = true
	for row: Dictionary in ENCOUNTERS.data.pairs:
		_meet(w, row.ids)
		Meeting.tick(w, 0.1)
		_check(q.last_prompt.contains(row.ids[0]) and q.last_prompt.contains(row.ids[1])
			and q.last_prompt.contains(row.encounters[1].lines[0]), "only this pair's lines are offered")
		q._receive({"seq": q.submitted, "index": 1})
		Meeting.tick(w, 2.6)
		_check(w.pair_session.speaker.text == row.encounters[1].lines[0], "model overrides first visit order")
		w._cancel_pair()
	_check(q.encounter_accepted == 7, "one selected exchange for each of the seven visiting pairs")
	_break(w, ["kurimanju", "shisa"], "shared_shade")
	Meeting.tick(w, 0.1)
	_check(q.last_prompt.contains("자격시험") and q.last_prompt.contains("커피"), "both roles provided")
	q._receive({"seq": q.submitted, "index": 1})
	Meeting.tick(w, 2.6)
	_check(w.pair_session.speaker.actor.character_id == "kurimanju" and w.pair_session.speaker.motion.key == "cup", "only Kurimanju drinks first")
	Meeting.tick(w, 3.2)
	_check(w.pair_session.speaker.actor.character_id == "shisa" and w.pair_session.speaker.motion.key == "coffee"
		and w.pair_session.speaker.frames.size() == 4, "Shisa brings coffee after the sip")
	Meeting.tick(w, 3.2)
	_check(w.pair_session.speaker.motion.key == "listen", "no second sip or exhale after coffee")
	w._cancel_pair()
	_break(w, ["shisa", "kurimanju"], "shared_shade")
	Meeting.tick(w, 0.1)
	q._receive({"seq": q.submitted, "index": 0})
	Meeting.tick(w, 2.6)
	_check(w.pair_session.speaker.motion.key == "study" and w.pair_session.speaker.text.contains("자격시험"), "book and qualification question")
	_check(w.pair_session.speaker.pose.texture.get_size() == Vector2(128, 128), "village keeps the town scale, not the four-times room sheet")
	w._cancel_pair()
	_break(w, ["hachiware", "kurimanju"], "shared_shade")
	Meeting.tick(w, 0.1)
	_check(q.last_prompt.contains("자격증") and not q.last_prompt.contains("커피"), "Hachiware's distinct question")
	w._cancel_pair()
	q._receive({"seq": q.submitted, "index": 0})
	_check(q.available(Meeting.CHOICE_ID), "a cancelled invitation cannot consume the next reply")
	_break(w, ["hachiware", "kurimanju"], "shared_shade")
	Meeting.tick(w, 0.1)
	q._receive({"seq": q.submitted, "index": 0})
	Meeting.tick(w, 2.6)
	Meeting.tick(w, 3.2)
	_check(w.pair_session.speaker.actor.character_id == "hachiware" and w.pair_session.speaker.text.contains("자격증"), "question after a real sip")
	var speaker: Node2D = w.pair_session.speaker.actor
	w.live_requests[_index(w, "hachiware")] = {}
	Meeting.tick(w, 0.1)
	_check(not speaker.has_node("PairEncounterPose") and not w.pair_session.has("speaker"), "work ends the exchange")
	w._cancel_pair()
	_dispose(w)
	print("PAIR QWEN: %d/%d" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)
