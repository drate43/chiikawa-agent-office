extends "res://tests/test_idle_armor_requests_world.gd"

const Catalog := preload("res://scripts/idle_game/idle_resident_habit_catalog.gd")
const Rules := preload("res://scripts/rules/idle_resident_habit_rules.gd")
const Geometry := preload("res://scripts/frame_geometry.gd")
const KurimanjuPoses := preload("res://scripts/idle_game/idle_kurimanju_poses.gd")
const FRAME_DELTA := 1.0 / 24.0
const SESSION := "resident-habit-test"


func _run() -> void:
	var old_weather := OS.get_environment("CHIIKAWA_WEATHER")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	var village := _habit_world()
	var habits: RefCounted = village.get("resident_habits")
	_check(habits != null, "the real world owns and ticks resident habits")
	if habits == null:
		_dispose(village)
		quit(1)
		return
	_test_rules()
	var kuri := _index(village, "kurimanju")
	village._schedule_next_action(kuri, "rest")
	var origin: Vector2 = village.resident_nodes[kuri].position
	_check(_arrive(village, kuri, "rest"), "Kurimanju walks to the real rest spot")
	var actor: Node2D = village.resident_nodes[kuri]
	_check(origin.distance_to(actor.position) > 15.0, "the rest spot differs from home")
	actor.show_cue("", 0.0)
	var capture := ""
	if DisplayServer.get_name() != "headless" and OS.get_cmdline_user_args().size() > 0:
		capture = OS.get_cmdline_user_args()[0]
	if not capture.is_empty():
		DirAccess.make_dir_recursive_absolute(capture)
		for other: Node2D in village.resident_nodes:
			other.visible = other == actor
		_frame_resident(village, actor.position)
	var prior: Array = [village.materials, village.discovered_scenes.duplicate(), village.activity_log.size(),
		village.journal.entry_count(), village.resident_states[kuri].last_meal_at, village.resident_states[kuri].last_rest_at]
	var seen: Array[int] = []
	var rest_position: Vector2 = actor.position
	var frames: Array[Image] = []
	for frame in 92:
		village.tick_game(FRAME_DELTA)
		var active: Dictionary = habits._active
		if active.get("id") == "kurimanju":
			var beat := int(active.beat)
			if not seen.has(beat):
				seen.append(beat)
				_check(actor.position == rest_position, "body anchor stays at the arrived rest point")
				_check(actor.sprite.visible and actor.sprite.self_modulate.a == 0.0 and active.pose.visible,
					"only the habit pose is drawn while event views still read the base visibility")
				_check(_registered(active.pose, Geometry.FOOT_PIVOT, 128), "pose uses the fixed 128 canvas and foot pivot")
				var pose_texture: Texture2D = active.pose.texture
				var sample: int = Catalog.HABITS.kurimanju.beats[beat][1]
				var sip: Texture2D = actor.sprite.sprite_frames.get_frame_texture("clip_kurimanju_v1_sip_S",sample)
				_check(pose_texture == sip, "each beat uses the Blender drinking pose")
				_check(active.cue.visible == (sample in [5, 6]) and (not active.cue.visible or active.cue.text == "캬아~"),
					"the exhale cue appears only after lowering the can")
		if not capture.is_empty():
			await process_frame
			await RenderingServer.frame_post_draw
			var viewport_image := root.get_texture().get_image()
			var center := viewport_image.get_size() / 2
			frames.append(viewport_image.get_region(Rect2i(center - Vector2i(165, 240), Vector2i(330, 480))))
	_check(seen == range(8), "one lower-cup, sip, swallow, grimace, exhale, settle sequence")
	_check(habits._active.is_empty() and actor.sprite.visible and actor.sprite.self_modulate.a == 1.0 \
		and actor.current_action == "leisure",
		"the usual rest pose is visible again")
	_check(prior == [village.materials, village.discovered_scenes, village.activity_log.size(),
		village.journal.entry_count(), village.resident_states[kuri].last_meal_at, village.resident_states[kuri].last_rest_at],
		"visual habit does not finish a meal, rest, journal, album or reward")
	if not frames.is_empty():
		_save_capture(capture, frames)
		for other: Node2D in village.resident_nodes:
			other.show()
	_test_snack_and_preemption(village, habits, kuri)
	_dispose(village)
	await process_frame
	village = _habit_world()
	await _test_cast(village, capture)
	_dispose(village)
	await process_frame
	village = _habit_world()
	_test_location_rotation(village)
	_test_mismatched_resident(village)
	_dispose(village)
	await process_frame
	village = _habit_world()
	_test_roadside(village)
	_dispose(village)
	await process_frame
	village = _habit_world()
	await _test_helper_refresh(village)
	_dispose(village)
	OS.set_environment("CHIIKAWA_WEATHER", old_weather)
	print("IDLE RESIDENT HABITS WORLD: %s (%d/%d)" % ["PASS" if failures == 0 else "FAIL", checks - failures, checks])
	quit(0 if failures == 0 else 1)


