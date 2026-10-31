extends SceneTree

const ActionClips := preload("res://scripts/action_clips.gd")
const BehaviorController := preload("res://scripts/behavior_controller.gd")
const FIXTURE_ROOT := "res://tests/fixtures/action_clips/metadata_clips/"
const FAKE_POINT := "extends Node2D\nsignal action_marker(interaction_id, marker)\nvar interaction_id := 'metadata-point'\nvar kind := 'Target'\nvar animation_state := 'working'\nvar motion_phase := 0.0\n"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	ActionClips.set_roots([FIXTURE_ROOT])
	var actor: CharacterBody2D = load("res://scenes/mock_agent.tscn").instantiate()
	actor.behavior_profile = load("res://assets/candidates/chiikawa_grass_pull_v1/behavior_profile.tres").duplicate(true)
	actor.behavior_profile.behavior_variants["hunting"] = "fast_hunt"
	root.add_child(actor)
	if actor.clips.by_behavior.keys().size() != 2 or actor.clips.by_behavior.has("grass_pull"):
		_fail("Mismatched character clip was not rejected")
		return
	if actor.clips.animation_for("hunting", "E", "fast_hunt", ["Target"]) != "clip_fast_hunt_E":
		_fail("Animation ID and variant were not selected")
		return
	if actor.clips.animation_for("hunting", "E", "fast_hunt", []).is_empty() == false:
		_fail("Required prop was ignored")
		return
	var script := GDScript.new()
	script.source_code = FAKE_POINT
	if script.reload() != OK:
		_fail("Fake interaction did not compile")
		return
	var point := Node2D.new()
	point.set_script(script)
	actor.add_child(point)
	actor.bind_action_point(point, "hunting")
	if actor.action_animation_for("hunting", "E") != "clip_fast_hunt_E":
		_fail("Character profile variant did not reach clip lookup")
		return
	point.kind = "Weed"
	if actor.action_animation_for("hunting", "E") == "clip_fast_hunt_E":
		_fail("Wrong active prop still selected the hunting variant")
		return
	point.kind = "Target"
	if actor.clip_interrupt_priority("clip_fast_hunt_E") != 2 or actor.clip_interrupt_priority("clip_high_exam_S") != 10:
		_fail("Clip priority metadata was not loaded")
		return
	var controller := BehaviorController.new()
	root.add_child(controller)
	controller.setup(0, actor)
	var requests: Array[String] = []
	controller.transition_requested.connect(func(activity: String) -> void: requests.append(activity))
	controller.behavior_state = "Working"
	controller.current_animation = "clip_fast_hunt_E"
	controller.pending_activity = "testing"
	controller.aggregation_remaining = 0.0
	controller.dwell_remaining = 5.0
	actor.facing = "S"
	controller._try_transition()
	if requests != ["testing"]:
		_fail("Higher-priority test clip did not interrupt work dwell")
		return
	controller.current_animation = "clip_high_exam_S"
	controller.pending_activity = "debugging"
	controller.dwell_remaining = 5.0
	actor.facing = "E"
	controller._try_transition()
	if requests != ["testing"] or controller.pending_activity != "debugging":
		_fail("Lower-priority clip interrupted the minimum dwell")
		return
	ActionClips.set_roots(["res://assets/generated/", "res://assets/candidates/"])
	print("ACTION METADATA PASS")
	quit(0)


func _fail(message: String) -> void:
	ActionClips.set_roots(["res://assets/generated/", "res://assets/candidates/"])
	push_error("ACTION METADATA FAIL: " + message)
	quit(1)
