extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	root.size = Vector2i(900, 600)
	for frame in range(10):
		await process_frame
	var world = main.get_node("World")
	if world.control_panel.controls_host.position.x + world.control_panel.controls_host.size.x > 900.0:
		push_error("Controls clipped in 900x600 window")
		quit(1)
		return
	root.get_texture().get_image().save_png("/private/tmp/chiikawa-village-900x600.png")
	world.input_router.select_agent(1)
	for frame in range(4):
		await process_frame
	if world.monitor_panel.position.x + world.monitor_panel.size.x > 900.0:
		push_error("Monitor clipped in 900x600 window")
		quit(1)
		return
	root.get_texture().get_image().save_png("/private/tmp/chiikawa-monitor-900x600.png")
	print("VILLAGE GUI PASS: 900x600 controls and monitor fit; rendered PNG captures saved")
	quit(0)
