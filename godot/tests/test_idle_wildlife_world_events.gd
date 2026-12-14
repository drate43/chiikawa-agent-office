extends "res://tests/test_idle_world_event_catalog_execution.gd"

const CATALOG := "res://data/idle_game/wildlife_world_events.json"
const EventPerformance := preload("res://scripts/event_performance.gd")
var failures := 0


func _check(passed: bool, id: String, message: String) -> void:
	if not passed:
		failures += 1
		push_error(id + ": " + message)


func _run() -> void:
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CATALOG))
	var expansion: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/expanded_world_events.json"))
	var sheets := {}
	for event: Dictionary in expansion.events:
		if event.has("creature"):
			sheets[event.creature.sheet.path] = event.creature.sheet
	var ids := {}
	var weather := OS.get_environment("CHIIKAWA_WEATHER")
	for event: Dictionary in catalog.events:
		var id: String = event.id
		_check(id.begins_with("W") and not ids.has(id), id, "unique wildlife scene")
		ids[id] = true
		_check(event.creature.sheet == sheets.get(event.creature.sheet.path), id, "existing creature and foot pivot")
		_check(event.once_per_day and event.cooldown_seconds >= 1200 and event.zone_quiet == event.stage.zone,
			id, "quiet stage and daily limit")
		_check(EventPerformance.invalid(event).is_empty() and Rules.weather_invalid(event).is_empty(), id, "valid cues")
		_check(event.canon_scope == "inspired" and event.staging == "game_reconstruction"
			and not event.note.is_empty() and not event.source_ref.is_empty(), id, "reference and interpretation")
		await _encounter(event)
	if weather.is_empty():
		OS.unset_environment("CHIIKAWA_WEATHER")
	else:
		OS.set_environment("CHIIKAWA_WEATHER", weather)
	_check(ids.size() == 17 and ids.has("W17"), "catalog", "seventeen distinct encounters including the forest quartet")
	print("IDLE WILDLIFE EVENTS: %d encounters / %d failures" % [ids.size(), failures])
	quit(1 if failures else 0)


func _encounter(event: Dictionary) -> void:
	var id: String = event.id
	var village := SCENE.instantiate()
	var path := "/private/tmp/wildlife-%d-%s.json" % [OS.get_process_id(), id]
	village.initial_map_mode = "full"
	village.save_path = path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	village.life_events.configure({"events": []})
	village.pair_session.clear()
	var adapter := TracedAdapter.new()
	village.world_event_adapter = adapter
	village._configure_world_event_adapter()
	var traced := TracedEvents.new()
	village.world_events = traced
	var matching: Array = village.world_event_catalog.events.filter(func(item): return item.id == id)
	_check(matching.size() == 1, id, "registered once in the runtime catalog")
	if matching.size() != 1:
		village.free()
		return
	var selected: Dictionary = matching[0]
	village.world_event_catalog.events = [selected]
	traced.configure(village.world_event_catalog, adapter.capabilities())
	var fixture := _fixture(village, selected)
	_check(fixture.status == "ready", id, str(fixture))
	if fixture.status == "ready":
		var state: Dictionary = village._world_event_projection(id, .25)
		var busy: Array = state.residents.duplicate(true)
		for actor: Dictionary in busy:
			if actor.id == fixture.lead:
				actor.ai_busy = true
		_check(Rules.assess(selected, busy, state.context, adapter.capabilities()).status == "blocked", id, "work wins")
		var wrong: Dictionary = state.context.duplicate(true)
		wrong.phase = "day" if selected.phase != "day" else "night"
		_check(Rules.assess(selected, state.residents, wrong, adapter.capabilities()).status == "blocked", id, "time gate")
		var interrupted := TracedEvents.new()
		interrupted.configure(village.world_event_catalog, adapter.capabilities())
		_check(interrupted.start(id, state.residents, state.context, village.game_seconds).status == "started", id, "start before work")
		var cancelled := interrupted.advance(.25, busy, state.context, village.game_seconds + .25)
		_check(cancelled.status == "cancelled", id, "work interrupts the encounter")
		var before: int = village.materials
		var sightings := 0
		var source_seen := false
		var positions := {}
		var poses := {}
		var separated := false
		village.world_event_next_attempt = 0.0
		village.ambient_next_start = 0.0
		if selected.get("practice_only", false):
			village.request_training_observation("V30")
		if id == "W17":
			village.album_panel.show()
			village.guide.select(2)
			var preview: Array = village.guide._goblin_preview.members
			_check(preview.size() == 4 and preview.all(func(a): return a.is_playing() and a.sprite_frames.get_frame_count("default") == 8),
				id, "album shows four independently playing sprites without starting a visit")
			await _goblin_album(village, preview)
			_check(traced.snapshot().is_empty(), id, "reading the album does not start a scene")
			village.guide.goblin_watch.pressed.emit()
			_check(not village.album_panel.visible and village.camera_controller.follow_index >= 0, id, "album follows an eligible pair")
		else:
			village._tick_world_events(.25)
		var in_arena: bool = selected.stage.zone == "battle"
		_check(village.training_ground.occupied == in_arena, id, "only arena sightings reserve the training ground")
		_check(village._is_training_observation(id, "V30") == in_arena, id, "the sign follows the right encounters")
		if in_arena:
			_check(village.request_training_observation("V30") == "following", id, "follow the active encounter")
			var index: int = village.camera_controller.follow_index
			_check(index >= 0 and village.resident_states[index].id == fixture.lead, id, "camera follows the lead resident")
		var cast: Array = traced.snapshot().get("resident_ids", [])
		_check(traced.snapshot().get("id") == id and cast.has(fixture.lead), id, "started")
		for tick in 520:
			if traced.snapshot().is_empty():
				break
			village.game_seconds += .25
			village._tick_world_events(.25)
			var prop: Dictionary = village.world_event_creatures.status("creature")
			if prop.visible:
				sightings += 1
				if id in ["W11", "W17"]:
					var group: Array = adapter.spawned_actor("creature").get_children()
					_check(group.size() == 4, id, "four independent goblin actors")
					var walking := 0
					for member: AnimatedSprite2D in group:
						poses[member.animation] = true
						walking += int(member.animation == &"walk")
					separated = separated or (walking > 0 and walking < 4)
					if id == "W17":
						var offset: Vector2 = prop.position - Vector2(selected.stage.required_anchor[0], selected.stage.required_anchor[1])
						_check(offset.x <= 0.0 and offset.y > 110.0, id, "leave the notice board and onlookers clear")
				source_seen = prop.source_ref == event.source_ref
				positions[prop.position] = true
				_check(village.map_zones[selected.stage.zone].bounds.has_point(prop.position), id, "creature stays inside stage")
		_check(not village.training_ground.occupied, id, "training ground released on return")
		_check(source_seen, id, "visible creature reference")
		if id in ["W11", "W17"]:
			_check(separated, id, "one goblin can wait while another walks")
			_check(poses.has(&"walk") and poses.has(&"default"), id, "quartet walks and confers separately")
		_check(sightings >= 12 and positions.size() >= 2, id, "visible and moving for at least three seconds")
		_check(adapter.rejected.is_empty() and traced.issued == traced.acknowledged.size()
			and traced.issued == selected.performance.steps.size(), id, "every cue acknowledged " + str(adapter.rejected))
		_check(village.world_event_creatures.status("creature").status == "released" and before == village.materials,
			id, "released without rewards")
		_check(village.journal.snapshot().entries.any(func(entry): return entry.action == "ambient_" + id and entry.status == "completed"),
			id, "recorded after return " + str(traced.last_result.get("reason", "")))
		for index in village.resident_states.size():
			var actor: String = village.resident_states[index].id
			if cast.has(actor):
				var point := int(fixture.node if actor == fixture.lead else fixture.witness_node)
				_check(village.resident_nodes[index].position == village.path_graph.get_point_position(point), id, "returned " + actor)
		print("%s %s: %.2fs visible, %d cues" % [id, selected.stage.zone, sightings * .25, traced.issued])
	village.free()
	await process_frame
	for suffix in ["", ".tmp", ".bak"]:
		DirAccess.remove_absolute(path + suffix)


