extends "res://tests/test_idle_resident_habits_world.gd"

const Player := preload("res://scripts/idle_game/idle_resident_habits.gd")
const Room := preload("res://scripts/idle_game/idle_ramen_room.gd")
var played := 0


func _run() -> void:
	var old_weather := OS.get_environment("CHIIKAWA_WEATHER")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	var village := _habit_world()
	if not is_instance_valid(village):
		quit(1)
		return
	_test_settings()
	await _test_album(village)
	_dispose(village)
	await process_frame
	village = _habit_world()
	_test_outdoor_rotation(village)
	_dispose(village)
	await process_frame
	village = _habit_world()
	_test_shift(village)
	_dispose(village)
	await process_frame
	_check(played >= 24, "each resident can play three authored clips before personal sheets arrive")
	if "--require-motion-sheets" in OS.get_cmdline_user_args():
		_check(played == 36, "the full catalog including stump snack and dance is installed")
	OS.set_environment("CHIIKAWA_WEATHER", old_weather)
	print("IDLE RESIDENT HABITS ALBUM: %s (%d/%d, %d playable)" % [
		"PASS" if failures == 0 else "FAIL", checks - failures, checks, played])
	quit(1 if failures else 0)


func _test_settings() -> void:
	var keys := {}
	for id: String in Catalog.by_resident:
		var habits: Array = Catalog.by_resident[id]
		_check(habits.size() == {"usagi": 5, "kurimanju": 7}.get(id, 4) and habits.front() == Catalog.HABITS[id], id + " keeps the original habit")
		for habit: Dictionary in habits:
			var name: String = habit.key
			_check(not keys.has(name) and not habit.scene.is_empty() and not habit.note.is_empty(), name + " has its own entry")
			keys[name] = true
			_check(habit.cooldown == Catalog.HABITS[id].cooldown, name + " shares one resident cooldown")
			var state := {"id": id, "phase": "act", "action": habit.actions.front(), "remaining": 10.0}
			if state.action == "explore_walk":
				state.phase = "explore_pause"
			elif state.action == "snack_basket":
				state.phase = "pair_act"
			_check(Rules.choices(state, 10.0, 10.0, true).has(habit), name + " can start in the stated place")
			_check(Rules.choices(state, 10.0, 10.0, false).has(habit) != bool(habit.get("nearby_observer", false)),
				name + " checks for an audience when appropriate")
			state.remaining = Rules.duration(habit) + Rules.FINISH_MARGIN - 0.01
			_check(not Rules.choices(state, 10.0, 10.0, true).has(habit), name + " cannot overrun a short stay")
			state.remaining = 10.0
			for phase in ["travel", "live_act", "wake", "pair_gather", "explore_move"]:
				state.phase = phase
				_check(not Rules.eligible(state, true, true), name + " excludes " + phase)
			state.phase = "act"
			for activity in ["eat", "home", "pochette_visit", "shared_meal", "work", "cushion"]:
				state.action = activity
				_check(not Rules.eligible(state, true, true), name + " excludes " + activity)
	_check(keys.size() == 36, "all eight residents have separate choices")
	var dance: Dictionary = Catalog.by_resident.usagi.back()
	var columns: Array = dance.beats.map(func(beat: Array): return beat[1])
	_check(dance.key == "usagi_dance" and columns == range(12) + range(12) + range(12) + range(12)
		and is_equal_approx(Rules.duration(dance), 2.664), "Usagi repeats the grounded two-accent phrase four times")
	var missing := {"sheet": String(dance.sheet).get_basename() + "-absent.png"}
	_check(Player.frames_for(missing, null).is_empty(), "an unavailable optional sheet is skipped")


func _snapshot(village: Node) -> Array:
	return [village.game_snapshot(), village.game_seconds, village.journal.snapshot(), village.live_sessions.snapshot(),
		village.venue_visits.snapshot(), village.resident_habits.ready_at, village.resident_habits._last_key,
		village.armor_requests.snapshot(), FileAccess.get_md5(village.save_path)].duplicate(true)


