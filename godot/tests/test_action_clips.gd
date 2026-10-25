extends SceneTree
# Contract action clips: played when delivered (incl. a mirrored direction), legacy behavior when absent, runtime catalog copy == contracts/.
# The fixture clips (hunting E/W mirrored, surprised S once) are synthetic 128px sheets, not art.

const ActionClips := preload("res://scripts/action_clips.gd")
const BehaviorController := preload("res://scripts/behavior_controller.gd")
const FIXTURE_ROOT := "res://tests/fixtures/action_clips/"
const ACTIVITY_ROOT := "res://tests/fixtures/action_clips/activity_clips/"
const FAKE_POINT := "extends Node2D\nsignal action_marker(interaction_id, marker)\nvar interaction_id := 'fake'\nvar animation_state := 'working'\nvar kind := 'Target'\nvar motion_phase := 0.0\n"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var problem := _check_catalog_copy()
	if problem.is_empty():
		problem = await _check_clips()
	if problem.is_empty():
		problem = await _check_activity_clips()
	ActionClips.set_roots(["res://assets/generated/", "res://assets/candidates/"])
	if problem.is_empty():
		print("ACTION CLIPS PASS")
		quit(0)
	else:
		push_error("ACTION CLIPS FAIL: " + problem)
		quit(1)


