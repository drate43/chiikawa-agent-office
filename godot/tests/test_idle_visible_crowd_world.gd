extends "res://tests/test_idle_armor_requests_world.gd"

const APPROVAL := "codex:visible-crowd-approval"
const INPUT := "claude:visible-crowd-input"
const PARENT := "codex:visible-crowd-parent"
const BODY_MARGIN := 4.0
const TICK := 0.05

var evidence := {"assertions": []}


func _check(ok: bool, message: String) -> void:
	checks += 1
	evidence.assertions.append({"passed": ok, "message": message})
	if not ok:
		failures += 1
		push_error("IDLE VISIBLE CROWD FAIL: " + message)


func _record(key: String, sequence: int, event: String, lifecycle: String, parent := "") -> Dictionary:
	return {"key": key, "provider": key.get_slice(":", 0), "sessionId": key.get_slice(":", 1),
		"agentId": key.get_slice(":", 1), "parentAgentId": parent, "eventSequence": sequence,
		"lastEvent": event, "lifecycle": lifecycle, "currentActivity": "coding", "connected": true,
		"taskProgress": {"startedAt": 1}}


func _resident_index(village: Node, id: String) -> int:
	return village.resident_states.find_custom(func(state: Dictionary) -> bool: return state.id == id)


func _put(village: Node, index: int, point: Vector2) -> void:
	var actor: Node2D = village.resident_nodes[index]
	actor.position = point
	actor.set_walking_lane(Vector2.ZERO)
	actor.play_action("rest", Vector2.DOWN)
	actor.show()
	village.resident_states[index].position = point


func _visible_label(label: Label) -> bool:
	return label.is_visible_in_tree() and label.self_modulate.a > 0.0 and not label.text.is_empty()


