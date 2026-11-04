extends SceneTree

const EXTRA_IDS := ["momonga", "kurimanju", "rakko", "shisa", "kani"]
const FrameGeometry := preload("res://scripts/frame_geometry.gd")
const MAX_RENDERED_BODY_HEIGHT := 85.0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	var mode: OptionButton = main.find_child("AgentMode", true, false)
	mode.select(1)
	mode.item_selected.emit(1)
	for _frame in range(5):
		await physics_frame
	if world.agents.size() != 8 or world.controllers.size() != 8:
		_fail("Expected all eight registered actors")
		return
	for index in range(world.agents.size()):
		var actor = world.agents[index]
		var frames: SpriteFrames = actor.sprite.sprite_frames
		var idle_body: float = FrameGeometry.body_height(frames.get_frame_texture("idle_S", 0).get_image()) * actor.display_scale
		var walk_body := 0.0
		var neutral_walk_body: float = FrameGeometry.body_height(frames.get_frame_texture("walk_S", 0).get_image()) * actor.display_scale
		for frame in range(frames.get_frame_count("walk_S")):
			walk_body = maxf(walk_body, FrameGeometry.body_height(frames.get_frame_texture("walk_S", frame).get_image()) * actor.display_scale)
		var action: String = actor.action_animation_for("grass_pull", "S")
		var action_body := 0.0
		if not action.is_empty() and frames.has_animation(action):
			var original_animation: StringName = actor.sprite.animation
			actor.sprite.play(action)
			var action_scale: float = actor._base_sprite_scale().y
			for frame in range(frames.get_frame_count(action)):
				action_body = maxf(action_body, FrameGeometry.body_height(frames.get_frame_texture(action, frame).get_image()) * action_scale)
			actor.sprite.play(original_animation)
		if absf(idle_body - neutral_walk_body) > 0.1 or idle_body > MAX_RENDERED_BODY_HEIGHT or walk_body > MAX_RENDERED_BODY_HEIGHT or action_body > MAX_RENDERED_BODY_HEIGHT:
			_fail("Rendered body size exceeds village scale for %s: idle=%.1f walk=%.1f action=%.1f" % [actor.behavior_profile.character_id, idle_body, walk_body, action_body])
			return
		print("CAST BODY %s idle=%.1f walk=%.1f action=%.1f" % [actor.behavior_profile.character_id, idle_body, walk_body, action_body])
	if world.get_node_or_null("KurimanjuGuest") != null:
		_fail("Kurimanju has both an actor and a rest guest")
		return
	var rakko = world.agents[5]
	var read_clip: String = rakko.action_animation_for("studying", "S")
	var exam_clip: String = rakko.action_animation_for("exam", "S")
	var rest_clip: String = rakko.action_animation_for("resting", "S")
	if read_clip != "clip_rakko_v1_read_S" or exam_clip == read_clip or rest_clip != rakko.RAKKO_REST_COFFEE or not rakko.sprite.sprite_frames.has_animation(rest_clip):
		_fail("Rakko's planning, exam and rest motions are not distinct")
		return
	world.guest_visitors.start_momonga_guest_demo()
	world.guest_visitors.start_shisa_guest_demo()
	if world.guest_visitors.momonga_guest != null or world.guest_visitors.shisa_guest != null:
		_fail("Registered cast appeared again as a debug guest")
		return
	var starts := {}
	for offset in range(EXTRA_IDS.size()):
		var index := offset + 3
		var actor = world.agents[index]
		if actor.behavior_profile.character_id != EXTRA_IDS[offset]:
			_fail("Character order changed at index %d" % index)
			return
		var clip: String = actor.action_animation_for("grass_pull", "S")
		if not clip.begins_with("clip_") or not actor.sprite.sprite_frames.has_animation(clip):
			_fail("Missing v1 action clip for " + EXTRA_IDS[offset])
			return
		starts[index] = actor.position
		world.cast.assign_agent_state(index, "coding")
		if world.controllers[index].action_point == null or actor.route.is_empty():
			_fail("Coding route or action point is missing for " + EXTRA_IDS[offset])
			return
	for _frame in range(100):
		await physics_frame
	for index in starts:
		if world.agents[index].position.distance_to(starts[index]) < 5.0:
			_fail("Actor did not move toward work: " + EXTRA_IDS[index - 3])
			return
	print("FULL CAST V1 PASS: eight actors, five v1 action clips, five routed work walks")
	quit(0)


func _fail(message: String) -> void:
	push_error("FULL CAST V1 FAIL: " + message)
	quit(1)