func _test_album(village: Node) -> void:
	village.live_sessions.on_connection(true)
	village.live_sessions.on_snapshot([])
	village.live_sessions.preferences["codex:" + SESSION] = _index(village, "kurimanju")
	_session(village, false)
	village.album_button.pressed.emit()
	var prior := _snapshot(village)
	village.guide._tabs.get_child(1).pressed.emit()
	var book: VBoxContainer = village.guide._entries
	_check(book._portrait_buttons.size() == 8 and village.guide.page == 1, "the cast fits in the existing album")
	var fingerprints := {}
	for id: String in Catalog.by_resident:
		var actor: Node2D = village.resident_nodes[_index(village, id)]
		book._portrait_buttons[id].pressed.emit()
		_check(book._portrait_buttons[id].button_pressed and book._motion_buttons.size() >= 3, id + " is selectable")
		for habit: Dictionary in Catalog.by_resident[id]:
			var name: String = habit.key
			if habit.has("sheet"):
				var owner: String = {"usagi_dance":"usagi_dance", "stump_snack":"kurimanju_stump"}.get(name, id)
				_check(String(habit.sheet).get_file() == owner + ".png", name + " belongs to " + id)
			if habit.has("sheet") and not ResourceLoader.exists(habit.sheet):
				_check(not book._motion_buttons.has(name), id + " has no placeholder button")
				continue
			_check(book._motion_buttons.has(name), name + " has a playback control")
			if not book._motion_buttons.has(name):
				continue
			var source := Player.frames_for(habit, actor.sprite.sprite_frames)
			if (id == "rakko" and name == "parfait") or (id == "kurimanju" and name in ["nibble", "clam_soup", "shiitake"]):
				_check(source.size() == 8 and source.all(func(f): return f.texture.get_width() == 512),
					id + " uses the detailed sheet for every frame of " + name)
			var count := 48 if name == "usagi_dance" else 12 if habit.has("sheet") else 8
			_check(source.size() == count, name + " uses the complete sheet")
			book._motion_buttons[name].pressed.emit()
			_check(book._habit == habit and book._elapsed == 0.0 and book._motion_buttons[name].button_pressed,
				name + " starts from the first pose immediately")
			var signature := []
			for index in source.size():
				var shown: Texture2D = book._portrait.texture
				var image := shown.get_image()
				var frame_hash := hash(image.get_data())
				if habit.has("sheet"):
					var area := image.get_used_rect()
					var ground := int(Geometry.FOOT_PIVOT.y * 2)
					_check(area.position.x > 0 and area.end.x < image.get_width() and area.position.y > 0
						and area.end.y == ground,
						"%s beat %d has space around ears and tail, with the intended foot contact" % [name, index])
				signature.append(frame_hash)
				_check(frame_hash == hash(source[index].texture.get_image().get_data()) and book._cue.text == source[index].cue,
					"%s beat %d matches the world, including its cue" % [name, index])
				book._process(float(habit.beats[index][2]))
			_check(not fingerprints.has(signature) and not book.is_processing(), name + " finishes a distinct sequence")
			fingerprints[signature] = true
			book._replay()
			_check(book.is_processing() and book._elapsed == 0.0, name + " can play again")
			played += 1
	book._portrait_buttons.usagi.pressed.emit()
	if book._motion_buttons.has("usagi_dance"):
		_check(book._habit.key == "usagi_dance", "Usagi opens on the new dance")
	village.album_panel.hide()
	_check(not book.is_processing(), "closing the album pauses its independent clock")
	village.album_panel.show()
	_check(book.is_processing(), "opening resumes that same playback")
	for dimensions: Vector2i in [Vector2i(1440, 810), Vector2i(800, 500)]:
		root.size = dimensions
		village._layout_hud()
		for frame in 3:
			await process_frame
		var area: Rect2 = village.album_scroll.get_global_rect().grow(1)
		for button: Button in book._portrait_buttons.values() + book._motion_buttons.values():
			_check(area.encloses(button.get_global_rect()), "no scrolling or clipping at %s" % dimensions)
	village.guide.select(0)
	_check(not book.is_processing() and book._frames.is_empty(), "leaving the chapter stops playback")
	_check(prior == _snapshot(village), "playback changes no simulation, lease, routine, reward or save file")


