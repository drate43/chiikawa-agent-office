extends "res://tests/test_idle_armor_requests_world.gd"

const FIELD_WORKERS := ["shisa", "kani", "rakko", "kurimanju", "momonga"]
const SERVE_CLIP := "shisa_v1_serve"


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error("IDLE ACTION CLIP SCOPE FAIL: " + message)


func _run() -> void:
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	var village := _spawn()
	var expected := {
		"cushion": "context_sleeping", "work": "grass_pull", "live_work": "codex_idle",
		"shade": "shade_seat_local", "garden_tend": "garden_look_local",
		"leisure": "idle", "share": "canon_share", "friend": "canon_friend", "tidy": "gathering", "garden_flower": "surprised",
		"garden_receive": "receive_reward", "eat": "ramen_dining", "shared_meal": "eating",
		"live_coding": "grass_pull", "live_researching": "gathering",
		"live_planning": "studying", "live_reviewing": "sticker_work",
		"live_testing": "qualification_exam", "live_debugging": "hunting",
			"live_waiting": "waiting", "live_failed": "codex_disappointed",
			"live_interrupted": "codex_surprised", "live_test_passed": "unique_03",
			"live_test_failed": "codex_surprised"
	}
	var eating_times := []
	for index in range(village.resident_nodes.size()):
		var actor: Node2D = village.resident_nodes[index]
		var declared_ids: Array = village.content.residents[index].get("action_clip_ids", [])
		var available_ids: Array = village.content.action_clip_ids + declared_ids
		if index < 3:
			_check(actor.clips.animation_ids.size() == available_ids.size(),
				"%s loads its available village clips" % actor.character_id)
			for animation in actor.clips.frames.get_animation_names():
				var poses := {}
				var frames: SpriteFrames = actor.sprite.sprite_frames
				for frame in frames.get_frame_count(animation):
					var img := frames.get_frame_texture(animation, frame).get_image()
					poses[hash(img.get_data())] = true
					_check(img.get_used_rect().has_area() and Rect2i(1,1,126,126).encloses(img.get_used_rect()),
						"%s %s within bounds" % [actor.character_id, animation])
				_check(frames.get_frame_count(animation)==8 and poses.size() >= 3,
					"%s %s animated Blender clip" % [actor.character_id, animation])
		for clip_id in actor.clips.animation_ids:
			_check(available_ids.has(clip_id), "%s has no out-of-scope %s clip" % [actor.character_id, clip_id])
		for clip_id in declared_ids:
			_check(actor.clips.animation_ids.has(clip_id), "%s loads its declared %s clip" % [actor.character_id, clip_id])
		_check(actor.clips.animation_ids.has(SERVE_CLIP) == (actor.character_id == "shisa"),
			"only Shisa loads the ramen service clip")
		if actor.character_id in ["kani", "rakko"]:
			actor.play_action("bookbrowse", Vector2.DOWN)
			var reading := "clip_kani_v1_book_S" if actor.character_id == "kani" else "clip_rakko_v1_read_S"
			_check(actor.sprite.animation == reading, "%s opens the loaded book at the bookstall" % actor.character_id)
		if actor.character_id == "rakko":
			var grass := &"clip_rakko_dir05_grass_pull_S"
			for work_action in ["work", "work_hard", "work_unique", "live_coding"]:
				actor.play_action(work_action, Vector2.LEFT)
				actor._process(0.2)
				_check(actor.sprite.animation == &"clip_rakko_dir05_grass_pull_S" and is_zero_approx(actor.sprite.rotation),
					"Rakko keeps the grounded front pose for " + work_action)
			var frames: SpriteFrames = actor.sprite.sprite_frames
			for frame in 4:
				var ms := 1000.0 * frames.get_frame_duration(grass, frame) / frames.get_animation_speed(grass)
				_check(absf(ms - [720.0, 180.0, 150.0, 1350.0][frame]) < 0.01,
					"Rakko displays the authored duration after merging, frame %d" % frame)
			for scout_action in ["labor_scout", "live_debugging"]:
				actor.play_action(scout_action, Vector2.RIGHT)
				_check(actor.sprite.animation == &"clip_context_hunting_S", "Rakko carries the sword for " + scout_action)
		actor.play_action("look", Vector2.LEFT)
		_check(actor.sprite.animation == "idle_W", "observation follows the subject without a garden prop")
		for result in ["", "passed", "failed"]:
			actor.play_live_state({"status": "working", "gesture": "idle", "test_result": result})
			_check(actor.sprite.animation == &"idle_S", actor.character_id + " leaves work without stale reactions")
		if index >= 3:
			actor.play_action("work", Vector2.DOWN)
			actor._process(0.2)
			_check(is_zero_approx(actor.sprite.rotation), actor.character_id + " moves its hands without tilting the sprite")
			actor.play_action("walk", Vector2.RIGHT)
			_check(actor.sprite.animation == "walk_E", "%s uses its Blender directional walk" % actor.character_id)
			actor.play_action("rest", Vector2.DOWN)
			_check(actor.sprite.animation == "idle_S", "%s uses its Blender idle" % actor.character_id)
			continue
		var eating := &"clip_eating_S"
		var poses_ms: Array[int] = []
		var merged: SpriteFrames = actor.sprite.sprite_frames
		for frame in merged.get_frame_count(eating):
			poses_ms.append(roundi(1000.0 * merged.get_frame_duration(eating, frame) / merged.get_animation_speed(eating)))
		_check(poses_ms.size() == 8 and poses_ms.min() < poses_ms.max(),
			"%s pauses between bites in the loaded animation" % actor.character_id)
		_check(not eating_times.has(poses_ms), "%s has an individual eating rhythm" % actor.character_id)
		eating_times.append(poses_ms)
		for action in expected:
			actor.play_action(action, Vector2.RIGHT)
			if action == "live_work" and actor.character_id == "usagi":
				_check(actor.sprite.animation == &"idle_E", "generic work pause respects Usagi’s usual pose")
				actor.play_live_state({"status": "working", "gesture": "work"})
				_check(actor.sprite.animation == &"idle_S", "no fixed dot-eye face at an unclassified work stop")
				continue
			if action == "leisure" or (action == "share" and actor.character_id == "usagi"):
				_check(actor.sprite.animation == "idle_E", "%s keeps empty hands and facing before a gesture" % actor.character_id)
				continue
			var expected_clip: String = expected[action]
			if action == "live_test_passed":
				expected_clip = actor.character_id + "_unique_03"
			var expected_direction := "E" if action == "live_debugging" else "S"
			_check(actor.sprite.animation == "clip_%s_%s" % [expected_clip, expected_direction],
				"%s %s retains its clip and east-to-front fallback" % [actor.character_id, action])
		actor.play_action("work_hard", Vector2.DOWN)
		_check(actor.sprite.animation == "clip_grass_pull_hard_S", "%s has the hard pull clip" % actor.character_id)
		actor.play_action("work_unique", Vector2.DOWN)
		_check(actor.sprite.animation == "clip_%s_unique_01_S" % actor.character_id,
			"%s has its character-specific work clip" % actor.character_id)
		actor.play_action("live_unique_02", Vector2.DOWN)
		_check(actor.sprite.animation == "clip_%s_unique_02_S" % actor.character_id,
			"%s has its character-specific encounter clip" % actor.character_id)
	_dispose(village)
	for resident_id: String in FIELD_WORKERS:
		await _check_field_work(resident_id)
	print("IDLE ACTION CLIP SCOPE: %s (%d/%d)" % ["PASS" if failures == 0 else "FAIL", checks - failures, checks])
	quit(0 if failures == 0 else 1)


