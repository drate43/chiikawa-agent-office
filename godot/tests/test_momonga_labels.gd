extends "res://tests/test_momonga_encounter.gd"

var sequence := ""
var sequence_frame := 0
var gui := false


func _run() -> void:
	root.size = Vector2i(900, 600)
	gui = DisplayServer.get_name() != "headless"
	for zoom in [0.8, 1.0, 1.55]:
		for panels_hidden in [true, false]:
			await _fixture()
			world.village_view_mode = panels_hidden
			world.control_panel.update_village_panels()
			world.camera.zoom = Vector2.ONE * zoom
			if zoom == 1.55:
				world.camera.position.y -= 20.0
			if not panels_hidden:
				# Frame the same guests inside the exposed world, beside the panel.
				var center_x := 425.0 if zoom == 0.8 else 297.0
				world.camera.position.x += 45.0 + (450.0 - center_x) / zoom
				world.camera.position.y = world.ZONES.rest.y + 105.0 - 50.0 / zoom
			world.camera.force_update_scroll()
			sequence = "z%s-%s" % [str(zoom).replace(".", "_"), "H" if panels_hidden else "panels"]
			sequence_frame = 0
			DirAccess.make_dir_recursive_absolute("/private/tmp/task60-" + sequence)
			world.status_label.text = "Task60 · 로컬 PoC · 미승인 · fixture · Live NOT_TESTED\n" + sequence
			world.guest_visitors.start_momonga_guest_demo()
			await _step()
			var kuri: Label = world.guest_visitors.rest_guest.get_node("GuestLabel")
			var momo: Label = world.guest_visitors.momonga_guest.get_node("GuestLabel")
			_check(not _rect(kuri).intersects(_rect(momo)), "rendered guest nameplates separate " + sequence)
			_check(kuri.visible and momo.visible and momo.text.contains("미승인"), "PoC status visible without speech")
			_check(root.get_visible_rect().encloses(_rect(kuri)) and root.get_visible_rect().encloses(_rect(momo)), "guest labels not clipped")
			if not panels_hidden:
				for label in [kuri, momo]:
					_check(not _rect(label).intersects(world.minimap.get_global_rect()) and not _rect(label).intersects(world.control_panel.controls_host.get_global_rect()), "guest labels clear of panels/minimap")
			var greeted := false
			var replied := false
			recording = true
			for _tick in range(1800):
				await _step()
				var phase: String = world.guest_visitors.momonga_encounter.get("phase", "")
				if phase in ["greet", "reply"]:
					var speech: Label = world.social_effects[0]
					var bounds := _rect(speech)
					_check(root.get_visible_rect().encloses(bounds), "speech not clipped " + sequence)
					_check(not world.guest_visitors.momonga_hidden_labels.is_empty(), "colliding labels hidden")
					var labels: Array[Label] = world.agent_labels + world.agent_badges
					labels.append(kuri)
					labels.append(momo)
					for label in labels:
						var collides := bounds.grow(3).intersects(_rect(label))
						_check(label.visible != collides, "only colliding labels hidden " + sequence)
					if (phase == "greet" and not greeted) or (phase == "reply" and not replied):
						await _capture(phase)
					greeted = greeted or phase == "greet"
					replied = replied or phase == "reply"
				if world.guest_visitors.momonga_encounter.is_empty():
					break
			recording = false
			_check(greeted and replied and world.guest_visitors.momonga_hidden_labels.is_empty(), "continuous greet/reply/completion")
			_check(kuri.visible and momo.visible and world.agent_labels[0].visible, "completion restores labels")
			world.status_label.text = "Task60 · 로컬 PoC · 미승인 · fixture · Live NOT_TESTED\n" + sequence
			await _capture("restored")
			_check(not world.input_router.select_actor_at(world.guest_visitors.momonga_guest.global_position + Vector2(0, -48)), "guest is not an actor click target")
			_check(world.input_router.select_actor_at(world.agents[0].global_position + Vector2(0, -48)), "actor hit test preserved")
			if panels_hidden and zoom == 1.0:
				world.selected_agent = 1
				var click := InputEventMouseButton.new()
				click.button_index = MOUSE_BUTTON_LEFT
				click.pressed = true
				click.position = world.agents[0].get_global_transform_with_canvas() * Vector2(0, -48)
				root.push_input(click, true)
				# Selection happens on a non-drag release (docs/IDLE_GAME_P2_EXECUTION_2026-10-30.md).
				click.pressed = false
				root.push_input(click, true)
				await process_frame
				_check(world.selected_agent == 0, "viewport click passes labels")
			world.monitor_panel.hide()
			world.controllers[0].clear_assignment()
			world.controllers[0].behavior_state = "Resting"
			world.guest_visitors.momonga_encounter_cooldown = 0
			world.agents[0].route.clear()
			world.agents[0].clear_reaction()
			world.guest_visitors.tick_momonga_encounter(0)
			world.agents[0].position = world.guest_visitors.momonga_encounter.destination
			world.agents[0]._arrive()
			world.guest_visitors.tick_momonga_encounter(0)
			world.cast.assign_agent_state(0, "coding")
			_check(world.guest_visitors.momonga_hidden_labels.is_empty() and kuri.visible and momo.visible and world.agent_labels[0].visible, "work cancellation restores labels immediately")
			_check(world.controllers[0].agent_activity == "coding", "work priority")
			world.guest_visitors.stop_momonga_guest_demo()
			_check(world.guest_visitors.momonga_hidden_labels.is_empty() and world.agent_labels[0].visible, "NPC exit restores labels")
	for phase in ["greet", "reply"]:
		for interruption in ["remove", "stop"]:
			await _fixture()
			world.guest_visitors.start_momonga_guest_demo()
			world.guest_visitors.tick_momonga_encounter(0)
			world.agents[0].position = world.guest_visitors.momonga_encounter.destination
			world.agents[0]._arrive()
			world.guest_visitors.tick_momonga_encounter(0)
			if phase == "reply":
				world.guest_visitors.tick_momonga_encounter(1.1)
			var kuri: Label = world.guest_visitors.rest_guest.get_node("GuestLabel")
			if interruption == "remove":
				world.guest_visitors.momonga_guest.queue_free()
				world.guest_visitors.tick_momonga_encounter(0)
			else:
				world.guest_visitors.stop_momonga_guest_demo()
			_check(world.guest_visitors.momonga_hidden_labels.is_empty() and world.agent_labels[0].visible and kuri.visible, "exit/removal restores during " + phase)
	# Rendered screen-edge clamping, preserving an already hidden label.
	await _fixture()
	world.guest_visitors.start_momonga_guest_demo()
	world.guest_visitors.tick_momonga_encounter(0)
	world.agents[0].position = world.guest_visitors.momonga_encounter.destination
	world.agents[0]._arrive()
	world.guest_visitors.tick_momonga_encounter(0)
	world.agent_labels[1].hide()
	for edge in [Vector2(-430, -260), Vector2(430, 260)]:
		world.camera.position = world.agents[0].position + edge
		world.camera.force_update_scroll()
		world.guest_visitors.update_momonga_speech_labels()
		_check(root.get_visible_rect().encloses(_rect(world.social_effects[0])), "edge clamp")
	world.guest_visitors.stop_momonga_guest_demo()
	_check(not world.agent_labels[1].visible, "unrelated previously hidden label stays hidden")
	main.free()
	print("MOMONGA LABELS %s: 900x600 min/default/max zoom, H/panels, rendered bounds, speech priority, restoration, hit testing; fixture only; Live NOT_TESTED" % ["PASS" if failures == 0 else "FAIL"])
	quit(1 if failures else 0)


func _rect(label: Label) -> Rect2:
	return label.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, label.size)


func _capture(phase: String, landmark: bool = true) -> void:
	if not gui:
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	_check(image.get_size() == Vector2i(900, 600) and DisplayServer.window_get_size() == Vector2i(900, 600), "actual 900x600 GUI")
	if landmark:
		image.save_png("/private/tmp/task60-" + sequence + "-" + phase + ".png")
	else:
		image.save_png("/private/tmp/task60-" + sequence + "/%05d.png" % sequence_frame)
		sequence_frame += 1
