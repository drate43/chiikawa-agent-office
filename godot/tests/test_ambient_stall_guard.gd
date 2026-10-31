extends SceneTree
# Background residents never freeze on an off-mesh graph point or against a body, and never
# pick a destination inside a shop booth (docs/AMBIENT_MOTION_AUDIT_2026-10-31.md).
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("AMBIENT STALL GUARD FAIL: " + message)

func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	var world = main.get_node("World")
	world.map_settings_path = "/private/tmp/ambient-stall-%d.cfg" % OS.get_process_id()
	root.add_child(main)
	world.live_bridge.set_process(false)
	world.set_process(false)
	world.cast.set_process(false)
	for core in world.agents:
		core.hide()
	world.map_switcher.apply_map_comparison(true, false)
	var ambient = world.ambient_villagers
	for frame in range(10):
		await physics_frame
		ambient._process(0.1)
	var map: RID = world.navigation_region.get_navigation_map()
	# 1. Destinations stay out of every booth rect (plus the wall margin).
	for actor in ambient.circuits:
		for point in ambient.circuits[actor]:
			_check(not ambient.in_booth(point, 20.0), "%s destination %s inside a shop booth" % [actor.name, point])
	# 2. A graph point the navigation mesh cannot reach counts as reached instead of freezing.
	var off_mesh := Vector2.INF
	for id in world.path_graph.get_point_ids():
		var point: Vector2 = world.path_graph.get_point_position(id)
		if NavigationServer2D.map_get_closest_point(map, point).distance_to(point) > 15.0:
			off_mesh = point
			break
	_check(off_mesh != Vector2.INF, "fixture: an off-mesh graph point exists")
	var actor = ambient.actors[0]
	ambient.set_process(false)
	if off_mesh != Vector2.INF:
		var reachable := NavigationServer2D.map_get_closest_point(map, off_mesh)
		actor.position = reachable
		actor.pause_remaining = 0.0
		actor.yield_target = Vector2.INF
		var beyond: Vector2 = ambient.safe_point(reachable + Vector2(0, 160))
		actor.assign_route(PackedVector2Array([off_mesh, beyond]))
		for frame in range(30):
			await physics_frame
			actor.tick(1.0 / 60.0)
		_check(actor.route_index >= 1 or actor.route.is_empty(), "off-mesh point %s froze the resident at %s" % [off_mesh, actor.position])
	# 3. Pressed against a body: the leg is dropped within about two seconds.
	var wall := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(200, 20)
	wall.collision_layer = 4
	wall.add_child(shape)
	world.add_child(wall)
	actor.position = ambient.safe_point(world.ZONES.hamlet + Vector2(0, -40))
	wall.global_position = actor.position + Vector2(0, -30)
	actor.pause_remaining = 0.0
	actor.yield_target = actor.position + Vector2(0, -120)
	for frame in range(150):
		await physics_frame
		actor.tick(1.0 / 60.0)
	_check(actor.yield_target == Vector2.INF and actor.route.is_empty(), "blocked resident kept pushing: yield=%s" % actor.yield_target)
	print("AMBIENT STALL GUARD %s: off_mesh=%s failures=%d" % ["PASS" if failures == 0 else "FAIL", off_mesh, failures])
	main.free()
	quit(1 if failures else 0)
