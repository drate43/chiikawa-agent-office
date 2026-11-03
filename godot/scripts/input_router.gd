extends Node

# Input actions (WASD/arrows), world-level key and mouse handling after the camera, visibility and debug
# modules had their turn, and actor/agent selection. `_input` (F1 and room Esc) stays on the world.
var world


func setup_input() -> void:
	var bindings := {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP],
		"move_down": [KEY_S, KEY_DOWN],
	}
	for action in bindings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for keycode in bindings[action]:
			var event := InputEventKey.new()
			event.physical_keycode = keycode
			InputMap.action_add_event(action, event)


func handle_unhandled_input(event: InputEvent) -> void:
	if world.house_interior.room.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_P, KEY_C]:
		var focus_owner := get_viewport().gui_get_focus_owner()
		if not world.control_panel.controls_help.visible and (focus_owner == null or focus_owner == world.monitor_panel.agent_list):
			if event.keycode == KEY_P:
				world.explorer.toggle()
			elif is_instance_valid(world.explorer.actor):
				world.explorer.follow_camera = true
				world.status_label.text = "체험 캐릭터 따라가기 · WASD/방향키: 걷기 · P: 종료"
			get_viewport().set_input_as_handled()
		return
	if world.camera_director.handle_unhandled_input(event) or world.actor_visibility.handle_unhandled_input(event) or world.debug_overlay.handle_unhandled_input(event):
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_BRACKETLEFT, KEY_BRACKETRIGHT]:
		if world.monitor_panel == null or not world.monitor_panel.visible or world.monitor_panel.view_mode.selected != 0:
			return
		var focus_owner := get_viewport().gui_get_focus_owner()
		if focus_owner != null and focus_owner != world.monitor_panel.agent_list:
			return
		world.monitor_panel.select_adjacent_live_agent(-1 if event.keycode == KEY_BRACKETLEFT else 1)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_H:
		var focus_owner := get_viewport().gui_get_focus_owner()
		if focus_owner != null and not focus_owner is ItemList:
			return
		if world.camera_director.auto_camera_tour:
			world.camera_director.tour_forced_village_view = false
		world.village_view_mode = not world.village_view_mode
		world.control_panel.update_village_panels()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE and (is_instance_valid(world.guest_visitors.momonga_guest) or is_instance_valid(world.guest_visitors.shisa_guest)):
		world.guest_visitors.stop_shisa_guest_demo()
		world.guest_visitors.stop_momonga_guest_demo()
		get_viewport().set_input_as_handled()
		return
	if world.mock_demo.handle_unhandled_input(event):
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed and event.double_click:
			var clicked: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * event.position
			if world.house_interior.house_at(clicked).is_empty() and not (world.expanded_map and not world.pending_existing_map and Rect2(world.house_interior.door_position() + Vector2(-48, -112), Vector2(96, 132)).has_point(clicked)):
				if tap_actor_at(clicked):
					world.camera_director.left_click_ready = false
					get_viewport().set_input_as_handled()
					return
		if event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and world.camera_director.left_click_ready:
			world.camera_director.left_click_ready = false
			var clicked: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * event.position
			var sleeper: int = world.venue_visits.home_sleeper_at(clicked)
			if sleeper >= 0:
				# The nap mark first: it can sit on the painted Chiikawa home while another character naps at that door.
				world.house_interior.open_sleeper(sleeper)
				get_viewport().set_input_as_handled()
			elif not world.house_interior.house_at(clicked).is_empty():
				world.house_interior.open_house(world.house_interior.house_at(clicked))
				get_viewport().set_input_as_handled()
			elif world.expanded_map and not world.pending_existing_map and Rect2(world.house_interior.door_position() + Vector2(-48, -112), Vector2(96, 132)).has_point(clicked):
				world.house_interior.open()
				get_viewport().set_input_as_handled()
			elif not select_actor_at(clicked) and world.venue_visits.venue_at(clicked) != null:
				world.house_interior.open_venue(world.venue_visits.venue_at(clicked).data.id)
				get_viewport().set_input_as_handled()


func select_actor_at(world_position: Vector2) -> bool:
	var closest := -1
	var distance := 58.0
	for index in range(world.agents.size()):
		if world.actor_visibility.is_hidden(world.actor_keys[index]):
			continue
		var candidate: Vector2 = world.agents[index].global_position + Vector2(0, -48)
		var measured: float = candidate.distance_to(world_position)
		if measured < distance:
			distance = measured
			closest = index
	var resident_key := ""
	for key in world.resident_manager.orca_residents:
		if world.actor_visibility.is_hidden(key):
			continue
		var measured: float = (world.resident_manager.orca_residents[key].global_position + Vector2(0, -24)).distance_to(world_position)
		if measured < distance:
			distance = measured
			resident_key = key
	if not resident_key.is_empty():
		world.control_panel.controls_host.hide()
		world.monitor_panel.show_agent(resident_key)
		return true
	if closest < 0:
		return false
	select_agent(closest)
	return true


func tap_actor_at(world_position: Vector2) -> bool:
	var closest := -1
	var distance := 58.0
	for index in range(world.agents.size()):
		if world.actor_visibility.is_hidden(world.actor_keys[index]) or not world.agents[index].visible:
			continue
		var candidate: Vector2 = world.agents[index].global_position + Vector2(0, -48)
		var measured: float = candidate.distance_to(world_position)
		if measured < distance:
			distance = measured
			closest = index
	if closest < 0:
		return false
	select_agent(closest)
	return world.cast.tap_agent(closest)


func select_agent(index: int) -> void:
	if index < 0 or index >= world.agents.size():
		return
	world.camera_director.release_to_manual()
	world.selected_agent = index
	world.agent_select.select(index)
	world.control_panel.controls_host.hide()
	world.monitor_panel.show_agent(world.actor_keys[index])
	if not world.control_panel.panels_before_hide.is_empty():
		world.control_panel.panels_before_hide.controls = false
		world.control_panel.panels_before_hide.monitor = true
		world.monitor_panel.hide()
	world.overview.refresh_monitor()
