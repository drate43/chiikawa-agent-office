extends SceneTree

const Voice := preload("res://scripts/rules/idle_resident_voice.gd")
const Catalog := preload("res://scripts/idle_game/idle_resident_habit_catalog.gd")
const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)


func _run() -> void:
	var world := SCENE.instantiate()
	world.save_path = "/private/tmp/voice-test-%d.json" % OS.get_process_id()
	world.settings_path = world.save_path + ".cfg"
	world.live_bridge_enabled = false
	root.add_child(world)
	world.set_process(false)
	_check(Voice.LINES.size() == Catalog.profiles.size(), "Every resident has a voice")
	for id: String in Catalog.profiles:
		var lines: Dictionary = Voice.LINES[id]
		for key: String in Voice.LINES.chiikawa:
			var text := Voice.line(id, key)
			_check(lines.has(key) and not text.is_empty(), id + " missing " + key)
			if id in ["usagi", "chiikawa", "kurimanju"]:
				_check(text.length() <= 8, id + " should not narrate " + key)
			_check("캬아" not in text, "Drink reaction leaked into " + key)
		for action: String in world.content.activities:
			_check(lines.has(Voice.ALIASES.get(action, action)), "Missing arrival for " + action)
		for action in ["friend", "shared_meal", "shared_shade", "snack_basket", "tidy_basket", "garden_flower", "garden_berry"]:
			_check(lines.has(action + "_reply") and Voice.line(id, action, true) == lines[action + "_reply"], id + " missing reply " + action)
	var chi: int = world.resident_states.find_custom(func(s): return s.id == "chiikawa")
	var usa: int = world.resident_states.find_custom(func(s): return s.id == "usagi")
	world._start_exploration_greeting(usa, chi)
	_check(world.resident_nodes[usa].cue_label.text == "우나!", "Usagi calls out")
	_check(world.resident_nodes[chi].cue_label.text == "응…!", "Chiikawa replies softly")
	var speaker: Node2D = world.resident_nodes[usa]
	var cue: Label = speaker.cue_label
	speaker.place_safe_labels(0, 31)
	var room := Rect2(speaker.global_position + cue.position, cue.size).grow(3.0)
	var occupied: Array[Rect2] = []
	world._place_resident_labels(speaker, occupied, room, 0, false, false)
	_check(cue.self_modulate.a > 0.0 and speaker.name_label.self_modulate.a == 0.0 and occupied.size() == 1,
		"Usagi's reply stays readable when only a single bubble fits")
	speaker.show_cue("", 0.0)
	occupied.clear()
	world._place_resident_labels(speaker, occupied, room.grow(150.0), 0, false, false)
	_check(speaker.name_label.self_modulate.a > 0.0, "name returns after speech")
	for motion in Catalog.profiles.kurimanju.motions:
		var allowed: Array = {"cup":[5,6], "sausage_sip":[8,9], "stump_snack":[8,9]}.get(motion.key, [])
		_check(motion.cues.keys() == allowed, "Only an actual sip ends with a sigh")
		for index: int in allowed:
			_check(motion.cues[index] == "캬아~", "Exhale follows the sip")
	var pairs: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/pair_encounters.json")).pairs
	for pair: Dictionary in pairs:
		var slot: int = pair.ids.find("kurimanju")
		if slot < 0:
			continue
		for scene in pair.encounters:
			for word in ["하아", "캬아", "크으"]:
				_check(word not in scene.lines[slot], "No drinking cue in a roadside greeting")
	world.queue_free()
	await process_frame
	print("Resident voices: ", Voice.LINES.size(), " residents, ", Voice.LINES.chiikawa.size(), " contexts, ", failures, " failures")
	quit(1 if failures else 0)