func _test_outdoor_rotation(village: Node) -> void:
	var habits: RefCounted = village.resident_habits
	for id: String in Catalog.by_resident:
		var index := _index(village, id)
		var state: Dictionary = village.resident_states[index]
		var actor: Node2D = village.resident_nodes[index]
		for other: Node2D in village.resident_nodes:
			other.visible = other == actor
		var peer_id := "hachiware" if id == "rakko" else "usagi" if id == "hachiware" else "chiikawa" if id != "chiikawa" else "hachiware"
		var peer: Node2D = village.resident_nodes[_index(village, peer_id)]
		peer.show()
		peer.play_action("look", Vector2.LEFT)
		actor.show_cue("", 0.0)
		state.remaining = 10.0
		var seen := {}
		for habit: Dictionary in Catalog.by_resident[id]:
			if habit.actions.has("ramen_help") or (habit.has("sheet") and not ResourceLoader.exists(habit.sheet)):
				continue
			state.remaining = 10.0
			_place_for_habit(village, index, habit.actions.front())
			if habit.actions.front() == "snack_basket":
				var buddy := _index(village, peer_id)
				village.placed_props.snack_basket = true
				_place_for_habit(village, buddy, "snack_basket", 1)
				village.pair_session = {"indices": [index, buddy], "action": "snack_basket", "phase": "travel"}
				village._start_pair(index, buddy)
				actor.show_cue("", 0.0)
				habits.ready_at[peer_id] = INF
			else:
				peer.position = actor.position + Vector2(118, 0)
			for attempt in Catalog.by_resident[id].size():
				if seen.has(habit.key):
					break
				village.game_seconds += float(habit.cooldown) + 1.0
				habits.tick(village)
				village.game_seconds += Rules.MIN_IDLE_SECONDS + 0.01
				habits.tick(village)
				var playing: Dictionary = habits._active
				if playing.is_empty():
					break
				seen[playing.habit.key] = true
				var high: bool = playing.habit.has("sheet")
				_check(_registered(playing.pose, Geometry.FOOT_PIVOT * (2 if high else 1), 256 if high else 128),
					playing.habit.key + " stays on its original foot anchor")
				if high:
					_check(is_equal_approx(playing.pose.scale.x, actor.standing_scale / 2.0), "2x sheets retain body size")
				village.game_seconds = float(playing.started) + Rules.duration(playing.habit) + 0.01
				habits.tick(village)
				_check(habits._active.is_empty() and actor.sprite.self_modulate.a == 1.0, "gesture hands back the sprite")
			_check(seen.has(habit.key), habit.key + " is reachable in normal rotation")
			if habit.actions.front() == "snack_basket":
				habits.ready_at.erase(peer_id)
				village._cancel_pair()
				peer.play_action("look", Vector2.LEFT)
		state.phase = "recover"
	_check(village.remove_resident("momonga"), "test can preview a resident who has left the village")
	village.album_button.pressed.emit()
	village.guide.select(1)
	var book: VBoxContainer = village.guide._entries
	book._portrait_buttons.momonga.pressed.emit()
	_check(book._motion_buttons.size() >= 3 and book._portrait.texture != null and _index(village, "momonga") < 0,
		"album access does not re-admit an absent resident")


func _test_shift(village: Node) -> void:
	var index := _index(village, "shisa")
	var state: Dictionary = village.resident_states[index]
	var actor: Node2D = village.resident_nodes[index]
	state.goal_id = 33
	actor.position = village.path_graph.get_point_position(33)
	state.position = actor.position
	_check(village.request_armor_visit(index, "ramen_help"), "Shisa can book her shift")
	village._schedule_next_action(index)
	_check(_arrive(village, index, "ramen_help"), "Shisa arrives at the actual helper entrance")
	actor.show_cue("", 0.0)
	var habits: RefCounted = village.resident_habits
	village.venue_selector.select(0)
	village._open_venue_panel()
	state.ramen_greet_until = village.game_seconds + 1.0
	habits.tick(village)
	village.game_seconds += 0.5
	habits.tick(village)
	_check(habits._active.is_empty(), "Shisa finishes greeting guests before tidying")
	village.game_seconds += 0.6
	habits.tick(village)
	village.game_seconds += 0.5
	habits.tick(village)
	var active: Dictionary = habits._active
	var polish: Dictionary = Catalog.by_resident.shisa.filter(func(item: Dictionary): return item.key == "bowl_polish").front()
	var expected := "bowl_polish" if ResourceLoader.exists(polish.sheet) else "bowl_serve"
	_check(not active.is_empty() and active.habit.key == expected, "the visible counter can show " + expected)
	if active.is_empty():
		return
	var room: AnimatedSprite2D = active.view
	_check(not actor.visible and room.animation == Room.SERVE and active.pose.get_parent() == room,
		"only the visible assistant changes pose")
	village.venue_panel.hide()
	habits.tick(village)
	_check(habits._active.is_empty() and room.self_modulate.a == 1.0
		and village.venue_visits.snapshot().shisa.place_id == "ramen_helper", "closing the room does not end the shift")