func _check_field_work(resident_id: String) -> void:
	var village := _spawn()
	village.environment_elapsed_offset = 200.0 - village.game_seconds
	var index: int = village.resident_states.find_custom(func(state: Dictionary) -> bool: return state.id == resident_id)
	_check(index >= 0, "%s is on the roster" % resident_id)
	if index < 0:
		_dispose(village)
		return
	var actor: Node2D = village.resident_nodes[index]
	var start: Vector2 = actor.position
	var materials: int = village.materials
	_check(village.request_armor_visit(index, "labor"), "%s accepts a weeding ticket" % resident_id)
	village._schedule_next_action(index)
	var state: Dictionary = village.resident_states[index]
	# Advance ambient traffic too. A motionless patrol can block the route to the field.
	for step in 5400:
		if state.action != "work" or state.phase == "act":
			break
		village.tick_game(1.0 / 60.0)
	var arrived: bool = state.action == "work" and state.phase == "act"
	_check(arrived and actor.position.distance_to(start) > 30.0,
		"%s walks to the field (action %s, phase %s, position %s, goal %s, start %s)" % [
			resident_id, state.action, state.phase, actor.position, state.goal, start])
	if arrived:
		_check(village.content.activities.work.approaches.any(func(id: Variant) -> bool: return int(id) == int(state.goal_id))
			and actor.position.distance_to(village.path_graph.get_point_position(int(state.goal_id))) <= 1.0,
			"%s reaches a reserved work plot" % resident_id)
		_check(village.materials == materials, "%s has not earned materials on arrival" % resident_id)
		var animation := "clip_rakko_dir05_grass_pull_S" if resident_id == "rakko" else "clip_%s_v1_field_work_S" % resident_id
		_check(actor.sprite.animation == animation, "%s uses its weeding clip on arrival" % resident_id)
		_check(actor.sprite.sprite_frames.has_animation(animation) and actor.sprite.sprite_frames.get_frame_count(animation) > 1,
			"%s weeding clip has multiple frames" % resident_id)
		if resident_id == "rakko":
			_check(village._embedded_grass_plot == int(state.goal_id), "Rakko's embedded grass covers just his field plot")
			actor.hide()
			village._refresh_embedded_grass()
			_check(village._embedded_grass_plot == -1, "hiding the actor reveals the field tuft again")
			actor.show()
			village._refresh_embedded_grass()
		var args := OS.get_cmdline_user_args()
		if not args.is_empty() and DisplayServer.get_name() != "headless":
			village.camera_controller.frame_area(Rect2(actor.position - Vector2(360, 260), Vector2(720, 500)))
			village.camera_controller.camera.force_update_scroll()
			await process_frame
			RenderingServer.force_draw()
			var path := args[0].path_join("field_work_%s.png" % resident_id)
			_check(root.get_texture().get_image().save_png(path) == OK, "captured %s in the field" % resident_id)
	_dispose(village)
