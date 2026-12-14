extends "res://tests/test_idle_armor_requests_world.gd"

const DT := 0.05
const CAPTURE_DIR := "/private/tmp/chi-v2-mob-reverse"
const CASES := [
	{"name": "parked", "actor": 0, "origin": Vector2(600, 510), "finish": Vector2(840, 510), "mob": Vector2(710, 510)},
	{"name": "reserved", "actor": 1, "origin": Vector2(710, 600), "finish": Vector2(710, 405), "mob": Vector2(710, 501)},
]


func _run() -> void:
	var arguments := OS.get_cmdline_user_args()
	var baseline := "--baseline" in arguments
	var capture := "--capture" in arguments and DisplayServer.get_name() != "headless"
	for scenario: Dictionary in CASES:
		var setup := _place(scenario)
		var town: Node = setup.world
		var walker: Node2D = setup.walker
		var parked: Node2D = setup.mob
		var mob_body := _sprite_rect(parked.sprite)
		var gap := INF
		var max_overlap := 0.0
		var peak_frame := 0
		var arrived := false
		for frame in 180:
			_advance(town)
			var feet: Vector2 = town.CharacterEngine.foot_position(walker)
			gap = minf(gap, feet.distance_to(parked.position))
			var overlap: Rect2 = walker.sprite_bounds()
			var share := overlap.intersection(mob_body).get_area() / mob_body.get_area()
			if share > max_overlap:
				peak_frame = frame
				max_overlap = share
			if walker.position.distance_to(scenario.finish) <= 1.0:
				arrived = true
				print("%s: gap=%.2f px, overlap=%.1f%%, arrives in %.2f s" % [
					scenario.name, gap, max_overlap * 100.0, (frame + 1) * DT])
				break
		_check(arrived and parked.position == scenario.mob, "%s travel reaches the unchanged destination around a stationary actor" % scenario.name)
		_check((gap < 5.0 and max_overlap > 0.6) if baseline else (gap >= 49.5 and max_overlap < 0.4),
			"%s foot spacing and visible body overlap" % scenario.name)
		_check(scenario.actor == 0 or parked.claimed, "ordinary walking preserves the event reservation")
		_dispose(town)
		if capture:
			await _capture_peak(scenario, peak_frame, "before" if baseline else "after")
	if not baseline:
		_check_narrow_approach()
	print("IDLE V2 MOB REVERSE CROSSING: %d/%d PASS" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)


func _check_narrow_approach() -> void:
	var finish := Vector2(710, 554)
	var setup := _place({"actor": 0, "origin": Vector2(710, 620), "finish": finish, "mob": Vector2(710, 510)})
	var town: Node = setup.world
	var walker: Node2D = setup.walker
	var parked: Node2D = setup.mob
	var arrived_at := INF
	var gap := INF
	for frame in 180:
		_advance(town)
		var feet: Vector2 = town.CharacterEngine.foot_position(walker)
		gap = minf(gap, feet.distance_to(parked.position))
		if walker.position.distance_to(finish) <= 1.0:
			arrived_at = float(frame + 1) * DT
			break
	_check(arrived_at >= 4.0 and arrived_at < 9.0,
		"narrow approach tries full silhouette clearance before reaching the same waypoint: %.2fs" % arrived_at)
	_check(gap >= 24.0 and parked.position == Vector2(710, 510),
		"narrow approach keeps physical spacing without moving the stopped actor: %.2fpx" % gap)
	_dispose(town)


func _place(scenario: Dictionary) -> Dictionary:
	var town := _spawn()
	var walker: Node2D = town.resident_nodes[2]
	preload("res://tests/legacy_neighborhood_fixture.gd").attach(town)
	var parked: Node2D = town.background_mobs[int(scenario.actor)]
	for actor: Node2D in town.resident_nodes:
		actor.visible = actor == walker
	for mob: Node2D in town.background_mobs + town.neighborhood_passers:
		mob.visible = mob == parked
	parked.position = scenario.mob
	parked.dwell = 999.0
	parked.face_toward(parked.position + Vector2.DOWN)
	parked.update_visual()
	if int(scenario.actor) == 1:
		parked.claim()
	var state: Dictionary = town.resident_states[2]
	state.phase = "travel"
	state.action = "rest"
	state.route = PackedVector2Array([scenario.finish])
	state.route_index = 0
	state.goal_id = town.path_graph.get_closest_point(scenario.finish)
	walker.position = scenario.origin
	walker.play_action("walk", scenario.finish - scenario.origin)
	town.settings.weather_mode = "clear"
	town.environment_elapsed_offset = 0.0
	town.game_seconds = 180.0
	town._update_environment()
	return {"world": town, "walker": walker, "mob": parked}


func _advance(town: Node) -> void:
	town.game_seconds += DT
	town._tick_resident(2, DT)


func _sprite_rect(sprite: AnimatedSprite2D) -> Rect2:
	var texture := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	var bounds := Rect2(texture.get_image().get_used_rect())
	var centered: Vector2 = texture.get_size() * 0.5
	return Rect2(sprite.to_global(bounds.position - centered), bounds.size * sprite.scale)


func _capture_peak(scenario: Dictionary, frame: int, variation: String) -> void:
	var setup := _place(scenario)
	var town: Node = setup.world
	for _frame in frame + 1:
		_advance(town)
	var center: Vector2 = scenario.mob
	town.camera_controller.frame_area(Rect2(center - Vector2(328, 257), Vector2(656, 418)))
	town.camera_controller.camera.force_update_scroll()
	await process_frame
	RenderingServer.force_draw()
	DirAccess.make_dir_recursive_absolute(CAPTURE_DIR)
	var image := root.get_texture().get_image()
	_check(DisplayServer.window_can_draw() and image != null and not image.is_empty()
		and image.save_png("%s/%s-%s.png" % [CAPTURE_DIR, String(scenario.name), variation]) == OK,
		"%s %s actual viewport rendered" % [scenario.name, variation])
	_dispose(town)
