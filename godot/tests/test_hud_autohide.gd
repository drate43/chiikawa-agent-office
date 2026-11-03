extends SceneTree

# HUD auto-hide wiring (control_panel.tick_hud): fake input times are injected, so no GUI or waiting is needed.
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error("HUD AUTOHIDE FAIL " + label)


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	for _frame in range(3):
		await process_frame
	var panel = world.control_panel
	_check(not panel.hud_autohide, "headless runs keep the HUD on by default")
	_check(world.status_label.text.count("\n") == 0 and "F1" in world.status_label.text, "start hint is one line")
	_check(world.status_label.get_theme_stylebox("normal") is StyleBoxFlat, "status line has a pill background")
	var hidden: Array = panel.autohide_nodes()
	for node in [panel.controls_host, world.monitor_panel, world.overview_panel, world.minimap, panel.floating_handles[panel.controls_host], panel.floating_handles[world.minimap]]:
		_check(hidden.has(node), "auto-hidden: " + node.name)
	var kept := [world.attention_panel, panel.controls_help, world.debug_overlay.panel, panel.floating_handles[world.attention_panel], panel.floating_handles[panel.controls_help]]
	for node in kept:
		_check(not hidden.has(node), "never auto-hidden: " + node.name)

	panel.hud_autohide = true
	var now: int = 100000
	world.last_input_msec = now - 1000
	panel.status_changed_msec = now - 60000
	panel.tick_hud(1.0, now)
	_check(panel.hud_alpha == 1.0 and world.minimap.modulate.a == 1.0, "recent input keeps the HUD")

	world.last_input_msec = now - 9000
	panel.tick_hud(1.0, now)
	for node in hidden:
		_check(node.modulate.a == 0.0 and node.mouse_behavior_recursive == Control.MOUSE_BEHAVIOR_DISABLED, "idle 9s hides and lets clicks through: " + node.name)
	for node in kept:
		_check(node.modulate.a == 1.0, "kept visible: " + node.name)
	_check(world.status_label.modulate.a == 0.0, "stale status line fades with no input")
	# A click on the hidden minimap belongs to the map behind it.
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = world.minimap.get_global_rect().position + world.minimap.map_rect().get_center()
	world.minimap.visible = true
	world.minimap._input(press)
	_check(not world.minimap.dragging, "hidden minimap ignores clicks")

	world.status_label.text = "새 이벤트 메시지"
	panel.tick_hud(1.0, now)
	panel.tick_hud(1.0, now + 7000)
	_check(world.status_label.modulate.a == 1.0, "a new event message shows for 8s even without input")
	panel.tick_hud(1.0, now + 9000)
	_check(world.status_label.modulate.a == 0.0, "event message fades 8s after it changed")

	world.last_input_msec = now + 9000
	panel.tick_hud(0.15, now + 9000)
	for node in hidden:
		_check(node.modulate.a == 1.0 and node.mouse_behavior_recursive == Control.MOUSE_BEHAVIOR_INHERITED, "input brings back: " + node.name)
	_check(world.status_label.modulate.a == 1.0, "input brings the status line back")
	if failures > 0:
		quit(1)
		return
	print("HUD AUTOHIDE PASS")
	quit(0)
