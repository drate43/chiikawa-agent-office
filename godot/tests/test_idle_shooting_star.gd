extends SceneTree

const Star := preload("res://scripts/idle_game/idle_shooting_star.gd")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var star := Star.new()
	root.add_child(star)
	var bounds := Rect2(220, 80, 420, 210)
	var zones := {"riverside": {"bounds": bounds}}
	var sky := {"phase": 0.791, "period": "day", "raining": false}
	star.tick(1, sky, zones, 0)
	check(not star.visible, "day hides star")
	sky.period = "night"
	star.tick(1, sky, {}, 0)
	check(not star.visible, "map without river hides star")
	star.tick(1, sky, zones, 0)
	var start := star.position
	check(star.visible and star.modulate.a > 0 and bounds.has_point(start), "clear night displays star over river")
	sky.phase = 0.795
	star.tick(1, sky, zones, 0)
	check(star.position.distance_to(start) > 10 and bounds.has_point(star.position), "star crosses river sky")
	sky.raining = true
	star.tick(1, sky, zones, 0)
	check(not star.visible, "rain hides star immediately")
	sky.raining = false
	star.tick(1, sky, zones, 0)
	check(not star.visible, "clearing sky cannot repeat a pass")
	sky.phase = 0.10
	sky.period = "day"
	star.tick(1, sky, zones, 0)
	sky.phase = 0.792
	sky.period = "night"
	star.tick(1, sky, zones, 0)
	check(star.visible, "next night has a new pass")
	sky.phase = 0.81
	star.tick(1, sky, zones, 0)
	check(not star.visible, "finite streak ends")
	star.free()
	quit(1 if failures else 0)


func check(result: bool, label: String) -> void:
	if not result:
		failures += 1
	print(("PASS " if result else "FAIL ") + label)
