extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	main.get_node("World").map_settings_path = "user://navigation_multiroute_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	var world = main.get_node("World")
	# Exercise movement only; mock scenarios otherwise assign a new route after 30 seconds.
	world.set_process(false)
	world.live_bridge.set_process(false)
	world.cast.set_process(false)
	for _frame in range(5):
		await physics_frame
	for index in range(world.agents.size(), 10):
		world.cast.spawn_agent(index)
	var center := Vector2(300, 550)
	var starts: Array[Vector2] = []
	var targets: Array[Vector2] = []
	var failed: Array[int] = []
	var navigation_map: RID = world.navigation_region.get_navigation_map()
	NavigationServer2D.map_force_update(navigation_map)
	# Keep the crossing fixture in open navigation space even as scenery changes.
	for radius in [0.0, 55.0, 110.0, 155.0]:
		for direction in range(20):
			var sample: Vector2 = center + Vector2.RIGHT.rotated(TAU * direction / 20.0) * radius
			if NavigationServer2D.map_get_closest_point(navigation_map, sample).distance_to(sample) > 2.0:
				push_error("NAVIGATION MULTIROUTE FAIL: crossing arena contains an obstacle at %s" % sample)
				quit(1)
				return
	for index in range(10):
		var offset := Vector2.RIGHT.rotated(TAU * index / 10.0) * 155.0
		var actor = world.agents[index]
		world.controllers[index].clear_assignment()
		world.controllers[index].set_process(false)
		actor.controlled = false
		actor.global_position = NavigationServer2D.map_get_closest_point(navigation_map, center + offset)
		actor.velocity = Vector2.ZERO
		starts.append(actor.global_position)
		targets.append(NavigationServer2D.map_get_closest_point(navigation_map, center - offset))
		actor.navigation_failed.connect(func() -> void: failed.append(index))
	for index in range(10):
		world.agents[index].assign_task("coding", PackedVector2Array([targets[index]]))
	var minimum_distance := INF
	var closest_pair := ""
	var closest_frame := -1
	var long_contacts := {}
	var maximum_contact_run := 0
	var maximum_contact_pair := ""
	var maximum_contact_frame := -1
	var position_history := []
	var joint_motion_windows := 0
	var joint_motion_pair := ""
	var joint_motion_frame := -1
	var maximum_joint_motion := 0.0
	var last_positions := starts.duplicate()
	var still_frames: Array[int] = []
	still_frames.resize(10)
	var maximum_still_frames := 0
	var arrivals := {}
	var arrival_positions := {}
	var maximum_arrival_drift := 0.0
	var opaque_contact := -1
	var previous_routes := PackedInt32Array()
	previous_routes.resize(10)
	for index in range(10):
		previous_routes[index] = world.agents[index].route.size()
	for frame in range(1800):
		await physics_frame
		var frame_positions := []
		for index in range(10):
			var actor = world.agents[index]
			frame_positions.append(actor.global_position)
			if previous_routes[index] > 0 and actor.route.is_empty():
				arrivals[index] = frame if actor.global_position.distance_to(targets[index]) <= 12.0 else -1
				arrival_positions[index] = actor.global_position
			previous_routes[index] = actor.route.size()
			if arrival_positions.has(index) and actor.social_destination == Vector2.INF:
				maximum_arrival_drift = maxf(maximum_arrival_drift, actor.global_position.distance_to(arrival_positions[index]))
			if not actor.route.is_empty() and actor.global_position.distance_to(last_positions[index]) < 0.2:
				still_frames[index] += 1
				maximum_still_frames = maxi(maximum_still_frames, still_frames[index])
			else:
				still_frames[index] = 0
			last_positions[index] = actor.global_position
		position_history.append(frame_positions)
		for left in range(10):
			for right in range(left + 1, 10):
				var distance: float = world.agents[left].global_position.distance_to(world.agents[right].global_position)
				var pair := "%d/%d" % [left, right]
				if distance < minimum_distance:
					minimum_distance = distance
					closest_pair = pair
					closest_frame = frame
				var contact_run: int = long_contacts.get(pair, 0) + 1 if distance < 60.0 else 0
				long_contacts[pair] = contact_run
				if contact_run >= 180:
					var earlier: Array = position_history[frame - 179]
					var left_motion: Vector2 = frame_positions[left] - earlier[left]
					var right_motion: Vector2 = frame_positions[right] - earlier[right]
					var relative_change: float = (frame_positions[left] - frame_positions[right] - earlier[left] + earlier[right]).length()
					var left_progress: float = earlier[left].distance_to(targets[left]) - frame_positions[left].distance_to(targets[left])
					var right_progress: float = earlier[right].distance_to(targets[right]) - frame_positions[right].distance_to(targets[right])
					if left_motion.length() >= 60.0 and right_motion.length() >= 60.0 and left_motion.normalized().dot(right_motion.normalized()) >= 0.85 and relative_change <= 20.0 and minf(left_progress, right_progress) < 10.0:
						joint_motion_windows += 1
						if minf(left_motion.length(), right_motion.length()) > maximum_joint_motion:
							maximum_joint_motion = minf(left_motion.length(), right_motion.length())
							joint_motion_pair = pair
							joint_motion_frame = frame
				if contact_run > maximum_contact_run:
					maximum_contact_run = contact_run
					maximum_contact_pair = pair
					maximum_contact_frame = frame
		if frame == 1199:
			opaque_contact = _opaque_overlap(world.agents[0].sprite, world.agents[9].sprite)
	var unfinished := []
	for index in range(10):
		var actor = world.agents[index]
		if not arrivals.has(index) or arrivals[index] < 0:
			unfinished.append("%d pos=%s target=%s route=%d/%d repaths=%d yield=%s still=%d" % [index, actor.global_position, targets[index], actor.route_index, actor.route.size(), actor.repath_attempts, actor.yield_target, still_frames[index]])
	var radius: float = world.agents[0].get_node("CollisionShape2D").shape.radius
	var metrics := "minimum distance=%s pair=%s frame=%d; longest <60px contact=%d frames pair=%s at frame=%d; 180-frame joint-motion windows=%d max travel=%s pair=%s at frame=%d; opaque overlap pair 0/9 at frame 1199=%d pixels; longest still=%d frames; maximum post-arrival drift=%s; arrivals=%s failed=%s unfinished=%s" % [minimum_distance, closest_pair, closest_frame, maximum_contact_run, maximum_contact_pair, maximum_contact_frame, joint_motion_windows, maximum_joint_motion, joint_motion_pair, joint_motion_frame, opaque_contact, maximum_still_frames, maximum_arrival_drift, arrivals, failed, unfinished]
	if not failed.is_empty() or not unfinished.is_empty() or minimum_distance < radius * 2.0 - 2.0 or maximum_arrival_drift > 2.0 or joint_motion_windows > 0:
		push_error("NAVIGATION MULTIROUTE FAIL: " + metrics)
		quit(1)
	else:
		print("NAVIGATION MULTIROUTE PASS: " + metrics)
		quit(0)


func _opaque_overlap(left: AnimatedSprite2D, right: AnimatedSprite2D) -> int:
	var left_image := left.sprite_frames.get_frame_texture(left.animation, left.frame).get_image()
	var right_image := right.sprite_frames.get_frame_texture(right.animation, right.frame).get_image()
	var left_size := Vector2(left_image.get_size()) * left.scale
	var right_size := Vector2(right_image.get_size()) * right.scale
	var left_rect := Rect2(left.global_position - left_size / 2.0, left_size)
	var right_rect := Rect2(right.global_position - right_size / 2.0, right_size)
	var intersection := left_rect.intersection(right_rect)
	var count := 0
	for y in range(ceili(intersection.position.y), floori(intersection.end.y)):
		for x in range(ceili(intersection.position.x), floori(intersection.end.x)):
			var point := Vector2(x + 0.5, y + 0.5)
			var left_pixel := Vector2i((point - left_rect.position) / left.scale)
			var right_pixel := Vector2i((point - right_rect.position) / right.scale)
			if left_image.get_pixelv(left_pixel).a > 0.5 and right_image.get_pixelv(right_pixel).a > 0.5:
				count += 1
	return count
