extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var village = load("res://scenes/idle_village.tscn").instantiate()
	village.save_path = "/tmp/interior-game-%d.json" % OS.get_process_id()
	village.settings_path = "/tmp/interior-settings-%d.cfg" % OS.get_process_id()
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	village.set_physics_process(false)
	for shape in [Vector2i(800, 500), Vector2i(1440, 810)]:
		root.size = shape
		for room in ["home", "ramen", "night_home"] if args[1] == "after" else ["home", "ramen"]:
			village.venue_visits.cancel("chiikawa")
			var state: Dictionary = village.resident_states[0]
			village.environment_elapsed_offset = 560 if room == "night_home" else 200
			state.action = "eat" if room == "ramen" else "home"
			state.phase = "travel"
			state.route = PackedVector2Array([village.resident_nodes[0].position])
			state.route_index = 0
			state.goal_id = 35
			village._tick_resident(0, 0.25)
			village.venue_selector.select(0 if room == "ramen" else 1)
			village._open_venue_panel()
			for i in 5: await process_frame
			RenderingServer.force_draw()
			var img := root.get_texture().get_image()
			var file := "%s/%s_%s_%dx%d.png" % [args[0], args[1], room, shape.x, shape.y]
			print(file, " ", img.get_size(), " ", village.venue_image.get_global_rect(), " ", village.venue_actors[0].animation, " ", state.action, " ", village.resident_nodes[0].current_action)
			img.save_png(file)
	if args[1] == "after":
		village.environment_elapsed_offset = 200
		village.venue_panel.hide()
		village.live_sessions.on_connection(true)
		village.live_sessions.on_snapshot([])
		village.live_sessions.on_session({"key":"codex:interior-fixture","provider":"codex",
			"sessionId":"interior-fixture","eventSequence":1,"lastEvent":"turn_started",
			"lifecycle":"running","currentActivity":"coding","connected":true,"taskProgress":{"startedAt":1}})
		var actor: Node2D = village.resident_nodes[0]
		for step in 600:
			village.tick_game(0.25)
			if village.resident_states[0].phase == "live_act":
				break
		village.camera_controller._set_zoom(village.camera_controller.full_zoom * 2.4)
		village.camera_controller.move_to(actor.position)
		village.camera_controller.camera.force_update_scroll()
		village._layout_resident_labels()
		for i in 3: await process_frame
		var view_bounds := Rect2(Vector2.ZERO, Vector2(root.size))
		print("provider fixture: ", actor.session_badge_label.text, ", caption: ", actor.cue_label.text,
			", badge fits: ", view_bounds.encloses(actor.session_badge_label.get_global_transform_with_canvas() * Rect2(Vector2.ZERO,actor.session_badge_label.size)),
			", cue fits: ", view_bounds.encloses(actor.cue_label.get_global_transform_with_canvas() * Rect2(Vector2.ZERO,actor.cue_label.size)),
			", occupancy: ", village.venue_visits.snapshot(), ", alpha: ", actor.session_badge_label.self_modulate.a)
		RenderingServer.force_draw()
		root.get_texture().get_image().save_png(args[0]+"/provider_fixture.png")
		actor = village.resident_nodes[1]
		actor.play_action("rest", Vector2.DOWN)
		actor.show()
		var face_offset: Vector2 = actor.sprite_bounds().get_center() - actor.position
		actor.position = root.canvas_transform.affine_inverse() * village.decor_button.get_global_rect().get_center() - face_offset
		for mode in ["before_H", "after_H"]:
			if mode == "after_H": village._toggle_observation_mode()
			for i in 3: await process_frame
			RenderingServer.force_draw()
			root.get_texture().get_image().save_png(args[0]+"/hud_fixture_"+ mode +".png")
	village.free()
	quit()
