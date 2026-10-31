extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	for _frame in range(5):
		await process_frame
	world.overview.refresh_overview()
	if world.overview_panel.visible:
		_fail("Empty overview obscures the village")
		return
	world.actor_keys[0] = world.registry.upsert_mock(0, "researching")
	world.live_mode = 1
	world.overview.refresh_overview()
	if not world.overview_panel.visible:
		_fail("Overview did not return when an agent appeared")
		return
	world.registry.records.erase(world.actor_keys[0])
	world.actor_keys[0] = ""
	world.overview.refresh_overview()
	if world.overview_panel.visible:
		_fail("Overview remained over the village after the last agent left")
		return
	print("EMPTY OVERVIEW PASS: hidden without rows, shown with an agent, hidden again")
	quit(0)


func _fail(message: String) -> void:
	push_error("EMPTY OVERVIEW FAIL: " + message)
	quit(1)
