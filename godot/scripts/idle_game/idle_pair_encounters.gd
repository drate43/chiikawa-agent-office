extends RefCounted

# The pair owns both residents already. Reuse their own pose sheets without
# creating walkers, changing the route, or advancing friendship a second time.
const Habits := preload("res://scripts/idle_game/idle_resident_habits.gd")
const Catalog := preload("res://scripts/idle_game/idle_resident_habit_catalog.gd")
const Timing := preload("res://scripts/rules/idle_resident_habit_rules.gd")
const Geometry := preload("res://scripts/frame_geometry.gd")
const Voice := preload("res://scripts/rules/idle_resident_voice.gd")
const QwenRules := preload("res://scripts/rules/idle_qwen_rules.gd")
const Needs := preload("res://scripts/rules/idle_resident_rules.gd")
const Breaks := preload("res://data/idle_game/pair_encounters.json")
const COFFEE := preload("res://assets/candidates/ambient_shisa_coffee_20261031/sheet.png")
const CHOICE_ID := "encounter"
const GREETING_SECONDS := 2.6
const TURN_SECONDS := 3.2


static func greeting(speaker: String, listener: String, action: String, reply: bool) -> String:
	if speaker == "hachiware" and listener == "rakko" and action == "friend":
		return "선생님, 안녕하세요!" if reply else "앗, 선생님!"
	if speaker == "hachiware" and listener in ["rakko", "kurimanju"]:
		if action == "snack_basket":
			return "감사합니다!" if reply else "같이 드실래요?"
		if action == "shared_shade":
			return "네, 시원하네요!" if reply else "좀 쉬어 갈까요?"
	if speaker == "hachiware" and listener == "kani" and action == "friend":
		return "안녕하세요!"
	if speaker == "kani" and listener in ["chiikawa", "hachiware"] and action == "friend":
		return "…안녕하세요."
	return Voice.line(speaker, action, reply)


# A single invitation owns the actors. Decide while they greet, before either line is shown.
static func prepare(world: Node, first: String, second: String) -> void:
	var pair: Dictionary = world.pair_session
	if not pair.get("memory", {}).is_empty() or pair.get("picnic", false):
		return
	var row: Dictionary = {}
	if pair.action == "friend" and Needs.share_activity(first, second, "visit"):
		row = world.relationships.pair(first, second)
	elif pair.action in ["shared_shade", "snack_basket"] and Needs.share_activity(first, second, pair.action):
		for entry: Dictionary in Breaks.data.breaks:
			if first in entry.ids and second in entry.ids:
				row = entry
				break
	if row.is_empty():
		return
	pair.dialogue = row
	pair.choice_context = [first, second, pair.action, world.game_seconds]


static func _ask(world: Node, pair: Dictionary) -> void:
	var client: RefCounted = world.resident_qwen
	if pair.has("asked") or not world.settings.resident_qwen or not client.available(CHOICE_ID):
		return
	var row: Dictionary = pair.dialogue
	var a: String = row.ids[0]
	var b: String = row.ids[1]
	var places := {"friend": "산책 중 만남", "shared_shade": "둘이 그늘에서 쉬는 중", "snack_basket": "간식 바구니 앞"}
	var lines := PackedStringArray([
		"Choose the next exchange for these two residents, using their roles and current location.",
		a + ": " + Catalog.profiles[a].personality, b + ": " + Catalog.profiles[b].personality,
		QwenRules.relationship_fact(a, b), "%s. Previous outings together: %d." % [places[pair.action], world.relationships.shared_count(a, b)]])
	var options: Array[String] = []
	for scene: Dictionary in row.encounters:
		var intro := "쿠리만쥬가 자기 캔을 한 모금 마신 뒤. " if scene.get("before") == "cup" else ""
		lines.append("%s. %s%s: %s / %s: %s" % ["ABCDE"[options.size()], intro, a, scene.lines[0], b, scene.lines[1]])
		options.append(str(options.size()))
	client.submit(CHOICE_ID, pair.choice_context, options, b, "\n".join(lines))
	pair.asked = true


static func _select(world: Node, pair: Dictionary) -> void:
	var row: Dictionary = pair.dialogue
	var count: int = world.relationships.shared_count(row.ids[0], row.ids[1])
	var pick: int = count % row.encounters.size()
	if pair.erase("asked"):
		var client: RefCounted = world.resident_qwen
		var reply: Dictionary = client.take(CHOICE_ID)
		if world.settings.resident_qwen and reply.get("context") == pair.choice_context and reply.get("partner") == row.ids[1] \
				and reply.get("action") in reply.get("actions", []) and int(reply.action) < row.encounters.size():
			pick = int(reply.action)
			client.encounter_accepted += 1
			client.accepted += 1
			print_verbose("Encounter Qwen selected %s / %s / %s" % [row.ids, pair.action, row.encounters[pick].motions])
	pair.scene = row.encounters[pick]


