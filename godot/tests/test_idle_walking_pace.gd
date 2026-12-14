extends SceneTree

const Resident := preload("res://scripts/idle_game/idle_resident.gd")

func _initialize() -> void:
	var resident := Resident.new()
	root.add_child(resident)
	await process_frame
	var target := Vector2(120, 0)
	var speeds: Array[float] = []
	for step in 180:
		var previous := resident.position
		resident.walk_toward_waypoint(target, target, 80.0, 100.0, 1.0 / 60.0)
		speeds.append(previous.distance_to(resident.position) * 60.0)
		if resident.position == target:
			break
	var peak: float = speeds.max()
	var ok: bool = resident.position == target and peak <= 80.01 and peak > 79.0 \
		and speeds[0] < peak and speeds[-2] < 0.6 * peak and resident.sprite.speed_scale < 0.5
	resident.play_action("walk", Vector2.RIGHT)
	resident.walking_speed = 80.0
	var start: Vector2 = resident.position
	var step: Dictionary = resident.walking_step(start + target, start + target, 80.0, 1.0 / 60.0, Vector2.DOWN * 1.5)
	resident.apply_walking_step(step, 100.0, 1.0 / 60.0)
	var shift: Vector2 = resident.position + resident.walking_lane_offset - start
	ok = ok and shift.x > 0 and shift.y > 0 and is_equal_approx(shift.length(), 80.0 / 60.0) \
		and is_equal_approx(resident.sprite.speed_scale, 0.8)
	resident.play_action("rest", Vector2.DOWN)
	ok = ok and resident.walking_speed == 0.0 and resident.sprite.speed_scale == 1.0
	resident.free()
	print("IDLE WALKING PACE: ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
