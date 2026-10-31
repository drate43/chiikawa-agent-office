extends SceneTree

const Point := preload("res://scripts/interaction_object.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	for frame in range(6):
		await physics_frame
	world.set_process(false)
	world.cast.set_process(false)
	for controller in world.controllers:
		controller.set_process(false)
		controller.clear_assignment()
	var art = world.get_node("VillageArt")
	for expanded in [false, true]:
		world.map_switcher.apply_map_comparison(expanded)
		var study_anchor: Vector2 = world.ZONE_INFO.study.interactionPositions[5]
		var reading: Rect2 = art.study_reading_rect()
		var study_point = world.interactions.study[5]
		if study_point.action_position != study_anchor or not reading.get_center().is_equal_approx(study_point.position):
			return _fail("Reading spot lost the reserved StudyBook foot-front contact")
		var mat: Rect2 = art.rest_mat_rect()
		for slot in range(3):
			var rest_point = world.interactions.rest[slot]
			var cushion := Rect2(rest_point.position + Vector2(-24, -15), Vector2(48, 30))
			if rest_point.action_position != world.ZONE_INFO.rest.interactionPositions[slot] or not mat.encloses(cushion) or not mat.has_point(rest_point.action_position):
				return _fail("Rest mat does not connect cushion and feet at slot " + str(slot))
	world.map_switcher.apply_map_comparison(false)
	var actor = world.agents[2]
	actor.set_physics_process(false)
	var point := Point.new()
	root.add_child(point)
	point.configure("StudyBook", "embedded_fixture", Vector2.ZERO)
	if not point.reserve(2, "planning"):
		return _fail("Reservation failed")
	actor.bind_action_point(point, "studying")
	point.start_work(2)
	actor.sprite.play(actor.clips.animation_for("studying", "S"))
	if not point.has_embedded_furniture() or point.reserved_by != 2 or point.animation_state != "working" or point.work_tween == null:
		return _fail("Furniture suppression changed work lifecycle")
	for kind in ["ExamDesk", "StickerDesk"]:
		point.kind = kind
		if not point.has_embedded_furniture():
			return _fail(kind + " remained duplicated")
	actor.sprite.play("walk_E")
	if point.has_embedded_furniture():
		return _fail("Furniture remained hidden while walking")
	actor.sprite.play("clip_context_sleeping_S")
	if point.has_embedded_furniture():
		return _fail("Furniture remained hidden while sleeping")
	actor.sprite.play("clip_context_studying_S")
	point.release(2)
	if point.has_embedded_furniture() or point.furniture_actor != null:
		return _fail("Release retained furniture suppression")
	point.kind = "StudyBook"
	point.reserve(2, "planning")
	actor.bind_action_point(point, "studying")
	point.start_work(2)
	actor.sprite.play("clip_context_studying_S")
	actor.bind_action_point(null)
	if point.has_embedded_furniture() or point.furniture_actor != null:
		return _fail("Unbinding retained furniture suppression")
	print("EMBEDDED FURNITURE PASS: base/expanded reading contact and three cushion/foot positions aligned; work lifecycle preserved, walk/sleep/release/unbind restore")
	quit(0)

func _fail(message: String) -> void:
	push_error("EMBEDDED FURNITURE FAIL: " + message)
	quit(1)