func _goblin_album(village: Node, group: Array) -> void:
	var guide = village.guide
	if not FileAccess.file_exists(guide.CHICKEN_SHEET) and not ResourceLoader.exists(guide.CHICKEN_SHEET):
		_check(not is_instance_valid(guide.goblin_chicken), "W17", "the quartet still works without the optional sheet")
		return
	_check(is_instance_valid(guide.goblin_chicken), "W17", "the chicken sheet is available")
	if not is_instance_valid(guide.goblin_chicken):
		return
	var prior: Dictionary = village.game_snapshot()
	var lease: Dictionary = village.world_event_creatures.status("creature")
	var saved: String = FileAccess.get_md5(village.save_path)
	var follow: int = village.camera_controller.follow_index
	guide.goblin_chicken.pressed.emit()
	for i in 3:
		await process_frame
	var view: AnimatedSprite2D = guide._chicken_preview
	var single := view.sprite_frames
	_check(view.is_playing() and group.all(func(a): return not a.is_playing()) and single.get_frame_count(&"default") == 8
		and single.get_animation_speed(&"default") == 6.0 and guide.goblin_chicken.text == "넷이 보기",
		"W17", "album plays the single chicken close-up independently")
	var slot: Control = view.get_parent()
	var cell := single.get_frame_texture(&"default", 0).get_size()
	var box := view.transform * Rect2(-cell * .5, cell)
	_check(Rect2(Vector2.ZERO, slot.size).grow(.01).encloses(box) and box.size.x >= 140,
		"W17", "enlarged figure fits the album row")
	var area: Rect2 = village.album_scroll.get_global_rect().grow(1)
	_check(area.encloses(guide.goblin_chicken.get_global_rect()) and area.encloses(guide.goblin_watch.get_global_rect()),
		"W17", "both actions fit the album")
	village.album_scroll.scroll_vertical = 300
	_check(not view.is_playing(), "W17", "scrolling past the first row pauses playback")
	village.album_scroll.scroll_vertical = 0
	village.album_panel.hide()
	_check(not view.is_playing(), "W17", "closing the album pauses playback")
	village.album_panel.show()
	guide.goblin_chicken.pressed.emit()
	_check(not view.is_playing() and group.all(func(a): return a.is_playing() and a.is_visible_in_tree()) and guide.goblin_chicken.text == "치킨 보기",
		"W17", "return to the original quartet")
	_check(village.album_panel.visible and village.camera_controller.follow_index == follow
		and village.game_snapshot() == prior and FileAccess.get_md5(village.save_path) == saved
		and village.world_event_creatures.status("creature") == lease,
		"W17", "changing illustrations does not follow, save, claim or register an encounter")
