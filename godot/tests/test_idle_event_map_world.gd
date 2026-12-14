extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
const Layout := preload("res://scripts/idle_game/idle_v2_layout.gd")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE EVENT MAP WORLD FAIL: " + message)


func _village(path: String) -> Node:
	var village := SCENE.instantiate()
	village.save_path = path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	return village


func _run() -> void:
	var path := "/private/tmp/idle-event-map-world-%d.json" % OS.get_process_id()
	for suffix in ["", ".tmp", ".bak"]:
		DirAccess.remove_absolute(path + suffix)
	var village := _village(path)
	var materials_before: int = village.materials
	_check(village.set_map_mode("full"), "full map opens")
	_check(village.map_bounds == Layout.BOUNDS
		and village.camera_controller.bounds == village.map_bounds,
		"world and camera extend together")
	for zone in ["forest", "battle", "meadow", "riverside", "outer_living"]:
		_check(village.map_zones.has(zone) and village.map_zone_textures.get(zone) is Texture2D,
			zone + " candidate ground loads")
	var goal: int = village._choose_goal_id(0, "event_walk")
	_check(goal >= 0 and village.path_graph.has_point(goal), "event stroll chooses a real node")
	_check(village._world_event_context("V30").anchors.has("zone:battle")
		and village._world_event_context("V30").quiet_zones.has("battle"),
		"battle stage and quiet condition use the extended map")
	_check(village._world_event_context("V38").anchors.has("zone:forest")
		and village._world_event_context("V38").quiet_zones.has("forest_marron"),
		"forest stage and catalog quiet alias are available")
	var saved_states: Array = village.resident_states.duplicate(true)
	var first_position: Vector2 = village.resident_nodes[0].position
	var second_position: Vector2 = village.resident_nodes[1].position
	for index in [0, 1]:
		var origin := Layout.point(Vector2(2150, 700) if index == 0 else Vector2(2350, 700))
		var destination := Layout.point(Vector2(2400, 700) if index == 0 else Vector2(2100, 700))
		village.resident_nodes[index].position = origin
		village.resident_states[index].phase = "travel"
		village.resident_states[index].route = PackedVector2Array([destination])
		village.resident_states[index].route_index = 0
	for step in range(8):
		for index in [0, 1]:
			village._tick_resident(index, 0.1)
	_check(absf(village.resident_nodes[0].walking_lane_offset.y - village.resident_nodes[1].walking_lane_offset.y) > 30.0,
		"opposing walkers render on separate sides of the expanded road")
	_check(village.resident_nodes[0].position.x > Layout.point(Vector2(2150, 700)).x
		and village.resident_nodes[1].position.x < Layout.point(Vector2(2350, 700)).x,
		"both walkers continue without stopping")
	var actor: Node2D = village.resident_nodes[0]
	var walk: Dictionary = village.resident_states[0]
	walk.action = "event_walk"
	walk.route = PackedVector2Array([walk.route[0], walk.route[0] + Vector2.RIGHT * 100.0])
	walk.field_stops = [0]
	var longest := 0.0
	var paused := false
	for tick in 600:
		var foot: Vector2 = actor.position + actor.walking_lane_offset
		village._tick_resident(0, 1.0 / 60.0)
		longest = maxf(longest, foot.distance_to(actor.position + actor.walking_lane_offset))
		paused = paused or walk.has("field_pause")
		if walk.phase == "act":
			break
	_check(paused and walk.phase == "act" and actor.walking_lane_offset.is_zero_approx(),
		"the walker reaches the trail stop and the final destination on foot")
	_check(longest <= float(village.content.residents[0].speed) / 60.0 + 0.01,
		"pausing and arriving do not snap a walker sideways by the width of the lane")
	for index in [0, 1]:
		village.resident_nodes[index].set_walking_lane(Vector2.ZERO)
		village.resident_states[index] = saved_states[index]
	village.resident_nodes[0].position = first_position
	village.resident_nodes[1].position = second_position
	village.resident_nodes[0].position = Vector2(2100, 250)
	_check(not village.set_map_mode("east") and village.map_mode == "full",
		"map cannot shrink under a distant resident")
	village.resident_nodes[0].position = Vector2(150, 575)
	_check(village.set_map_mode("east") and village.materials == materials_before,
		"return preserves resources")
	_check(village.set_map_mode("full"), "full map reopens")
	village.queue_free()
	await process_frame
	var restored := _village(path)
	_check(restored.map_mode == "full" and restored.path_graph.has_point(2012),
		"extended world survives restart")
	restored.queue_free()
	await process_frame
	for suffix in ["", ".tmp", ".bak"]:
		DirAccess.remove_absolute(path + suffix)
	print("IDLE EVENT MAP WORLD: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
