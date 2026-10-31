extends SceneTree

const OUTPUT := "/private/tmp/chiikawa-berry-bush-states.png"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Berry bush preview requires GUI rendering")
		quit(1)
		return
	root.size = Vector2i(900, 280)
	DisplayServer.window_set_size(root.size)
	var background := ColorRect.new()
	background.color = Color("#d9eec1")
	background.size = root.size
	root.add_child(background)
	var states := ["available", "working", "depleted", "regrowing"]
	for index in range(states.size()):
		var bush: Node2D = load("res://scripts/interaction_object.gd").new()
		bush.configure("GatheringBush", "preview_%d" % index, Vector2.ZERO)
		bush.position = Vector2(115 + index * 215, 145)
		root.add_child(bush)
		match states[index]:
			"working":
				bush.reservation_state = "occupied"
				bush.motion_phase = 0.8
			"depleted":
				bush.reservation_state = "depleted"
			"regrowing":
				bush.reservation_state = "regrowing"
		bush.queue_redraw()
		var label := Label.new()
		label.text = states[index]
		label.position = Vector2(74 + index * 215, 185)
		label.add_theme_color_override("font_color", Color("#334b2b"))
		root.add_child(label)
	for _frame in range(5):
		await process_frame
	RenderingServer.force_draw()
	if root.get_texture().get_image().save_png(OUTPUT) != OK:
		push_error("Berry bush preview capture failed")
		quit(1)
		return
	print("BERRY BUSH STATES GUI PASS: ", OUTPUT)
	quit(0)
