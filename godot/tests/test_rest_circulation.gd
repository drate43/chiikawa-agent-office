extends SceneTree

const PROP := preload("res://scripts/village_prop.gd")
const SIGNS := preload("res://scripts/district_signs.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	var world = main.get_node("World")
	world.map_settings_path = "/private/tmp/rest-circulation-%d.cfg" % OS.get_process_id()
	root.add_child(main)
	world.live_bridge.set_process(false)
	world.set_process(false)
	world.cast.set_process(false)
	for frame in range(6):
		await physics_frame
	var audited := 0
	for expanded in [false, true]:
		world.map_switcher.apply_map_comparison(expanded)
		for frame in range(6):
			await physics_frame
		var nav_map: RID = world.navigation_region.get_navigation_map()
		for zone in world.ZONE_INFO:
			var info: Dictionary = world.ZONE_INFO[zone]
			audited += 1
			var checks: Array = info.get("interactionPositions", []).duplicate()
			checks.append_array(info.get("leisurePoints", []))
			checks.append_array(info.get("entryPoints", []))
			for position: Vector2 in checks:
				var closest := NavigationServer2D.map_get_closest_point(nav_map, position)
				if closest.distance_to(position) > 8.0:
					return _fail("blocked position %s %s nearest=%s" % [zone, position, closest])
			if info.has("mapSignPosition"):
				var board := Rect2(info.mapSignPosition + SIGNS.BOARD_OFFSET, SIGNS.BOARD_SIZE)
				for position: Vector2 in checks:
					if board.intersects(Rect2(position + Vector2(-35, -78), Vector2(70, 78))):
						return _fail("sign board obscures character at %s %s" % [zone, position])
			# Check visible static prop silhouettes against the places actors occupy and signs.
			checks.append(info.get("mapSignPosition", world.ZONES[zone]))
			for child in world.get_children():
				if child.get_script() != PROP:
					continue
				var bounds := Rect2(child.position + Vector2(-30, -40), Vector2(60, 48))
				if child.kind == "tree":
					var variant: int = 3 if child.seed_value % 7 == 0 else child.seed_value % 3
					var size: Vector2 = PROP.TREE_DISPLAY_SIZES[variant] * (0.94 + float(child.seed_value % 4) * 0.04)
					bounds = Rect2(child.position + Vector2(-size.x * 0.5, 1 - size.y), size)
				for position: Vector2 in checks:
					if bounds.has_point(position):
						return _fail("prop %s at %s obscures %s %s" % [child.kind, child.position, zone, position])
		for target: Vector2 in world.ZONE_INFO.rest.leisurePoints:
			var actor = world.agents[0]
			world.cast.stop_waiting_roam(0)
			world.controllers[0].set_process(false)
			actor.controlled = false
			actor.position = world.ZONE_INFO.rest.roadEntry
			for index in range(1, world.agents.size()):
				world.agents[index].get_node("CollisionShape2D").set_deferred("disabled", true)
			world.controllers[0].clear_assignment()
			actor.assign_task("idle", PackedVector2Array([target]))
			for frame in range(900):
				await physics_frame
				if actor.route.is_empty():
					break
			if actor.position.distance_to(target) > 18.0:
				return _fail("rest visitor cannot arrive %s actual=%s" % [target, actor.position])
		# Independent arrival fixture: check a possible C pair, without starting an event.
		var event: Dictionary = world.world_events.catalog.events.filter(func(item): return item.id == "C")[0]
		var targets := [Vector2(220, 900), Vector2(340, 900)]
		for index in range(2):
			var actor = world.agents[index]
			world.cast.stop_waiting_roam(index)
			world.controllers[index].clear_assignment()
			world.controllers[index].set_process(false)
			actor.controlled = false
			actor.visible = true
			actor.set_physics_process(true)
			actor.get_node("CollisionShape2D").set_deferred("disabled", false)
			actor.position = world.ZONE_INFO.rest.roadEntry
			var target: Vector2 = targets[index]
			if not world.cast._roam_clearing_available(target, index):
				return _fail("rest pair target unavailable: %s" % target)
			var start_id: int = world.path_graph.get_closest_point(actor.position)
			var end_id: int = world.path_graph.get_closest_point(target)
			var route: PackedVector2Array = world.path_graph.get_point_path(start_id, end_id)
			route.append(target)
			actor.assign_task("idle", route)
			for frame in range(900):
				await physics_frame
				if actor.route.is_empty():
					break
			if actor.position.distance_to(target) > 18.0 or not world.world_events._place_allowed(actor, event):
				return _fail("rest pair arrival invalid: %s actual=%s" % [target, actor.position])
		var pair_distance: float = world.agents[0].position.distance_to(world.agents[1].position)
		if pair_distance < float(event.min_distance) or pair_distance > float(event.max_distance):
			return _fail("rest pair outside C distance: %.2f" % pair_distance)
		print("REST PAIR expanded=%s positions=%s/%s distance=%.2f" % [expanded, world.agents[0].position, world.agents[1].position, pair_distance])
	print("REST CIRCULATION PASS: %d zone audits, all slots/entries/leisure navigable, static prop silhouettes clear, base/expanded rest walks" % audited)
	main.free()
	quit(0)

func _fail(message: String) -> void:
	push_error("REST CIRCULATION FAIL: " + message)
	quit(1)