func _habit_world() -> Node:
	var village := _spawn()
	village.set_physics_process(false)
	village.world_event_next_attempt = INF
	village.observing_enabled = false
	village.environment_elapsed_offset = 200.0
	for id: String in ["kurimanju", "shisa", "kani", "rakko", "momonga"]:
		_check(_index(village, id) >= 0 or village.admit_resident(id), "roster includes " + id)
	for state: Dictionary in village.resident_states:
		state.phase = "recover"
		state.remaining = 1000.0
	return village


func _test_rules() -> void:
	var state := {"id": "kurimanju", "action": "rest", "phase": "act", "remaining": 8.0}
	_check(Rules.eligible(state, true, true), "ordinary outdoor rest is eligible")
	_check(not Rules.eligible(state, false, true) and not Rules.eligible(state, true, false),
		"preemption and rain block a habit")
	state.night_mat_sleeping = true
	_check(not Rules.eligible(state, true, true), "a sleeping resident cannot drink")
	state.remaining = 1.0
	_check(not Rules.can_start(state, 50.0, 0.0, true), "a short stay cannot start an incomplete habit")


# Synthetic tests still use actual approach nodes and the activity's normal pose.
func _place_for_habit(village: Node, index: int, action: String, side := 0) -> void:
	var actor: Node2D = village.resident_nodes[index]
	var state: Dictionary = village.resident_states[index]
	state.action = action
	state.goal_id = int(village.content.activities[action].approaches[side])
	state.goal = village.path_graph.get_point_position(state.goal_id)
	actor.position = state.goal
	state.position = actor.position
	state.phase = "act"
	if action == "explore_walk":
		state.phase = "explore_pause"
		state.exploration_entry = state.goal_id
		actor.play_action("explore_look", Vector2.DOWN)
	else:
		actor.play_action(village._actor_action(action), Vector2.DOWN)


func _test_mismatched_resident(village: Node) -> void:
	var index := _index(village, "momonga")
	var actor: Node2D = village.resident_nodes[index]
	var state: Dictionary = village.resident_states[index]
	var habits: RefCounted = village.resident_habits
	_place_for_habit(village, index, "rest")
	state.remaining = 10.0
	_check(habits._view(village, index, true) == actor.sprite, "rest at the authored mat is valid")
	var desk := int(village.content.activities.exam_study.approaches[0])
	actor.position = village.path_graph.get_point_position(desk)
	_check(habits._view(village, index, true) == null, "a rest label cannot start an act at a study desk")
	state.goal_id = desk
	_check(habits._view(village, index, true) == null, "a desk cannot become a mat by changing the target")
	_place_for_habit(village, index, "rest")
	actor.play_action("work", Vector2.DOWN)
	_check(habits._view(village, index, true) == null, "an incompatible work pose blocks a rest gesture")
	actor.play_action(village._actor_action("rest"), Vector2.DOWN)
	state.id = "hachiware"
	_check(habits._view(village, index, true) == null, "resident and on-screen actor must match")
	state.id = "momonga"
	_check(not habits._start(actor, state, Catalog.by_resident.hachiware.back(), village.game_seconds),
		"one resident cannot perform another profile's personal sheet")
	habits.cancel(state.id)
	_place_for_habit(village, index, "explore_walk")
	_check(habits._view(village, index, true) == actor.sprite, "an actual exploration pause can play")
	actor.position = Vector2(-200, -200)
	_check(habits._view(village, index, true) == null, "the actor must be in the current clearing")


