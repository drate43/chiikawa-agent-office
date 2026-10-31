extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	var world = main.get_node("World")
	world.map_settings_path = "/private/tmp/ambient-props-%d.cfg" % OS.get_process_id()
	root.add_child(main)
	world.live_bridge.set_process(false)
	world.set_process(false)
	for core in world.agents:
		core.hide()
	for i in range(8):
		await physics_frame
	world.ambient_villagers._process(0.1)
	var ambient = world.ambient_villagers
	var actor = ambient.actors[0]
	_check(ambient.circuits[actor].size() >= 4, "circuit includes additional district destinations")
	_check(ambient.prop_targets.size() >= 2, "two visible props have safe approaches")
	var reservations := {}
	for objects in world.interactions.values():
		for object in objects:
			reservations[object] = object.reserved_by
	var all_kinds := {}
	for target in ambient.prop_targets.values():
		all_kinds[target.kind] = true
	print("AVAILABLE PROP TYPES ", all_kinds.keys())
	var tested := 0
	var tested_kinds := {}
	for approach in ambient.prop_targets:
		var target: Dictionary = ambient.prop_targets[approach]
		var kind: String = target.kind
		if tested_kinds.has(kind):
			continue
		var prop: Vector2 = target.position
		var nav_path := NavigationServer2D.map_get_path(world.navigation_region.get_navigation_map(), actor.position, approach, true)
		_check(not nav_path.is_empty(), "prop approach has a navigation path")
		actor.position = approach + Vector2(0, 4)
		actor.pause_remaining = 0.0
		actor.yield_target = Vector2.INF
		actor.interaction_target = prop
		actor.interaction_kind = kind
		actor.interaction_prop = target.node
		if is_instance_valid(target.node):
			target.node.reaction_remaining = 0.0
		actor.assign_route(PackedVector2Array([approach]))
		for i in range(30):
			await physics_frame
			actor.tick(0.1)
			if actor.interacting:
				break
		_check(actor.interacting and actor.position.distance_to(prop) <= 105.0 and actor.velocity == Vector2.ZERO, "arrival pauses beside real prop")
		if is_instance_valid(target.node):
			_check(target.node.reaction_remaining > 0.0, "actual prop reacts on arrival")
		_check(ambient.safe_point(actor.position) != Vector2.INF, "prop approach avoids work positions")
		actor.tick(0.2)
		_check(absf(actor.sprite.rotation) > 0.001, "prop visit shows body movement")
		for obstacle in world.blocking_props:
			_check(actor.position.distance_to(obstacle) >= 75.0, "prop approach avoids blocking geometry")
		tested_kinds[kind] = true
		tested += 1
		if tested == 3:
			break
	_check(tested_kinds.size() >= 3, "three distinct prop types are reachable")
	for kind in ["bench", "tree", "flower_bush"]:
		var found := false
		for approach in ambient.prop_targets:
			var target: Dictionary = ambient.prop_targets[approach]
			if target.kind != kind:
				continue
			found = true
			actor.position = approach
			actor.pause_remaining = 0.0
			actor.interaction_target = target.position
			actor.interaction_kind = kind
			actor.interaction_prop = target.node
			actor.assign_route(PackedVector2Array([approach]))
			actor.tick(0.0)
			if kind == "bench":
				_check(actor.pause_remaining == 10.0 and actor.sprite.scale.y < actor.sprite_base_scale.y and actor.sprite.position.y > actor.sprite_base_position.y, "bench rest pose and duration")
			elif kind == "tree":
				_check(actor.pause_remaining == 5.0 and actor.sprite.position.y < actor.sprite_base_position.y and actor.sprite.rotation < 0.0, "tree upward pose and duration")
			else:
				_check(actor.pause_remaining == 6.0 and actor.sprite.scale.y < actor.sprite_base_scale.y and actor.sprite.rotation > 0.0, "flower crouch pose and duration")
			actor.tick(actor.pause_remaining)
			_check(actor.sprite.position == actor.sprite_base_position and actor.sprite.scale == actor.sprite_base_scale and actor.sprite.rotation == 0.0, "pose restores after interaction")
			break
		_check(found, "actual prop kind available: " + kind)
	for object in reservations:
		_check(object.reserved_by == reservations[object], "prop visits leave reservations unchanged")
	print("AMBIENT ROAMING: props tested=", tested, " types=", tested_kinds.keys(), " district points=", ambient.circuits[actor].size(), " failures=", failures)
	main.queue_free()
	quit(1 if failures else 0)

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
