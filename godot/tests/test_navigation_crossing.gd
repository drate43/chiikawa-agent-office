extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	var world = main.get_node("World")
	for _frame in range(5):
		await physics_frame
	var center := Vector2(300, 550)
	var starts := [center + Vector2(-115, 0), center + Vector2(115, 0), center + Vector2(0, -110)]
	var targets := [starts[1], starts[0], center + Vector2(0, 110)]
	var navigation_map: RID = world.navigation_region.get_navigation_map()
	NavigationServer2D.map_force_update(navigation_map)
	for radius in [0.0, 55.0, 115.0]:
		for direction in range(20):
			var sample: Vector2 = center + Vector2.RIGHT.rotated(TAU * direction / 20.0) * radius
			if NavigationServer2D.map_get_closest_point(navigation_map, sample).distance_to(sample) > 2.0:
				_fail("Crossing arena contains an obstacle at %s" % sample)
				return
	var failed := false
	for index in range(3):
		var actor = world.agents[index]
		world.controllers[index].clear_assignment()
		actor.controlled = false
		actor.global_position = starts[index]
		actor.velocity = Vector2.ZERO
		actor.navigation_failed.connect(func() -> void: failed = true)
		actor.assign_task("coding", PackedVector2Array([targets[index]]))
	var minimum_distance := INF
	var captured := false
	var maximum_opaque_overlap := 0
	var accumulated_opaque_overlap := 0
	var overlapping_samples := 0
	var consecutive_overlap_samples := 0
	var maximum_consecutive_overlap_samples := 0
	var overlap_frame := -1
	var closest_frame := -1
	var yield_started := [-1, -1, -1]
	var yield_ended := [-1, -1, -1]
	var previous_yield := [false, false, false]
	var texture_bottom_offsets := []
	for index in range(3):
		var sprite: AnimatedSprite2D = world.agents[index].sprite
		var texture := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
		texture_bottom_offsets.append(sprite.position.y + texture.get_height() * sprite.scale.y / 2.0)
	for frame in range(900):
		await physics_frame
		if frame in [90, 120, 150, 180, 210, 270, 330, 390, 450, 510] and DisplayServer.get_name() != "headless":
			RenderingServer.force_draw()
			var capture_path := "/private/tmp/chiikawa-navigation-crossing-%s-%03d.png" % [OS.get_environment("CROSSING_CAPTURE_LABEL"), frame]
			if root.get_texture().get_image().save_png(capture_path) != OK:
				_fail("GUI capture failed")
				return
			captured = true
		for index in range(3):
			var yielding: bool = world.agents[index].yield_target != Vector2.INF
			if yielding and not previous_yield[index] and yield_started[index] < 0:
				yield_started[index] = frame
			if not yielding and previous_yield[index] and yield_ended[index] < 0:
				yield_ended[index] = frame
			previous_yield[index] = yielding
		var frame_opaque_overlap := 0
		for left in range(3):
			for right in range(left + 1, 3):
				var separation: float = world.agents[left].global_position.distance_to(world.agents[right].global_position)
				if separation < minimum_distance:
					minimum_distance = separation
					closest_frame = frame
				if frame % 3 == 0 and separation < 130.0:
					var overlap := _opaque_overlap(world.agents[left].sprite, world.agents[right].sprite)
					frame_opaque_overlap += overlap
					accumulated_opaque_overlap += overlap
					if overlap > 0:
						overlapping_samples += 1
					if overlap > maximum_opaque_overlap:
						maximum_opaque_overlap = overlap
						overlap_frame = frame
		if frame % 3 == 0:
			consecutive_overlap_samples = consecutive_overlap_samples + 1 if frame_opaque_overlap > 0 else 0
			maximum_consecutive_overlap_samples = maxi(maximum_consecutive_overlap_samples, consecutive_overlap_samples)
	if failed:
		_fail("Navigation failed while three characters crossed")
		return
	for index in range(3):
		if not world.agents[index].route.is_empty() or world.agents[index].global_position.distance_to(targets[index]) > 18.0:
			_fail("Character %d did not finish the crossing: %s" % [index, world.agents[index].global_position])
			return
	var diameter: float = world.agents[0].get_node("CollisionShape2D").shape.radius * 2.0
	if minimum_distance < diameter - 2.0:
		_fail("Characters intersected while crossing: %s" % minimum_distance)
		return
	var actor = world.agents[0]
	print("NAVIGATION CROSSING PASS: three characters arrived, minimum foot-center distance=", minimum_distance, " at frame ", closest_frame, ", maximum sampled opaque overlap=", maximum_opaque_overlap, " pixels at frame ", overlap_frame, ", accumulated overlap=", accumulated_opaque_overlap, ", overlapping pair samples=", overlapping_samples, ", longest overlapping run=", maximum_consecutive_overlap_samples * 3, " frames, yield starts=", yield_started, ", ends=", yield_ended, ", texture-bottom offsets from body feet=", texture_bottom_offsets, ", z_index=", actor.z_index, ", parent y_sort=", actor.get_parent().y_sort_enabled, ", GUI capture=", captured)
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


func _fail(message: String) -> void:
	push_error("NAVIGATION CROSSING FAIL: " + message)
	quit(1)