func _test_location_rotation(village: Node) -> void:
	var index := _index(village, "hachiware")
	var state: Dictionary = village.resident_states[index]
	var actor: Node2D = village.resident_nodes[index]
	var habits: RefCounted = village.resident_habits
	for other: Node2D in village.resident_nodes:
		other.visible = other == actor
	actor.show_cue("", 0.0)
	state.remaining = 12.0
	# The riverside's next choice would repeat the one available on the walk.
	for visit: Array in [["river_lookout", "guitar"], ["east_walk", "thinking"],
			["river_lookout", "guitar"], ["river_lookout", "thinking"]]:
		_place_for_habit(village, index, visit[0])
		village.game_seconds += float(Catalog.HABITS.hachiware.cooldown) + 1.0
		habits.tick(village)
		village.game_seconds += Rules.MIN_IDLE_SECONDS + 0.01
		habits.tick(village)
		var playing: Dictionary = habits._active
		_check(not playing.is_empty() and playing.habit.key == visit[1],
			"cross-location rotation chooses %s at %s" % [visit[1], visit[0]])
		if not playing.is_empty():
			village.game_seconds += Rules.duration(playing.habit) + 0.01
			habits.tick(village)
	state.phase = "recover"
	state.remaining = 1000.0
	for other: Node2D in village.resident_nodes:
		other.show()


func _test_roadside(village: Node) -> void:
	var index := _index(village, "kurimanju")
	var state: Dictionary = village.resident_states[index]
	var actor: Node2D = village.resident_nodes[index]
	var habits: RefCounted = village.resident_habits
	var sip: Dictionary = Catalog.by_resident.kurimanju.back()
	for action in ["east_walk", "event_walk", "explore_walk", "river_lookout"]:
		var pause := {"id": state.id, "action": action, "phase": "act", "remaining": 8.0}
		if action == "explore_walk":
			pause.phase = "explore_pause"
		_check(Rules.choices(pause, 0, 0, false).has(sip), action + " can offer a roadside snack")
		pause.remaining = Rules.duration(sip) + Rules.FINISH_MARGIN - 0.01
		_check(not Rules.choices(pause, 0, 0, false).has(sip), action + " avoids an unfinished bite")
		pause.phase = "travel"
		_check(not Rules.eligible(pause, true, true), action + " cannot start eating or drinking while walking")
	village._schedule_next_action(index, "east_walk")
	_check(_arrive(village, index, "east_walk"), "Kurimanju walks to a real roadside stop")
	actor.show_cue("", 0.0)
	habits.tick(village)
	village.game_seconds += Rules.MIN_IDLE_SECONDS + 0.01
	habits.tick(village)
	var active: Dictionary = habits._active
	var expected := "sausage_sip" if ResourceLoader.exists(sip.sheet) else "deep_breath"
	_check(active.get("id") == state.id and active.habit.key == expected, "the roadside starts " + expected)
	if active.is_empty() or active.habit != sip:
		return
	var position: Vector2 = actor.position
	var meal: float = state.last_meal_at
	var ready: float = habits.ready_at.kurimanju
	village.game_seconds += _beat_time(sip, 8)
	habits.tick(village)
	_check(active.beat == 8 and active.cue.visible and active.cue.text == "캬아~" and actor.position == position,
		"the bite and sip reach the exhale without shifting the feet")
	village.live_sessions.on_connection(true)
	village.live_sessions.on_snapshot([])
	village.live_sessions.preferences["codex:" + SESSION] = index
	_session(village, false)
	_check(habits._active.is_empty() and not _visible_pose(actor) and actor.sprite.self_modulate.a == 1.0
		and String(state.phase).begins_with("live_") and state.last_meal_at == meal and habits.ready_at.kurimanju == ready,
		"session input immediately replaces the roadside pose without recording a meal or retry")
	_session(village, true)


func _test_helper_refresh(village: Node) -> void:
	var index := _index(village, "shisa")
	var state: Dictionary = village.resident_states[index]
	var actor: Node2D = village.resident_nodes[index]
	state.goal_id = 33
	actor.position = village.path_graph.get_point_position(33)
	state.position = actor.position
	_check(village.request_armor_visit(index, "ramen_help"), "Shisa accepts the counter shift")
	village._schedule_next_action(index)
	_check(_arrive(village, index, "ramen_help"), "Shisa reaches the serving counter")
	actor.show_cue("", 0.0)
	var habits: RefCounted = village.resident_habits
	village.venue_selector.select(0)
	village._open_venue_panel()
	habits.tick(village)
	village.game_seconds += Rules.MIN_IDLE_SECONDS + 0.01
	habits.tick(village)
	_check(habits._active.get("id") == "shisa", "the room begins showing a helper gesture")
	if habits._active.is_empty():
		return
	var started: float = habits._active.started
	var ready: float = habits.ready_at.shisa
	var habit: Dictionary = habits._active.habit
	village.game_seconds += 0.65
	habits.tick(village)
	var beat: int = habits._active.beat
	for deferred in [true, false]:
		village._refresh_venue_panel()
		if deferred:
			await process_frame
		habits.tick(village)
		var current: Dictionary = habits._active
		_check(current.get("habit") == habit and current.started == started and current.beat == beat
			and current.pose.texture == current.frames[beat].texture and current.pose.get_parent() == village.venue_actors.front()
			and current.view.self_modulate.a == 0.0 and habits.ready_at.shisa == ready,
			"refreshing the same counter keeps the pose and clock without restarting the cooldown")
	state.ramen_greet_until = village.game_seconds + 0.85
	habits.tick(village)
	_check(habits._active.is_empty() and village.venue_actors.front().self_modulate.a == 1.0,
		"an actual greeting still takes priority after a counter refresh")