func _check_catalog_copy() -> String:
	var catalog = JSON.parse_string(FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../contracts/action_catalog.json")))
	var activities := {}
	var behaviors := {}
	var canon := {}
	for entry in catalog.behaviors:
		behaviors[entry.behavior] = entry.activity
		canon[entry.behavior] = entry.canon_status
		activities[entry.activity] = true
	if behaviors != ActionClips.BEHAVIOR_ACTIVITY:
		return "BEHAVIOR_ACTIVITY differs from contracts/action_catalog.json"
	if canon != ActionClips.BEHAVIOR_CANON:
		return "BEHAVIOR_CANON differs from contracts/action_catalog.json"
	for kind in ActionClips.REACTION_ACTIVITY:
		if not activities.has(ActionClips.REACTION_ACTIVITY[kind]):
			return "REACTION_ACTIVITY names an activity missing from the catalog: " + kind
	for action in BehaviorController.ACTIVITY_ACTIONS.values():
		if not behaviors.has(ActionClips.ACTION_TYPE_BEHAVIOR.get(action, action)):
			return "BehaviorController action has no catalog behavior: " + action
	return ""


func _spawn(roots: Array) -> CharacterBody2D:
	ActionClips.set_roots(roots)
	var agent: CharacterBody2D = load("res://scenes/mock_agent.tscn").instantiate()
	root.add_child(agent)
	return agent


func _check_clips() -> String:
	var present := _spawn([FIXTURE_ROOT])
	var absent := _spawn([])
	if present.clips.by_behavior.keys().size() != 2:
		return "Fixture index did not load exactly its two clips"
	# (b) Without clips every lookup is the legacy one.
	if not absent.clips.is_empty():
		return "Agent without an index has clips"
	for query in [["grass_pull", "N"], ["grass_pull", "S"], ["hunting", "E"], ["exam", "S"], ["resting", "S"]]:
		var legacy: String = absent.action_animation_for(query[0], query[1])
		if legacy.begins_with("clip_"):
			return "Legacy lookup returned a clip: " + str(query)
		if query[0] != "hunting" and present.action_animation_for(query[0], query[1]) != legacy:
			return "A behavior without a clip changed: " + str(query)
	absent.show_reaction("startled")
	if absent.reaction_clip != "":
		return "Agent without clips started a reaction clip"
	# (a) Contract clips play, including the mirrored direction.
	if present.action_animation_for("hunting", "E") != "clip_hunting_E" or present.action_animation_for("hunting", "W") != "clip_hunting_W":
		return "Hunting clip lookup failed"
	if present.action_animation_for("hunting", "N") != absent.action_animation_for("hunting", "N"):
		return "A direction the clip does not list must stay legacy"
	var frames: SpriteFrames = present.sprite.sprite_frames
	if not frames.get_animation_loop("clip_hunting_E") or frames.get_animation_loop("clip_surprised_S") or frames.get_frame_count("clip_hunting_W") != 2:
		return "Clip loop policy or frame count wrong"
	var east: Image = frames.get_frame_texture("clip_hunting_E", 0).get_image()
	var west: Image = frames.get_frame_texture("clip_hunting_W", 0).get_image()
	if east.get_pixel(10, 100).a < 0.99 or east.get_pixel(117, 100).a > 0.0 or west.get_pixel(117, 100).a < 0.99 or west.get_pixel(10, 100).a > 0.0:
		return "W is not a horizontal flip of E"
	var point := Node2D.new()
	var script := GDScript.new()
	script.source_code = FAKE_POINT
	script.reload()
	point.set_script(script)
	present.add_child(point)
	present.task_state = "debugging"
	present.bind_action_point(point, "hunting")
	for direction in ["E", "W"]:
		present.facing = direction
		await physics_frame
		await physics_frame
		if present.sprite.animation != "clip_hunting_" + direction or not present.sprite.is_playing():
			return "Hunting clip is not playing facing " + direction + ": " + str(present.sprite.animation)
	if present.clip_minimum_duration("clip_hunting_E") != 7.0 or absent.clip_minimum_duration("clip_hunting_E") != 0.0:
		return "minimum_duration not reported"
	present.bind_action_point(null)
	present.task_state = "idle"
	present.facing = "S"
	present.show_reaction("notice")
	if present.reaction_clip != "":
		return "A non-mapped reaction started a clip"
	present.show_reaction("startled")
	await physics_frame
	await physics_frame
	if present.sprite.animation != "clip_surprised_S" or present.reaction_clip_minimum != 2.5:
		return "Reaction clip did not play: " + str(present.sprite.animation)
	var controller := BehaviorController.new()
	root.add_child(controller)
	controller.setup(0, present)
	controller.play_alert()
	if controller.reaction_remaining != 2.5:
		return "Alert did not honor the clip minimum_duration: " + str(controller.reaction_remaining)
	await create_timer(0.5).timeout
	if present.sprite.animation != "clip_surprised_S" or present.sprite.is_playing() or present.sprite.frame != 1:
		return "A once clip must hold its last frame instead of looping"
	present.clear_reaction()
	await physics_frame
	if String(present.sprite.animation).begins_with("clip_") or present.reaction_clip != "":
		return "clear_reaction left the clip playing"
	return ""


# waiting (approval wait at the board), eating (idle with food) and idle (unknown) each get their own clip, else today's resting motion.
func _check_activity_clips() -> String:
	var present := _spawn([ACTIVITY_ROOT])
	var absent := _spawn([])
	if present.clips.by_behavior.keys().size() != 3:
		return "Activity fixture did not load its three clips"
	# The controller maps these activities to their own catalog behaviors.
	for pair in [["waiting_approval", "waiting"], ["unknown", "idle"], ["idle", "resting"]]:
		if BehaviorController.ACTIVITY_ACTIONS[pair[0]] != pair[1]:
			return "ACTIVITY_ACTIONS[%s] is not %s" % pair
	# waiting: the approval_wait reaction plays the clip and clears with the reaction.
	absent.show_reaction("approval_wait")
	if absent.reaction_clip != "":
		return "approval_wait started a clip without one"
	present.facing = "E" # the fixture only has S; other directions fall back to the front clip
	present.show_reaction("approval_wait")
	await physics_frame
	await physics_frame
	if present.reaction_clip != "clip_waiting_S" or present.sprite.animation != "clip_waiting_S":
		return "approval_wait did not play the waiting clip: " + str(present.sprite.animation)
	present.clear_reaction()
	# eating: an idle rest spot with food binds the eating type; it plays its clip, and resting still stands in for it.
	if present.action_animation_for("eating", "S") != "clip_eating_S" or absent.action_animation_for("eating", "S").begins_with("clip_"):
		return "eating lookup wrong"
	var controller := BehaviorController.new()
	root.add_child(controller)
	controller.setup(0, present)
	var point := Node2D.new()
	var script := GDScript.new()
	script.source_code = FAKE_POINT + "var food_visible := true\n"
	script.reload()
	point.set_script(script)
	present.add_child(point)
	controller.action_point = point
	present.task_state = "idle"
	present.bind_action_point(point, "eating")
	present.facing = "S"
	await physics_frame
	await physics_frame
	if present.sprite.animation != "clip_eating_S":
		return "Idle with food did not play the eating clip: " + str(present.sprite.animation)
	present.bind_action_point(point, "resting")
	if present.action_animation_for("resting", "S") != "clip_eating_S":
		return "Same-activity fallback between resting and eating changed"
	present.bind_action_point(null)
	# idle (unknown): own clip when present, today's idle animation otherwise.
	for agent in [present, absent]:
		agent.task_state = "unknown"
		agent.facing = "S"
	await physics_frame
	await physics_frame
	if present.sprite.animation != "clip_idle_S":
		return "unknown did not play the idle clip: " + str(present.sprite.animation)
	if String(absent.sprite.animation).begins_with("clip_") or absent.sprite.animation != "idle_S":
		return "unknown without a clip changed: " + str(absent.sprite.animation)
	return ""
