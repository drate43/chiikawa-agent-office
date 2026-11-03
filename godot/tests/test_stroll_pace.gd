extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _fail(message: String) -> void:
	push_error("STROLL PACE FAIL: " + message)
	quit(1)


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	for _frame in range(6):
		await physics_frame
	var actor = world.agents[0]
	var route := PackedVector2Array([actor.global_position + Vector2(40, 0)])
	var seen := {}
	for _trip in range(40):
		actor.assign_task("idle", route)
		if actor.pace != 1.0:
			return _fail("a plain assign_task must keep pace 1.0 (event steps, guests and venues are tuned for it)")
		actor.vary_pace()
		if actor.pace < 0.92 - 0.0001 or actor.pace > 1.08 + 0.0001:
			return _fail("stroll pace out of range: %f" % actor.pace)
		seen[snappedf(actor.pace, 0.01)] = true
	if seen.size() < 4:
		return _fail("stroll pace barely varies: %d values" % seen.size())
	actor.assign_task("coding", route)
	if actor.pace != 1.0:
		return _fail("work trips must keep pace 1.0")
	print("STROLL PACE PASS: %d distinct stroll paces, work trips fixed" % seen.size())
	quit(0)
