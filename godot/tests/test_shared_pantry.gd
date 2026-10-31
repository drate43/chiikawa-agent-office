extends "res://tests/test_expandable_district.gd"

var pantry

func _capture(label: String, _actor = null) -> void:
	if not gui:
		return
	world.camera.position = world.ZONES.outer_living + Vector2(40, 0)
	world.camera.reset_smoothing()
	world.camera.force_update_scroll()
	for frame in range(4): await process_frame
	RenderingServer.force_draw()
	var image: Image = root.get_texture().get_image()
	_check(image.get_size() == Vector2i(900, 600) and DisplayServer.window_get_size() == Vector2i(900, 600), "actual separate 900x600 GUI")
	_check(image.save_png(ProjectSettings.globalize_path("res://../docs/images/captures/activities/pantry/task81-" + label + ".png")) == OK, "capture " + label)

func _count() -> int:
	var count := int(pantry.pantry_item)
	for controller in world.controllers:
		count += controller.foraged_items
	return count

func _idle(index: int) -> void:
	world.controllers[index].clear_assignment()
	world.controllers[index].agent_activity = "idle"
	world.registry.records[world.actor_keys[index]]["currentActivity"] = "idle"
	world.agents[index].clear_reaction()
	world.agents[index].controlled = false

func _until_phase(phase: String) -> void:
	for frame in range(7200):
		await physics_frame
		if pantry.visit.get("phase") == phase:
			return
	_check(false, "naturally reached " + phase)

