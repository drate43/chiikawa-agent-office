extends SceneTree

const Resident := preload("res://scripts/idle_game/idle_resident.gd")

func _initialize() -> void:
	var resident := Resident.new()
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
	resident.play_action("rest", Vector2.DOWN)
	ok = ok and resident.walking_speed == 0.0 and resident.sprite.speed_scale == 1.0
	for child in [resident.sprite, resident.carried_material, resident.name_label, resident.cue_label]:
		child.free()
	resident.free()
	print("IDLE WALKING PACE: ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