func _test_snack_and_preemption(village: Node, habits: RefCounted, kuri: int) -> void:
	var state: Dictionary = village.resident_states[kuri]
	var actor: Node2D = village.resident_nodes[kuri]
	_check(float(habits.ready_at.kurimanju) > village.game_seconds, "completed sip starts a resident cooldown")
	for step in 12:
		village.tick_game(0.25)
	_check(habits._active.is_empty(), "rest continues without a second sip")
	village.game_seconds = float(habits.ready_at.kurimanju) + 0.1
	village.placed_props["snack_basket"] = true
	var peer := _index(village, "hachiware")
	# Hachiware can now offer an apple at the basket. Keep the focus on
	# interrupting Kurimanju's own sip in this test.
	habits.ready_at.hachiware = village.game_seconds + 15.0
	_place_for_habit(village, kuri, "snack_basket", 0)
	_place_for_habit(village, peer, "snack_basket", 1)
	village.pair_session = {"indices": [kuri, peer], "action": "snack_basket"}
	village._start_pair(kuri, peer)
	for member: int in [kuri, peer]:
		village.resident_nodes[member].show_cue("", 0.0)
	for step in 4:
		village.tick_game(0.25)
	_check(habits._active.get("id") == "kurimanju" and state.phase == "pair_act",
		"one sip also plays during a real snack pair's stationary phase")
	var prior_cooldown: float = habits.ready_at.kurimanju
	var prior_log_count: int = village.activity_log.size()
	village.live_sessions.on_connection(true)
	village.live_sessions.on_snapshot([])
	village.live_sessions.preferences["codex:" + SESSION] = kuri
	_session(village, false)
	_check(habits._active.is_empty() and actor.sprite.visible and actor.sprite.self_modulate.a == 1.0 \
		and not _visible_pose(actor),
		"real session signal clears the visual before the next simulation tick")
	_check(String(state.phase).begins_with("live_") and village.pair_session.is_empty()
		and village.activity_log.size() == prior_log_count, "AI gets the slot immediately and the snack remains unfinished")
	for step in 240:
		if state.phase == "live_act":
			break
		village.tick_game(0.25)
	_check(state.phase == "live_act" and not _visible_pose(actor), "AI pose reaches the workstation without a habit overlay")
	_session(village, true)
	for step in 160:
		village.tick_game(0.25)
		if not village.live_requests.has(kuri):
			break
	_check(not village.live_requests.has(kuri) and not String(state.phase).begins_with("live_") \
		and not _visible_pose(actor) and float(habits.ready_at.kurimanju) == prior_cooldown,
		"real release returns to routine without replaying the interrupted habit")


