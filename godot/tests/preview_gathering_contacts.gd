extends SceneTree

# GUI-only, deterministic work fixtures using actual actors and GatheringBush drawing.
# Run separately from the user's live world; captures do not represent natural observation.
const CAPTURE_TIMES := [0.3, 0.9, 1.5, 2.1]
const STAGES := ["reach", "pick", "inspect", "deposit"]


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Gathering contact preview requires GUI rendering")
		quit(1)
		return
	root.size = Vector2i(1600, 900)
	DisplayServer.window_set_size(root.size)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	var world = main.get_node("World")
	world.map_settings_path = "/private/tmp/chiikawa-dir04-map-%d.cfg" % OS.get_process_id()
	world.restoration_save_path = "/private/tmp/chiikawa-dir04-rest-%d" % OS.get_process_id()
	root.add_child(main)
	world.live_bridge.set_process(false)
	for frame in range(5):
		await physics_frame
	world.set_process(false)
	world.cast.set_process(false)
	main.get_node("CanvasLayer").hide()
	world.visible = false
	world.camera.enabled = false
	var stage := Node2D.new()
	stage.y_sort_enabled = world.y_sort_enabled
	root.add_child(stage)
	print("DIR04 SORT world_y_sort=%s stage_y_sort=%s" % [world.y_sort_enabled, stage.y_sort_enabled])
	var camera := Camera2D.new()
	camera.position = Vector2(400, 225)
	camera.zoom = Vector2(2, 2)
	stage.add_child(camera)
	for index in range(world.agents.size()):
		var cell := ColorRect.new()
		cell.color = Color("#f4f0e6") if index % 2 == 0 else Color("#e9eee5")
		cell.position = Vector2((index % 4) * 200, (index / 4) * 225)
		cell.size = Vector2(198, 223)
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.z_index = -10
		stage.add_child(cell)
	for index in range(world.agents.size()):
		var actor = world.agents[index]
		world.cast.stop_waiting_roam(index)
		world.controllers[index].clear_assignment()
		world.controllers[index].set_process(false)
		actor.reparent(stage)
		actor.visible = true
		actor.set_physics_process(true)
		actor.collision_layer = 0
		actor.collision_mask = 0
		actor.controlled = false
		actor.clear_reaction()
		actor.set_sleeping(false)
		actor.position = Vector2(85 + (index % 4) * 200, 165 + (index / 4) * 225)
		actor.facing = "S"
		actor.assign_task("researching", PackedVector2Array())
		world.agent_labels[index].visible = false
		world.agent_badges[index].visible = false
		var caption := Label.new()
		caption.text = String(actor.behavior_profile.character_id)
		caption.position = Vector2(12 + (index % 4) * 200, 10 + (index / 4) * 225)
		caption.add_theme_color_override("font_color", Color("#263b30"))
		caption.add_theme_font_size_override("font_size", 13)
		caption.z_index = 10
		stage.add_child(caption)
		var bush = world.INTERACTION_OBJECT.new()
		bush.position = actor.position + Vector2(44, -8)
		bush.configure("GatheringBush", "dir04_%d" % index, actor.position)
		bush.reserved_by = index
		bush.reservation_state = "occupied"
		stage.add_child(bush)
		print("DIR04 DEPTH character=%s actor_y=%.2f actor_z=%d bush_y=%.2f bush_z=%d" % [actor.behavior_profile.character_id, actor.position.y, actor.z_index, bush.position.y, bush.z_index])
		bush.start_work(index)
		actor.bind_action_point(bush, "gathering")
		actor.action_clock = 0.0
	camera.force_update_scroll()
	for stage_index in range(CAPTURE_TIMES.size()):
		var target: float = CAPTURE_TIMES[stage_index]
		while world.agents[0].action_clock < target:
			await physics_frame
		await process_frame
		RenderingServer.force_draw()
		var path := "/private/tmp/chiikawa-dir04-%s.png" % STAGES[stage_index]
		if root.get_texture().get_image().save_png(path) != OK:
			push_error("Could not capture " + path)
			quit(1)
			return
		for actor in world.agents:
			print("DIR04 stage=%s character=%s clock=%.3f animation=%s frame=%d scale=%s sprite_position=%s rotation=%.4f berry=%s" % [STAGES[stage_index], actor.behavior_profile.character_id, actor.action_clock, actor.sprite.animation, actor.sprite.frame, actor.sprite.scale, actor.sprite.position, actor.sprite.rotation, actor.gathering_effect_pose()])
		print("DIR04 CAPTURE ", path)
	main.free()
	stage.free()
	quit(0)
