extends SceneTree

# Activity spots must show the object the activity uses (docs/MAP_OBJECT_AUDIT_2026-10-31.md).

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.get_node("World").map_settings_path = "user://map_object_audit_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	for frame in range(5):
		await physics_frame
	var bush_rect: Rect2 = world.INTERACTION_OBJECT.GATHERING_BUSH_RECT
	# Berry picking happens at a low bush standing on the ground, not under a tree canopy.
	if bush_rect.end.y != 0.0 or bush_rect.size.y > 40.0:
		return _fail("berry bush is lifted like a tree canopy: %s" % bush_rect)
	for point in world.interactions.forest:
		if point.kind != "GatheringBush":
			return _fail("forest spot is not a berry bush: " + point.interaction_id)
		# mock_agent.gathering_effect_pose reaches (+-35, -26) from the feet toward the bush.
		var side := signf(point.position.x - point.action_position.x)
		var reach: Vector2 = point.action_position + Vector2(side * 35.0, -26.0) - point.position
		if not bush_rect.has_point(reach):
			return _fail("gathering hand misses the bush at " + point.interaction_id)
	var receive: Array = world.ZONE_INFO.central.rewardCounter.receiveSlots
	for slot in range(world.interactions.central.size()):
		var point = world.interactions.central[slot]
		if point.show_cushion == receive.has(slot):
			return _fail("reward counter stand cushion mismatch: " + point.interaction_id)
	for zone in ["rest", "hamlet"]:
		for point in world.interactions[zone]:
			if not point.show_cushion:
				return _fail("rest spot lost its cushion: " + point.interaction_id)
	print("MAP OBJECT AUDIT PASS: berry bush on ground at hand reach, reward stands without cushions")
	quit(0)


func _fail(message: String) -> void:
	push_error("MAP OBJECT AUDIT FAIL: " + message)
	quit(1)