func _run() -> void:
	gui = DisplayServer.get_name() != "headless"
	root.size = Vector2i(900, 600)
	if gui:
		DisplayServer.window_set_size(root.size)
		DisplayServer.window_set_title("Task81 FIXTURE · Live NOT_TESTED · 900x600")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	world = main.get_node("World")
	world.restoration_fixture_mode = true
	world.restoration_save_path = "user://task81_fixture_%d" % OS.get_process_id()
	world.map_settings_path = "user://task81_map_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	world.live_bridge.set_process(false)
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	for frame in range(8): await physics_frame
	world.set_process(false)
	pantry = world.district_rest
	pantry.set_process(true)
	pantry.cooldown = 99999.0
	world.map_switcher.set_map_comparison(true)
	world.village_view_mode = true
	world.control_panel.update_village_panels()
	world.status_label.hide()
	world.camera.zoom = Vector2.ONE
	world.day_night.set_phase(0.5)
	var layer := CanvasLayer.new()
	layer.layer = 100
	root.add_child(layer)
	var label := Label.new()
	label.position = Vector2(12, 12)
	label.text = "Task81 FIXTURE · Live NOT_TESTED\n나눔 바구니 · 게임 전용 채집물 · 실제 협업/생산성 지표 아님"
	label.add_theme_color_override("font_color", Color.BLACK)
	layer.add_child(label)
	for index in range(3): _idle(index)
	# Extra cast is outside this three-character scenario; keep it stationary off the route.
	for index in range(3, world.agents.size()):
		world.controllers[index].set_process(false)
		world.controllers[index].set_physics_process(false)
		world.agents[index].set_physics_process(false)
		world.agents[index].position = Vector2(100, 100)
	_check(not pantry.start(world.actor_keys[0]) and pantry.rest_point.reserved_by == -1, "closed spot denies sharing")
	_open_restoration_fixture()
	_check(_count() == 0, "empty game state")
	await _capture("empty")
	# Only initial placement is synthetic; gathering and all subsequent travel are natural.
	world.agents[0].position = world.ZONES.forest + Vector2(-90, 60)
	world.agents[1].position = world.ZONES.outer_living + Vector2(-120, 75)
	world.agents[2].position = world.ZONES.rest
	world.cast.assign_agent_state(0, "researching")
	for frame in range(2500):
		await physics_frame
		if world.controllers[0].foraged_items == 1: break
	_check(_count() == 1 and world.controllers[0].foraged_items == 1, "A gathers exactly one real cycle item")
	world.controllers[0].dwell_remaining = 0.0
	world.cast.assign_agent_state(0, "idle")
	_check(pantry.owns(world.actor_keys[0]), "carrier Idle routes to existing opened rest spot")
	_check(not pantry.start(world.actor_keys[1]), "single shared reservation")
	await _until_phase("resting")
	_check(pantry.pantry_item and _count() == 1 and world.controllers[0].foraged_items == 0, "Chiikawa deposits one conserved item")
	for repeat in range(3):
		pantry._transfer_item()
		world.cast.assign_agent_state(0, "idle")
	_check(_count() == 1 and pantry.visit.get("sharing") == "deposit", "duplicate transfer/Idle cannot duplicate or withdraw own gift")
	await _capture("deposit")
	pantry.return_home()
	for frame in range(7200):
		await physics_frame
		if pantry.visit.is_empty(): break
	_check(pantry.visit.is_empty() and pantry.rest_point.reserved_by == -1 and _count() == 1, "natural return releases reservation and keeps deposit")
	_idle(1)
	_check(pantry.start(world.actor_keys[1]), "different empty Idle character visits")
	await _until_phase("pickup")
	_check(not pantry.pantry_item and world.controllers[1].foraged_items == 1 and _count() == 1 and not pantry.rest_point.food_visible, "Hachiware picks up before meal")
	await _capture("pickup")
	await _until_phase("resting")
	_check(_count() == 0 and pantry.rest_point.food_visible, "existing meal consumes exactly one")
	await _capture("meal")
	for frame in range(180):
		await physics_frame
		if not pantry.rest_point.food_visible: break
	_check(not pantry.rest_point.food_visible and _count() == 0, "food ends and basket stays empty")
	await _capture("empty-again")
	pantry.cancel()
	# Cancellation before transfer, after pickup, failure, status and map gates.
	# Additional state-machine cases use deterministic post-sequence placement.
	_idle(0)
	world.controllers[0].foraged_items = 1
	_check(pantry.start(world.actor_keys[0]), "second deposit reserves")
	world.agents[0].position = world.ZONES.outer_living
	world.agents[0].route.clear()
	pantry._process(0.0)
	pantry.cancel()
	_check(pantry.pantry_item and _count() == 1, "second item deposited")
	_idle(0)
	_check(pantry.start(world.actor_keys[0]), "donor revisits")
	world.agents[0].route.clear()
	pantry._process(0.0)
	_check(pantry.pantry_item and world.controllers[0].foraged_items == 0, "donor cannot take own item")
	pantry.cancel()
	_idle(2)
	world.controllers[2].foraged_items = 1
	_check(pantry.start(world.actor_keys[2]), "full carrier visits full basket")
	world.agents[2].position = world.ZONES.outer_living
	world.agents[2].route.clear()
	pantry._process(0.0)
	_check(pantry.pantry_item and world.controllers[2].foraged_items == 1 and _count() == 2, "basket cap one never overwrites carried item")
	pantry.cancel()
	world.controllers[2].foraged_items = 0
	_idle(1)
	_check(pantry.start(world.actor_keys[1]), "pickup cancellation reserves")
	world.agents[1].position = world.ZONES.outer_living
	world.agents[1].route.clear()
	pantry._process(0.0)
	_check(pantry.visit.phase == "pickup" and _count() == 1, "pickup item remains carried before meal")
	world.cast.assign_agent_state(1, "waiting_approval")
	pantry._process(1.0)
	_check(pantry.visit.is_empty() and world.controllers[1].foraged_items == 1 and not pantry.rest_point.food_visible and _count() == 1, "post-pickup cancellation retains item without late meal")
	world.controllers[1].foraged_items = 0
	world.controllers[0].foraged_items = 1
	_idle(0)
	_check(pantry.start(world.actor_keys[0]), "cancel scenario reserved")
	pantry.cancel()
	pantry.cancel()
	_check(_count() == 1 and pantry.rest_point.reserved_by == -1, "duplicate pre-arrival cancel conserves item")
	_check(pantry.start(world.actor_keys[0]), "failure scenario reserved")
	world.agents[0].navigation_failed.emit()
	_check(pantry.visit.is_empty() and pantry.rest_point.reserved_by == -1 and _count() == 1, "navigation failure releases without transfer")
	for activity in ["researching", "waiting_approval", "unknown"]:
		_idle(0)
		_check(pantry.start(world.actor_keys[0]), "activity cancellation begins")
		world.cast.assign_agent_state(0, activity)
		pantry._process(0.0)
		_check(pantry.visit.is_empty() and pantry.rest_point.reserved_by == -1 and _count() == 1, "cancel for " + activity)
	_idle(0)
	_check(pantry.start(world.actor_keys[0]), "disconnect begins")
	world.registry.records[world.actor_keys[0]]["connectionStatus"] = "disconnected"
	pantry._process(0.0)
	_check(pantry.visit.is_empty() and pantry.rest_point.reserved_by == -1 and _count() == 1, "disconnect preserves carried item")
	world.registry.records[world.actor_keys[0]]["connectionStatus"] = "connected"
	for field in ["orcaRequiresAction", "lifecycle"]:
		_idle(0)
		_check(pantry.start(world.actor_keys[0]), "status gate reserves")
		var record: Dictionary = world.registry.records[world.actor_keys[0]]
		var previous = record.get(field)
		record[field] = true if field == "orcaRequiresAction" else "failed"
		pantry._process(0.0)
		_check(pantry.visit.is_empty() and pantry.rest_point.reserved_by == -1 and _count() == 1, "approval-required/failure releases")
		record[field] = previous
	_idle(0)
	_check(pantry.start(world.actor_keys[0]), "map switch begins")
	world.map_switcher.set_map_comparison(false)
	_check(not pantry.rest_point.food_visible and not pantry._pantry_allowed(0), "map switch immediately stops food and sharing")
	pantry.cancel()
	world.map_switcher.apply_map_comparison(false)
	_check(pantry.rest_point.reserved_by == -1 and not pantry.start(world.actor_keys[0]) and _count() == 1, "base map cannot share")
	world.map_switcher.set_map_comparison(true)
	world.controllers[0].foraged_items = 0
	world.registry.records[world.actor_keys[0]]["currentActivity"] = "unknown"
	world.controllers[0].agent_activity = "unknown"
	_check(not pantry._pantry_allowed(0), "unknown is never Idle")
	_check(not FileAccess.file_exists(world.restoration_save_path + ".live.cfg"), "Fixture game items never saved to Live")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(world.map_settings_path))
	print("PANTRY PASS: ", checks, " checks; A gather/deposit -> B pickup/existing meal; conservation, duplicate/cancel/failure/status/maps; GUI=", gui, "; FIXTURE; Live NOT_TESTED")
	quit(0)
