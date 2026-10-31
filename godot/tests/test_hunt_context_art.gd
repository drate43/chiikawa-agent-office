extends SceneTree

const Geometry := preload("res://scripts/frame_geometry.gd")
const Clips := preload("res://scripts/action_clips.gd")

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
	var checked := 0
	for actor in world.agents:
		var id := String(actor.behavior_profile.character_id)
		if id not in ["shisa", "kurimanju", "rakko", "momonga", "kani"]:
			continue
		actor.set_physics_process(false)
		actor.controlled = false
		actor.velocity = Vector2.ZERO
		var animation: String = actor.clips.animation_for("hunting", "NW")
		if animation != "clip_context_hunting_S":
			return _fail(id + " did not select its hunting art with front fallback")
		actor.sprite.play(animation)
		var scale: Vector2 = actor._base_sprite_scale()
		var expected: float = float(actor.clips.display_scales.get(animation, Geometry.TARGET_BODY_HEIGHT / float(actor.clips.body_heights[animation])))
		if not is_equal_approx(scale.x, scale.y) or not is_equal_approx(scale.x, expected):
			return _fail(id + " hunting body size is inconsistent")
		if not actor.clips.weapon_animations.get(animation, false):
			return _fail(id + " would draw a second weapon")
		if not actor._base_sprite_position().is_equal_approx(Geometry.SPRITE_OFFSET * scale + Vector2(0, Geometry.AGENT_GROUND_SINK)):
			return _fail(id + " foot pivot moved with scale")
		actor.sprite.play("walk_E")
		if not actor._base_sprite_scale().is_equal_approx(Vector2.ONE * actor.display_scale):
			return _fail(id + " retained hunting scale while walking")
		checked += 1
	if checked != 5:
		return _fail("Missing cast actors")
	var clips := Clips.new("rakko")
	var valid: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/candidates/rakko_action_clips/context_hunting/action.json"))
	for invalid in [0, -0.5, "large", true]:
		var bad := valid.duplicate(true)
		bad.display_scale = invalid
		if clips._validate(bad).is_empty():
			return _fail("Invalid explicit display scale accepted")
	if clips._validate({"behavior":"hunting","directions":["S"],"frames_per_direction":1,"fps":1,"loop_policy":"loop","sheet_path":"x","frame_size":128,"character_id":"rakko","action_id":"bad","foot_pivot":[64,114],"body_height":0}).is_empty():
		return _fail("Invalid body measurement accepted")
	print("HUNT CONTEXT ART PASS: %d character poses, uniform body size, grounded feet, embedded weapons and walk reset" % checked)
	quit(0)

func _fail(message: String) -> void:
	push_error("HUNT CONTEXT ART FAIL: " + message)
	quit(1)