func _test_cast(village: Node, capture: String) -> void:
	var habits: RefCounted = village.resident_habits
	var clips := {}
	for id: String in Catalog.HABITS:
		var beats: Array = Catalog.HABITS[id].beats
		var animation: String = beats[0][0]
		_check(not clips.has(animation) and not Catalog.HABITS[id].note.is_empty(), id + " has a distinct habit")
		clips[animation] = true
		_check(beats.map(func(beat: Array): return beat[1]) == range(8), id + " finishes all eight poses")
		if id == "usagi":
			_check(animation == "clip_usagi_unique_03_S", "Usagi jumps on a walk without pulling weeds")
		var index := _index(village, id)
		var state: Dictionary = village.resident_states[index]
		var actor: Node2D = village.resident_nodes[index]
		var first: String = Catalog.HABITS[id].actions[0]
		_place_for_habit(village, index, first)
		state.remaining = 10.0
		actor.show_cue("", 0.0)
		for other: Node2D in village.resident_nodes:
			other.visible = other == actor
		if not capture.is_empty():
			_frame_resident(village, actor.position)
		village.game_seconds += 6.0
		if id == "momonga":
			var peer: Node2D = village.resident_nodes[_index(village, "chiikawa")]
			peer.position = actor.position + Vector2(240, 0)
			for other: Node2D in village.resident_nodes:
				other.visible = other in [actor, peer]
			village.tick_game(0.75)
			_check(habits._active.is_empty(), "Momonga waits for a nearby audience")
			peer.position = actor.position + Vector2(128, 0)
		village.tick_game(0.75)
		var active: Dictionary = habits._active
		_check(active.get("id") == id and _visible_pose(actor), id + " loads the specific existing pose")
		if active.get("id") == id:
			var size := 128
			var pivot := Geometry.FOOT_PIVOT
			_check(_registered(active.pose, pivot, size), id + " uses its fixed canvas")
			_check(not Rules.can_start(state, village.game_seconds, habits.ready_at[id], true),
				id + " has a repeat limit")
			if not capture.is_empty():
				for beat in Catalog.HABITS[id].beats.size():
					if beat > 0:
						village.game_seconds = float(active.started) + _beat_time(Catalog.HABITS[id], beat)
						village.tick_game(FRAME_DELTA)
					await process_frame
					await RenderingServer.frame_post_draw
					var viewport_image := root.get_texture().get_image()
					var center := viewport_image.get_size() / 2
					var region := viewport_image.get_region(Rect2i(center - Vector2i(155, 235), Vector2i(310, 470)))
					region.save_png(capture.path_join("%s_%d.png" % [id, beat]))
			if id == "hachiware":
				_test_event_priority(village, actor)
		state.phase = "recover"
		state.remaining = 1000.0
		village.tick_game(0.25)
		_check(habits._active.is_empty() and actor.sprite.visible and actor.sprite.self_modulate.a == 1.0,
			id + " returns to the underlying actor")


func _test_event_priority(village: Node, actor: Node2D) -> void:
	var event := {"event_id": "habit-preemption-fixture", "id": "V23", "phase": "action",
		"resident_ids": ["hachiware"], "definition": {"duration_seconds": 4.0}}
	village.life_events._active = event
	village.life_event_view.apply(event, village.resident_nodes)
	village.resident_habits.tick(village)
	_check(not _visible_pose(actor) and not actor.sprite.visible
		and actor.get_node_or_null("IdleLifeEventVisual") != null,
		"the existing life-event overlay supersedes the habit and keeps its own visibility")
	village.life_event_view.clear()
	village.life_events._active.clear()
	_check(actor.sprite.visible and actor.sprite.self_modulate.a == 1.0,
		"the life event restores the regular actor after habit preemption")


func _session(village: Node, complete: bool) -> void:
	village.live_sessions.on_session({"key": "codex:" + SESSION, "provider": "codex", "sessionId": SESSION,
		"eventSequence": 2 if complete else 1, "lastEvent": "turn_completed" if complete else "turn_started",
		"lifecycle": "completed" if complete else "running", "currentActivity": "coding", "connected": true,
		"taskProgress": {"startedAt": 1}})


func _index(village: Node, id: String) -> int:
	return village.resident_states.find_custom(func(row: Dictionary): return row.id == id)


func _visible_pose(actor: Node2D) -> bool:
	var pose := actor.get_node_or_null("HabitPose") as Sprite2D
	return pose != null and pose.is_visible_in_tree()


func _registered(pose: Sprite2D, pivot: Vector2, size: int) -> bool:
	return pose.texture.get_size() == Vector2(size, size) \
		and (pose.position + (pivot - pose.texture.get_size() * 0.5) * pose.scale).is_equal_approx(
			Vector2(0, Geometry.AGENT_GROUND_SINK))


func _frame_resident(village: Node, at: Vector2) -> void:
	var camera: Camera2D = village.camera_controller.camera
	camera.position = at + Vector2(0, -76)
	camera.zoom = Vector2(2.5, 2.5)
	camera.position_smoothing_enabled = false
	camera.force_update_scroll()
	village.get_node("UI").hide()
	for passer: Node2D in village.background_mobs + village.neighborhood_passers:
		passer.hide()


func _beat_time(habit: Dictionary, beat: int) -> float:
	var result := 0.0
	for previous in beat:
		result += float(habit.beats[previous][2])
	return result


func _save_capture(directory: String, frames: Array[Image]) -> void:
	for index in frames.size():
		var error := frames[index].save_png(directory.path_join("frame_%03d.png" % index))
		if error != OK:
			push_error("Could not save rendered frame %d: %s" % [index, error_string(error)])
			break
