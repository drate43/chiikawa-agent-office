extends SceneTree

const Mob := preload("res://scripts/idle_game/idle_background_mob.gd")
const Resident := preload("res://scripts/idle_game/idle_resident.gd")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE BACKGROUND MOB FAIL: " + message)


func _run() -> void:
	var graph := AStar2D.new()
	graph.add_point(0, Vector2.ZERO)
	graph.add_point(1, Vector2(100, 0))
	graph.add_point(2, Vector2(100, 100))
	graph.add_point(3, Vector2(300, 300))
	graph.connect_points(0, 1)
	graph.connect_points(1, 2)
	var first := Mob.new()
	var second := Mob.new()
	root.add_child(first)
	root.add_child(second)
	_check(first.configure(graph, 0) and second.configure(graph, 1, {"visual_variant": "scarf"}), "V1 candidate frames are loaded and visible")
	_check(first.sprite.sprite_frames.has_animation("walk_E") and first.sprite.visible, "real sprite is drawn")
	_check(not first.walk_to(3), "unreachable node is rejected")
	_check(first.walk_to(2), "reachable graph destination accepted")
	first.tick(150.0 / first.travel_speed)
	_check(first.position.is_equal_approx(Vector2(100, 50)) and first.velocity.y > 0, "movement follows graph corner")
	first.tick(2.0)
	_check(first.position == Vector2(100, 100) and first.sprite.visible and first.velocity == Vector2.ZERO, "mob arrives and remains visible")
	_check(first.start_interaction("flower_bush", 6.0, Vector2(120, 100)) and first.interacting, "flower interaction is observable")
	_check(not first.claim() and not first.walk_to(0), "interaction cannot be reserved or interrupted")
	first.tick(6.0)
	_check(not first.interacting and first.claim() and second.claim(), "two free visible mobs can be claimed")
	first.face_toward(second.global_position)
	first.say("후우…", 1.0)
	_check(first.observing and first.cue.visible, "claimed mob faces and speaks")
	first.tick(1.0)
	_check(not first.cue.visible and not first.walk_to(0), "cue expires and claimed mob stays put")
	first.release()
	_check(first.walk_to(0), "release resumes independent movement")
	var resident := Resident.new()
	root.add_child(resident)
	resident.position = Vector2(70, 65)
	first.position = Vector2(100, 95)
	first.route = PackedVector2Array([Vector2(100, 0)])
	first.tick(0.12, [resident])
	_check(first.position == Vector2(100, 95), "patrol yields before crossing a resident's visible torso")
	_check(first.resident_step_clear(Vector2(100, 170), Vector2(100, 150)),
		"a moving patrol gives the resident right of way")
	first.route.clear()
	_check(not first.resident_step_clear(Vector2(100, 170), Vector2(100, 150)),
		"moving resident stops before a visible parked mob")
	_check(first.resident_step_clear(Vector2(100, 170), Vector2(100, 150), true)
		and not first.resident_step_clear(Vector2(100, 130), Vector2(100, 110), true),
		"a narrow passing lane can use foot clearance while keeping bodies apart at ground level")
	_check(first.resident_step_clear(Vector2(100, 150), Vector2(100, 170)),
		"resident inside visual clearance can walk away")
	_check(first.claim() and not first.resident_step_clear(Vector2(100, 170), Vector2(100, 150)),
		"an event reservation preserves the visible obstacle for unrelated walkers")
	first.release()
	first.route = PackedVector2Array([Vector2(100, 0)])
	resident.hide()
	first.tick(0.12, [resident])
	_check(first.position.y < 95.0, "an invisible resident does not obstruct the patrol")
	first.hide()
	_check(not first.claim(), "hidden mob cannot be claimed")
	_check(first.resident_step_clear(Vector2(100, 170), Vector2(100, 150)),
		"hidden mob leaves the resident path clear")
	first.queue_free()
	second.queue_free()
	await process_frame
	if failures == 0:
		print("IDLE BACKGROUND MOB PASS")
	quit(1 if failures else 0)
