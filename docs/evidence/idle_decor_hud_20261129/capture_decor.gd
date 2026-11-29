extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1440, 810)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var village: Node = load("res://scenes/idle_village.tscn").instantiate()
	village.save_path = "/tmp/decor-capture-%d.json" % OS.get_process_id()
	village.settings_path = village.save_path + ".cfg"
	village.live_bridge_enabled = false
	viewport.add_child(village)
	village.set_process(false)
	village.materials = 10
	village.place_prop("cushion")
	var controller: Node = village.camera_controller
	controller._set_zoom(1.1)
	controller.move_to(Vector2(640, 405))
	for slot in ["base", "side"]:
		if slot == "side":
			print("move result ", village.move_prop("cushion"))
		await RenderingServer.frame_post_draw
		var path := "%s/%s_decor_%s.png" % [args[0], args[1], slot]
		if viewport.get_texture().get_image().save_png(path) != OK:
			quit(1)
			return
	var saved: String = village.save_path
	viewport.free()
	for suffix in ["", ".cfg", ".bak", ".tmp"]:
		DirAccess.remove_absolute(saved + suffix)
	quit()
