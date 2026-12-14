extends "res://tests/test_idle_armor_requests_world.gd"

const Encounters := preload("res://scripts/idle_game/idle_pair_encounters.gd")
const PAIRS := "res://data/idle_game/pair_encounters.json"


class History:
	var row: Dictionary
	var count: int

	func pair(first: String, second: String) -> Dictionary:
		return row if first in row.ids and second in row.ids and first != second else {}

	func shared_count(_first: String, _second: String) -> int:
		return count


class Meeting extends Node:
	var resident_nodes: Array
	var resident_states: Array
	var live_requests := {}
	var live_releases := {}
	var pair_session := {}
	var relationships := History.new()


func _run() -> void:
	var world := _spawn()
	var meeting := Meeting.new()
	meeting.resident_nodes = world.resident_nodes
	meeting.resident_states = world.resident_states
	var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PAIRS))
	var seen := {}
	for row: Dictionary in content.pairs:
		var ids: Array = row.ids.duplicate()
		ids.sort()
		var key := ",".join(ids)
		_check(not seen.has(key) and ids[0] != ids[1] and row.encounters.size() == 2, key + " has two unique meeting variants")
		seen[key] = true
		meeting.relationships.row = row
		var indices: Array = row.ids.map(func(id): return meeting.resident_nodes.find_custom(func(a): return a.character_id == id))
		for index: int in indices:
			meeting.resident_states[index].phase = "pair_act"
			meeting.resident_states[index].remaining = 14.0
			meeting.resident_nodes[index].visible = true
		for count in 2:
			meeting.relationships.count = count
			var order := indices.duplicate()
			if count == 1:
				order.reverse()
			meeting.pair_session = {"action": "friend", "phase": "act", "indices": order}
			var scene: Dictionary = row.encounters[count]
			Encounters.tick(meeting, 2.5)
			_check(not meeting.pair_session.has("speaker"), "generic greeting completes before the exchange")
			for turn in 2:
				var actor: Node2D = meeting.resident_nodes[indices[turn]]
				var origin := actor.position
				Encounters.tick(meeting, .2 if turn == 0 else Encounters.TURN_SECONDS)
				var line: Dictionary = meeting.pair_session.get("speaker", {})
				var pose: Sprite2D = actor.get_node_or_null("PairEncounterPose")
				_check(line.get("actor") == actor and actor.cue_label.text == scene.lines[turn]
					and line.get("motion", {}).get("key") == scene.motions[turn]
					and Encounters.Timing.duration(line.motion) <= Encounters.TURN_SECONDS
					and is_instance_valid(pose) and pose.texture != null and actor.position == origin,
					"%s speaks and moves as %s, independent of invitation order" % [actor.character_id, scene.motions[turn]])
			Encounters.tick(meeting, Encounters.TURN_SECONDS)
			_check(indices.all(func(i): return not meeting.resident_nodes[i].has_node("PairEncounterPose") \
				and meeting.resident_nodes[i].sprite.self_modulate.a == 1.0), "both original sprites restored")
	var relationships: Dictionary = preload("res://data/idle_game/resident_relationships.json").data
	for key: String in relationships:
		_check(seen.has(key.replace("+", ",")) == ("visit" in relationships[key].v2_activities),
			key + " only authored visits have private dialogue")
	_check(not seen.has("kani,rakko") and not seen.has("momonga,rakko"),
		"passing by Rakko does not establish a new pupil")
	var pair: Array = meeting.pair_session.indices
	meeting.pair_session = {"action": "shared_meal", "phase": "act", "indices": pair}
	Encounters.tick(meeting, Encounters.TURN_SECONDS)
	_check(not meeting.pair_session.has("speaker"), "a meal keeps the original utensils and animation")
	meeting.pair_session.action = "friend"
	Encounters.tick(meeting, Encounters.TURN_SECONDS)
	var speaker: Node2D = meeting.pair_session.speaker.actor
	speaker.show_cue("승인 필요", 1.5)
	meeting.live_requests[pair[0]] = {}
	Encounters.tick(meeting, .1)
	_check(not speaker.has_node("PairEncounterPose") and speaker.sprite.self_modulate.a == 1.0
		and speaker.cue_label.text == "승인 필요", "AI request preempts both partners without stealing its cue")
	meeting.free()
	_dispose(world)
	print("PAIR ENCOUNTERS: %d/%d" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)