static func tick(world: Node, delta: float) -> void:
	var pair: Dictionary = world.pair_session
	if pair.get("phase") != "act" or (pair.get("action") != "friend" and not pair.has("dialogue")):
		return
	var indices: Array = pair.indices
	for index: int in indices:
		if world.live_requests.has(index) or world.live_releases.has(index):
			pair.erase("memory_spoken")
			clear(world)
			return
	if pair.get("exchange_done", false):
		return
	var memory: Dictionary = pair.get("memory", {})
	if not memory.is_empty() and (not world.observing_enabled or not world.window_lifecycle.focused \
			or (DisplayServer.get_name() != "headless" and not DisplayServer.window_can_draw())):
		clear(world)
		return
	for index: int in indices:
		if world.resident_states[index].phase != "pair_act" or world.resident_states[index].remaining <= delta:
			clear(world)
			return
	pair.exchange_elapsed = float(pair.get("exchange_elapsed", 0.0)) + delta
	var time := float(pair.exchange_elapsed) - GREETING_SECONDS
	if time < 0.0:
		if pair.has("dialogue"):
			_ask(world, pair)
		return
	if pair.has("dialogue") and not pair.has("scene"):
		# Finish an existing basket gesture before taking over the same sprite.
		if pair.action == "snack_basket":
			var active: Dictionary = world.resident_habits._active
			if active.get("action") == "snack_basket":
				if active.id == "kurimanju":
					pair.saw_drink = true
				pair.exchange_elapsed = GREETING_SECONDS
				return
		_select(world, pair)
	if pair.get("picnic", false):
		_play_song(world, pair, time)
		return
	var intro: bool = not pair.get("saw_drink", false) and pair.get("scene", {}).get("before") == "cup"
	var turn := int(time / TURN_SECONDS) - int(intro)
	if pair.get("speaker_turn") != turn:
		# A hidden speaker or a skipped turn cannot finish the remembered exchange.
		if not memory.is_empty() and turn > 0:
			if not pair.has("speaker") or pair.speaker_turn != turn - 1:
				clear(world)
				return
			if turn == 2:
				pair.memory_spoken = true
		if turn >= 2:
			clear(world)
			return
		_finish_line(pair)
		pair.speaker_turn = turn
		var first := String(world.resident_states[indices[0]].id)
		if not memory.is_empty():
			var speaker: int = indices[0] if memory.ids[turn] == first else indices[1]
			_begin_line(pair, world.resident_nodes[speaker], memory.lines[turn], "")
			return
		var second := String(world.resident_states[indices[1]].id)
		var definition: Dictionary = pair.get("dialogue", world.relationships.pair(first, second))
		if definition.get("encounters", []).is_empty():
			clear(world)
			return
		var count: int = world.relationships.shared_count(first, second)
		var scene: Dictionary = pair.get("scene", definition.encounters[count % definition.encounters.size()])
		var id: String = "kurimanju" if turn < 0 else definition.ids[turn]
		var actor: Node2D = world.resident_nodes[indices[0] if id == first else indices[1]]
		if turn < 0:
			_begin_line(pair, actor, "", "cup")
		else:
			_begin_line(pair, actor, scene.lines[turn], scene.motions[turn])
	var line: Dictionary = pair.get("speaker", {})
	if is_instance_valid(line.get("pose")):
		var beat := Timing.beat_index(line.motion, time - (turn + int(intro)) * TURN_SECONDS)
		if beat < 0:
			_restore_pose(line)
		else:
			line.pose.texture = line.frames[beat].texture
			if turn < 0:
				var cue: String = line.frames[beat].cue
				if cue != line.text:
					line.text = cue
					line.actor.show_cue(cue, 0.6)


# Start a phrase once, then advance each friend's own motion on the same clock.
# Neither the listener's reaction nor the reply can replace the guitar sprite.
const SONG := {
	"hachiware": ["guitar", 0.0, 4, "♪"],
	"chiikawa": ["little_dance", 1.3, 3, "와아…♪"],
	"usagi": ["usagi_dance", 3.0, 2, "우라!"],
}