func _rendered_labels(actor: Node2D) -> Array[Dictionary]:
	var boxes: Array[Dictionary] = []
	for label: Label in [actor.name_label, actor.session_badge_label, actor.cue_label]:
		if not _visible_label(label):
			continue
		var box := label.get_global_rect()
		if label != actor.session_badge_label:
			var font := label.get_theme_font("font")
			var size := label.get_theme_font_size("font_size")
			var width := minf(box.size.x, font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
			var height := minf(box.size.y, font.get_height(size))
			box = Rect2(box.position + Vector2((box.size.x - width) / 2.0, 0.0), Vector2(width, height))
			box = box.grow(float(label.get_theme_constant("outline_size")))
		boxes.append({"actor": actor.character_id, "text": label.text, "rect": box})
	return boxes


func _overlaps(actors: Array, margin: float) -> Dictionary:
	var bodies: Array[Dictionary] = []
	var labels: Array[Dictionary] = []
	var label_pairs: Array[String] = []
	for actor: Node2D in actors:
		bodies.append({"id": actor.character_id, "rect": actor.sprite_bounds()})
		labels.append_array(_rendered_labels(actor))
	var body_pairs := _body_overlaps(actors, margin).map(func(pair: Array) -> String:
		return "%s/%s" % [pair[0].character_id, pair[1].character_id])
	for i in labels.size():
		for j in range(i + 1, labels.size()):
			if labels[i].rect.intersects(labels[j].rect):
				label_pairs.append("%s/%s" % [labels[i].text, labels[j].text])
		for body: Dictionary in bodies:
			if labels[i].rect.intersects(body.rect):
				label_pairs.append("%s/body %s" % [labels[i].text, body.id])
	return {"body": body_pairs, "label": label_pairs}


func _body_overlaps(actors: Array, margin := 0.0) -> Array:
	var pairs := []
	for i in actors.size():
		var first: Node2D = actors[i]
		var first_body: Rect2 = first.sprite_bounds()
		for j in range(i + 1, actors.size()):
			var second: Node2D = actors[j]
			if first_body.grow(margin / 2.0).intersects(second.sprite_bounds().grow(margin / 2.0)):
				pairs.append([first, second])
	return pairs


func _foot_positions(actors: Array) -> Dictionary:
	var positions := {}
	for actor: Node2D in actors:
		positions[actor.get_instance_id()] = actor.position + actor.walking_lane_offset
	return positions


func _sample_overlap_pairs(actors: Array, before: Dictionary, frame: int, history: Dictionary) -> bool:
	var pairs := _body_overlaps(actors)
	for pair: Array in pairs:
		var ids := [pair[0].get_instance_id(), pair[1].get_instance_id()]
		ids.sort()
		var key := "%d/%d" % ids
		var data: Dictionary = history.get(key, {"actors": [pair[0].character_id, pair[1].character_id], "frames": 0,
			"last_frame": -2, "consecutive": 0, "stationary": 0, "longest": 0, "longest_stationary": 0,
			"motion_px": 0.0})
		if data.last_frame != frame - 1:
			data.consecutive = 0
			data.stationary = 0
		var both_sampled := true
		var motion := 0.0
		for actor: Node2D in pair:
			var foot: Vector2 = actor.position + actor.walking_lane_offset
			var id: int = actor.get_instance_id()
			both_sampled = both_sampled and before.has(id)
			motion += foot.distance_to(before.get(id, foot))
		data.frames += 1
		data.last_frame = frame
		data.consecutive += 1
		data.stationary = data.stationary + 1 if both_sampled and motion < 0.01 else 0
		data.longest = maxi(data.longest, data.consecutive)
		data.longest_stationary = maxi(data.longest_stationary, data.stationary)
		data.motion_px += motion
		history[key] = data
	return not pairs.is_empty()


func _visible_crowd_actors(village: Node, resident_indices: Array[int]) -> Array:
	var actors: Array = village.temporary_role_view.walking_actors()
	for index in resident_indices:
		if village.resident_nodes[index].visible:
			actors.append(village.resident_nodes[index])
	return actors


func _check_unrelated_motion() -> void:
	var village := _spawn()
	var a: Node2D = village.resident_nodes[0]
	var b: Node2D = village.resident_nodes[1]
	var passing: Node2D = village.resident_nodes[2]
	_put(village, 0, Vector2(300, 600))
	_put(village, 1, Vector2(320, 600))
	_put(village, 2, Vector2(600, 600))
	var actors := [a, b, passing]
	var history := {}
	for frame in range(3):
		var before := _foot_positions(actors)
		passing.position += Vector2.RIGHT * 5.0
		_sample_overlap_pairs(actors, before, frame, history)
	var measured: Array = history.values()
	_check(measured.size() == 1 and measured[0].longest_stationary == 3 and measured[0].motion_px == 0.0,
		"movement by an unrelated third actor cannot hide a stationary overlapping pair")
	_dispose(village)


func _alive(village: Node, key: String) -> Dictionary:
	return village.temporary_role_view.snapshot().get(key, {})


func _frame(village: Node) -> void:
	village.game_seconds += TICK
	village._tick_temporary_roles(TICK)


func _compact_geometry_control(actors: Array) -> void:
	# Synthetic dense arrangement using the same actors, outlines and poses.
	# The 48 px spacing is a control, not a reconstruction of screenshot coordinates.
	var origin := Vector2(350, 570)
	var offsets := [Vector2.ZERO, Vector2(48, 0), Vector2(0, 48), Vector2(48, 48)]
	for index in actors.size():
		var actor: Node2D = actors[index]
		actor.position = origin + offsets[index]
		actor.set_label_density(false)
		actor.place_safe_labels(0, 0)
	var geometry := _overlaps(actors, BODY_MARGIN)
	evidence.compact_control = {"scenario": "synthetic density control", "foot_spacing_px": 48.0, "overlaps": geometry}
	print("IDLE VISIBLE CROWD compact control: feet=48px, bodies=%s labels=%s" % [geometry.body, geometry.label])
	_check(not geometry.body.is_empty() and not geometry.label.is_empty(),
		"actual resources overlap in the synthetic 48px density control")


func _check_background_mob_traffic(legacy_unguarded := false) -> void:
	var village := _spawn()
	for resident: Node2D in village.resident_nodes:
		resident.hide()
	var shisa := _resident_index(village, "shisa")
	preload("res://tests/legacy_neighborhood_fixture.gd").attach(village)
	var mob: Node2D = village.background_mobs[0]
	village.background_mobs[1].hide()
	for passer: Node2D in village.neighborhood_passers:
		passer.hide()
	var graph: AStar2D = village.path_graph
	var origin := graph.get_point_position(8)
	var destination := graph.get_point_position(61)
	mob.position = origin
	mob.show()
	var advance := func() -> void:
		if legacy_unguarded:
			mob.tick(TICK)
		else:
			village.tick_game(TICK)
	_check(mob.walk_to(61), "the gray background mob starts its real graph route")
	for _step in range(8):
		advance.call()
	var occupied := origin.lerp(destination, 0.60)
	_put(village, shisa, occupied)
	var resident: Node2D = village.resident_nodes[shisa]
	var foot: Vector2 = village.CharacterEngine.foot_position(resident)
	var minimum := mob.position.distance_to(foot)
	_check(mob.position.distance_to(origin) >= 8.0 and minimum >= 40.0,
		"resident enters the mob's path after movement begins, with separated feet")
	for _step in range(240):
		var before: Vector2 = mob.position
		advance.call()
		var after: Vector2 = mob.position
		var nearest := Geometry2D.get_closest_point_to_segment(foot, before, after) if before != after else before
		minimum = minf(minimum, nearest.distance_to(foot))
		if after.is_equal_approx(destination):
			break
	if legacy_unguarded:
		_check(minimum < 16.0, "old unguarded mob movement crosses the stopped resident")
	else:
		_check(minimum >= 15.99 and resident.position == occupied,
			"the visible gray mob keeps a 16px foot gap from the stopped resident (minimum %.2fpx)" % minimum)
	_check(mob.position.is_equal_approx(destination),
		"the background mob bypasses the resident and reaches the original graph destination")
	evidence.mob = {"unguarded": legacy_unguarded, "foot_clearance_px": minimum,
		"destination": str(destination), "reached": str(mob.position)}
	print("IDLE BACKGROUND MOB CROWD: unguarded=%s minimum=%.2fpx destination=%s reached=%s" % [legacy_unguarded, minimum, destination, mob.position])
	_dispose(village)


func _run() -> void:
	root.size = Vector2i(ProjectSettings.get_setting("display/window/size/viewport_width"),
		ProjectSettings.get_setting("display/window/size/viewport_height"))
	var village := _spawn()
	_check(village.remove_resident("momonga") and village.remove_resident("shisa"),
		"both real temporary cast members are available for the walking fixture")
	var view: Node = village.temporary_role_view
	var graph: AStar2D = village.path_graph
	var hachiware := _resident_index(village, "hachiware")
	var chiikawa := _resident_index(village, "chiikawa")
	var obstacle := _resident_index(village, "usagi")
	for actor: Node2D in village.resident_nodes:
		actor.hide()
	_put(village, hachiware, graph.get_point_position(65))
	_put(village, chiikawa, graph.get_point_position(63))
	# This fixture advances only the temporary roles, so independent street walkers must not freeze at the gate.
	for passer: Node2D in village.neighborhood_passers:
		passer.hide()
	var entrance := graph.get_point_position(view.entrance_id)
	_put(village, obstacle, entrance + Vector2.RIGHT * 55.0)
	village.live_sessions.on_connection(true)
	village.live_sessions.on_snapshot([APPROVAL, INPUT])
	village.live_sessions.on_session(_record(APPROVAL, 1, "approval", "waiting", "parent"))
	village.live_sessions.on_session(_record(INPUT, 1, "input_required", "waiting", "parent"))
	for _step in range(8):
		_frame(village)
	_check(view.snapshot().is_empty(), "a nearby resident prevents two new temporary bodies from appearing at the entrance")
	village.resident_nodes[obstacle].hide()

	var first_seat := Vector2.INF
	var obstructed := false
	var no_teleport := true
	var first_held_for_second := false
	var arrival_seen := false
	var obstruction_minimum := INF
	var held_obstacle_frames := 0
	var moving_overlap_frames := 0
	var pair_history := {}
	var crowd_indices: Array[int] = [chiikawa, hachiware, obstacle]
	for frame in range(450):
		var first := _alive(village, INPUT)
		var second := _alive(village, APPROVAL)
		if not first.is_empty() and first.phase == "arriving" and not first_seat.is_finite():
			first_seat = graph.get_point_position(int(view.actors[INPUT].destination))
			_put(village, obstacle, first_seat)
			_check(first.actor.position.distance_to(first_seat) >= 40.0,
				"a late resident enters the reserved route after the temporary role has physically spawned")
		var actor_feet := _foot_positions(_visible_crowd_actors(village, crowd_indices))
		if not first.is_empty() and first.phase == "arriving" and first_seat.is_finite() and not obstructed:
			var before: Vector2 = first.actor.position
			_frame(village)
			if _sample_overlap_pairs(_visible_crowd_actors(village, crowd_indices), actor_feet, frame, pair_history):
				moving_overlap_frames += 1
			obstruction_minimum = minf(obstruction_minimum, first.actor.position.distance_to(first_seat))
			no_teleport = no_teleport and first.actor.position.distance_to(before) <= 80.0 * TICK + 0.01
			held_obstacle_frames = held_obstacle_frames + 1 if before == first.actor.position else 0
			if held_obstacle_frames >= 8:
				obstructed = true
				village.resident_nodes[obstacle].hide()
			continue
		var before_first: Vector2 = first.actor.position if not first.is_empty() else Vector2.INF
		var before_second: Vector2 = second.actor.position if not second.is_empty() else Vector2.INF
		_frame(village)
		first = _alive(village, INPUT)
		second = _alive(village, APPROVAL)
		var first_stride: float = first.actor.position.distance_to(before_first) if before_first.is_finite() and not first.is_empty() else 0.0
		var second_stride: float = second.actor.position.distance_to(before_second) if before_second.is_finite() and not second.is_empty() else 0.0
		no_teleport = no_teleport and maxf(first_stride, second_stride) <= 80.0 * TICK + 0.01
		if _sample_overlap_pairs(_visible_crowd_actors(village, crowd_indices), actor_feet, frame, pair_history):
			moving_overlap_frames += 1
		if not first.is_empty() and not second.is_empty():
			if first.phase == "active" and second.phase == "arriving":
				first_held_for_second = true
			if first.phase == "active" and second.phase == "active":
				arrival_seen = true
				break
	_check(obstructed and obstruction_minimum >= 39.99 and no_teleport,
		"late route occupancy blocks a walk safely and then clears without teleporting (%.2fpx)" % obstruction_minimum)
	_check(first_held_for_second and arrival_seen and view.reserved_destination_ids().size() == 2
		and _alive(village, INPUT).get("actor", null).position == first_seat,
		"first assistant retains the reserved seat while the second walks to a different seat")
	if not arrival_seen:
		_dispose(village)
		quit(1)
		return

	village.live_sessions.preferences[PARENT] = hachiware
	village.live_sessions.on_session(_record(PARENT, 1, "turn_started", "running"))
	village._refresh_live_status()
	village.resident_nodes[chiikawa].show_cue("잠깐 쉬어요", 30.0)
	var click := InputEventMouseButton.new()
	click.position = village.get_viewport().get_canvas_transform() * village.resident_nodes[chiikawa].sprite_bounds().get_center()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	village._unhandled_input(click)
	click.pressed = false
	village._unhandled_input(click)
	var actors: Array = [village.resident_nodes[chiikawa], village.resident_nodes[hachiware],
		_alive(village, APPROVAL).actor, _alive(village, INPUT).actor]
	if "--compact-control" in OS.get_cmdline_user_args():
		_compact_geometry_control(actors)
		_dispose(village)
		_check_background_mob_traffic(true)
		_write_evidence()
		quit(0 if failures == 0 else 1)
		return
	village._layout_resident_labels()
	for actor: Node2D in actors:
		print("IDLE VISIBLE CROWD BODY ", actor.character_id, " feet=", actor.position + actor.walking_lane_offset,
			" body=", actor.sprite_bounds(), " labels=", _rendered_labels(actor))
	var zoom: float = village.get_node("Camera2D").zoom.x
	var geometry := _overlaps(actors, BODY_MARGIN / zoom)
	evidence.stopped = {"zoom": zoom, "screen_body_margin_px": BODY_MARGIN, "overlaps": geometry}
	var longest_overlap := 0
	var longest_stationary_overlap := 0
	var overlap_motion_px := 0.0
	var sampled_pairs: Array[Dictionary] = []
	for pair: Dictionary in pair_history.values():
		longest_overlap = maxi(longest_overlap, pair.longest)
		longest_stationary_overlap = maxi(longest_stationary_overlap, pair.longest_stationary)
		overlap_motion_px += float(pair.motion_px)
		sampled_pairs.append({"actors": pair.actors, "overlap_frames": pair.frames, "motion_px": pair.motion_px,
			"longest_overlap_seconds": pair.longest * TICK, "longest_stationary_overlap_seconds": pair.longest_stationary * TICK})
	evidence.approach = {"step_seconds": TICK, "overlap_frames": moving_overlap_frames,
		"longest_overlap_seconds": longest_overlap * TICK, "pair_motion_sum_px": overlap_motion_px, "pairs": sampled_pairs,
		"longest_stationary_overlap_seconds": longest_stationary_overlap * TICK,
		"late_obstacle_clearance_px": obstruction_minimum, "late_obstacle_wait_frames": held_obstacle_frames}
	evidence.seats = view.reserved_destination_ids()
	print("IDLE VISIBLE CROWD geometry: default_zoom=%.3f transient_overlap_frames=%d dt=%.2fs longest=%.2fs movement=%.2fpx stationary_longest=%.2fs" % [
		zoom, moving_overlap_frames, TICK, longest_overlap * TICK, overlap_motion_px, longest_stationary_overlap * TICK])
	_check(longest_stationary_overlap * TICK < 0.5, "bodies do not remain overlapped at rest while approaching seats")
	_check(geometry.body.is_empty(), "four stopped actors keep a 4px body margin at camera scale: " + str(geometry.body))
	_check(geometry.label.is_empty(), "each drawn name, cue, and badge clears the bodies and other text: " + str(geometry.label))
	var visible_lines: Array[Dictionary] = []
	for actor: Node2D in actors:
		visible_lines.append_array(_rendered_labels(actor))
	_check(visible_lines.any(func(box): return "승인" in box.text)
		and visible_lines.any(func(box): return "입력" in box.text),
		"both approval and input remain visibly identified despite crowding")
	_check(village.live_detail_resident == chiikawa and (_visible_label(village.resident_nodes[chiikawa].name_label)
		or "치이카와" in village.live_detail_contents.text),
		"the selected resident remains identifiable")

	village.live_sessions.on_session(_record(INPUT, 2, "turn_completed", "completed", "parent"))
	village.live_sessions.on_session(_record(APPROVAL, 2, "turn_completed", "completed", "parent"))
	var departing := {}
	for _step in range(500):
		_frame(village)
		for key in view.snapshot():
			if view.snapshot()[key].phase == "leaving":
				departing[key] = true
		if view.snapshot().is_empty():
			break
	evidence.departing_roles = departing.keys()
	_check(departing.size() == 2 and view.snapshot().is_empty() and view.reserved_destination_ids().is_empty(),
		"both finished temporary actors physically leave and release their seats")
	_dispose(village)
	_check_background_mob_traffic()
	_check_unrelated_motion()
	_write_evidence()
	print("IDLE VISIBLE CROWD WORLD: %d/%d PASS" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)


func _write_evidence() -> void:
	var path := "/private/tmp/idle-visible-crowd-%d-report.json" % OS.get_process_id()
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(evidence, "	"))
	file.close()
	print("IDLE VISIBLE CROWD EVIDENCE: ", path)
