extends SceneTree

const Geometry = preload("res://scripts/frame_geometry.gd")
const WEED_POINT := "extends Node2D\nsignal action_marker(interaction_id, marker)\nvar interaction_id := 'scale-weed'\nvar kind := 'Weed'\nvar animation_state := 'working'\n"
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	for frame in range(5): await physics_frame
	world.set_process(false)
	world.cast.set_process(false)
	for controller in world.controllers: controller.set_process(false)
	for item in world.agents: item.set_physics_process(false)
	var actor = world.agents[0]
	actor.route.clear()
	actor.velocity = Vector2.ZERO
	actor.facing = "S"
	actor.unique_action = ""
	actor.reaction_clip = ""
	actor.sleeping = false
	var point_script := GDScript.new()
	point_script.source_code = WEED_POINT
	assert(point_script.reload() == OK)
	var point := Node2D.new()
	point.set_script(point_script)
	actor.add_child(point)
	for live in [false, true]:
		if live: world.cast.apply_codex_pet_walk_art(0)
		actor.bind_action_point(null)
		actor.task_state = "idle"
		actor._physics_process(0.0)
		_measure(actor, "idle live=%s" % live)
		actor.sprite.play("walk_S")
		actor.sprite.scale = actor._base_sprite_scale()
		for frame in range(actor.sprite.sprite_frames.get_frame_count("walk_S")):
			actor.sprite.set_frame_and_progress(frame, 0.0)
			_measure(actor, "walk frame=%d live=%s" % [frame, live])
		actor.task_state = "coding"
		actor.bind_action_point(point, "grass_pull")
		for cycle in range(2):
			actor.unique_action = ""
			for phase in range(4):
				actor._physics_process(0.0)
				# Advance the real AnimationPlayer too: inspecting _base_sprite_scale alone misses its overrides.
				actor.action_motion.advance(0.2)
				actor.sprite.set_frame_and_progress(phase, 0.0)
				_measure(actor, "pull cycle=%d phase=%d live=%s" % [cycle, phase, live])
			actor.play_unique_action("grass_pull_hard" if cycle == 0 else "chiikawa_unique_01")
			for phase in range(4):
				actor._physics_process(0.0)
				actor.action_motion.advance(0.2)
				actor.sprite.set_frame_and_progress(phase, 0.0)
				_measure(actor, "unique cycle=%d phase=%d live=%s" % [cycle, phase, live])
		actor.unique_action = ""
		actor.bind_action_point(null)
		actor.task_state = "idle"
		actor._physics_process(0.0)
		_measure(actor, "return idle live=%s" % live)
	if not failures.is_empty():
		for failure in failures: push_error(failure)
		quit(1)
		return
	print("CHIIKAWA ACTION SCALE PASS: startup/Live idle, walk, pull, hard pull, unique and return")
	quit()

func _measure(actor, label: String) -> void:
	var image: Image = actor.sprite.sprite_frames.get_frame_texture(actor.sprite.animation, actor.sprite.frame).get_image()
	var width := 0
	for y in range(51, 87):
		var left := image.get_width()
		var right := -1
		for x in range(image.get_width()):
			if image.get_pixel(x, y).a > 0.5:
				left = mini(left, x)
				right = maxi(right, x)
		width = maxi(width, right - left + 1)
	var displayed_width: float = width * actor.sprite.scale.x
	var pivot: Vector2 = actor.sprite.transform * (Geometry.RUNTIME_FOOT_PIVOT - Vector2.ONE * Geometry.RUNTIME_FRAME_SIZE / 2.0)
	print("%s %s scale=%.6f head=%.2f pivot=%s" % [label, actor.sprite.animation, actor.sprite.scale.x, displayed_width, pivot])
	if not actor.sprite.scale.is_equal_approx(actor._base_sprite_scale()):
		failures.append("AnimationPlayer overwrote clip scale: " + label)
	if absf(displayed_width - 74.0) > 5.0:
		failures.append("Displayed head size changed: " + label)
	if String(actor.sprite.animation).begins_with("clip_"):
		if pivot.distance_to(Vector2(0, Geometry.AGENT_GROUND_SINK)) > 0.01:
			failures.append("Authored clip foot pivot drifted: " + label)