static func _play_song(world: Node, group: Dictionary, elapsed: float) -> void:
	if not group.has("voices"):
		group.voices = {}
	for index: int in group.indices:
		var actor: Node2D = world.resident_nodes[index]
		var part: Array = SONG[actor.character_id]
		var local := elapsed - float(part[1])
		if local < 0:
			continue
		if not group.voices.has(index):
			var voice := {}
			_begin_line(voice, actor, part[3], part[0], true)
			group.voices[index] = voice
		var line: Dictionary = group.voices[index].get("speaker", {})
		if not is_instance_valid(line.get("pose")):
			continue
		var cycle := Timing.duration(line.motion)
		if local >= cycle * int(part[2]):
			_finish_line(group.voices[index])
			actor.play_action("friend", world.resident_nodes[group.performer].position - actor.position if index != group.performer else Vector2.DOWN)
		else:
			var beat := Timing.beat_index(line.motion, fmod(local, cycle))
			line.pose.texture = line.frames[beat].texture
	if elapsed >= 8.6 and not group.has("encore"):
		world.resident_nodes[group.performer].show_cue("한 번 더 할까?", 2.3)
		group.encore = true


static func _begin_line(pair: Dictionary, actor: Node2D, text: String, motion_key: String, full_cycle := false) -> void:
	if not actor.visible or not actor.sprite.visible or actor.sprite.self_modulate.a <= 0.0:
		return
	actor.show_cue(text, 2.4)
	var line := {"actor": actor, "text": text}
	pair.speaker = line
	if motion_key.is_empty():
		return
	if motion_key == "coffee" and actor.character_id == "shisa":
		var images := []
		var beats := []
		for column in [0, 1, 2, 3]:
			images.append({"texture": Habits.RoomPoses.tile_for(COFFEE, column)})
			beats.append(["coffee", column, 0.6])
		_show_pose(line, {"key": "coffee", "beats": beats}, images, actor.standing_scale, Vector2(80, 130))
		return
	for motion: Dictionary in Catalog.by_resident.get(actor.character_id, []):
		var listening: bool = motion_key == "listen" and motion.key == "deep_breath"
		if motion.key != motion_key and not listening:
			continue
		# At a break Shisa can open the exam book with the tutor, never serve a ramen order.
		if motion_key != "study" and not motion.actions.any(func(place): return place in ["rest", "meadow_rest", "east_walk", "event_walk"]):
			continue
		var sequence := motion
		if listening:
			sequence = motion.duplicate()
			sequence.key = "listen"
			sequence.beats = [motion.beats[0], motion.beats[1], motion.beats[2], motion.beats[4], motion.beats[7]]
		elif not full_cycle and motion.has("sheet") and motion.beats.size() > Habits.PERSONAL_COUNT and Timing.duration(motion) > TURN_SECONDS:
			sequence = motion.duplicate()
			sequence.beats = motion.beats.slice(0, Habits.PERSONAL_COUNT)
		var frames := Habits.frames_for(sequence, actor.sprite.sprite_frames, false)
		if frames.is_empty():
			return
		var sheet := motion.has("sheet")
		var scale: float = actor.standing_scale / 2.0 if sheet else actor.animation_scale(motion.beats[0][0])
		var pivot := Geometry.FOOT_PIVOT * (2.0 if sheet else 1.0)
		_show_pose(line, sequence, frames, scale, pivot)
		return


static func _show_pose(line: Dictionary, sequence: Dictionary, frames: Array, scale: float, pivot: Vector2) -> void:
	var actor: Node2D = line.actor
	var pose := Sprite2D.new()
	pose.name = "PairEncounterPose"
	pose.texture = frames[0].texture
	pose.scale = Vector2.ONE * scale
	pose.position = (pose.texture.get_size() * 0.5 - pivot) * scale + Vector2(0, Geometry.AGENT_GROUND_SINK)
	actor.add_child(pose)
	line.merge({"motion": sequence, "frames": frames, "pose": pose, "alpha": actor.sprite.self_modulate.a})
	actor.sprite.self_modulate.a = 0.0


static func _finish_line(pair: Dictionary) -> void:
	var line: Dictionary = pair.get("speaker", {})
	pair.erase("speaker")
	if not is_instance_valid(line.get("actor")):
		return
	var actor: Node2D = line.actor
	_restore_pose(line)
	if actor.cue_label.text == line.text:
		actor.show_cue("")


static func _restore_pose(line: Dictionary) -> void:
	if is_instance_valid(line.get("pose")):
		line.actor.sprite.self_modulate.a = line.alpha
		line.pose.free()
		line.erase("pose")


static func clear(world: Node) -> void:
	if world.pair_session.erase("asked"):
		world.resident_qwen.take(CHOICE_ID)
	for voice: Dictionary in world.pair_session.get("voices", {}).values():
		_finish_line(voice)
	world.pair_session.erase("voices")
	_finish_line(world.pair_session)
	world.pair_session.exchange_done = true
