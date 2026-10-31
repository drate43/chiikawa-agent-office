extends SceneTree

const IDS := ["chiikawa", "hachiware", "usagi"]
const SPEEDS := [0.9, 1.15, 1.5]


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
	for _frame in range(6):
		await physics_frame
	for index in range(3):
		world.cast.assign_agent_state(index, "coding")
		var controller = world.controllers[index]
		controller.dwell_remaining = 0.0
		controller.action_point.motion_phase = 0.9
		world.cast.assign_agent_state(index, "idle")
		var actor = world.agents[index]
		var point = controller.action_point
		if point == null or point.kind != "RestSpot" or controller.zone_name != "rest" or actor.route.is_empty() or point.food_visible:
			_fail("Idle did not start a walking route without premature food: " + IDS[index])
			return
		if actor.behavior_profile.character_id != IDS[index]:
			_fail("Wrong character profile: " + IDS[index])
			return
		if index > 0:
			actor.global_position = point.action_position
			actor._arrive()
	# Keep the three non-moving fixture actors from physically blocking the one natural walk.
	# Their assigned points/actions remain active; this test does not cover agent collision routing.
	var peer_collision_shapes: Array[CollisionShape2D] = []
	var peer_collision_states: Array[bool] = []
	for index in range(1, world.agents.size()):
		var collision_shape: CollisionShape2D = world.agents[index].get_node("CollisionShape2D")
		peer_collision_shapes.append(collision_shape)
		peer_collision_states.append(collision_shape.disabled)
		collision_shape.set_deferred("disabled", true)
	var arrived := false
	for _frame in range(1200):
		await physics_frame
		arrived = world.controllers[0].action_point != null and world.controllers[0].action_point.animation_state == "working"
		if arrived:
			break
	if not arrived:
		var controller = world.controllers[0]
		var actor = world.agents[0]
		var point = controller.action_point
		var peer_positions := []
		for index in range(1, world.agents.size()):
			peer_positions.append({"index": index, "position": world.agents[index].global_position, "route": world.agents[index].route, "collision_disabled": peer_collision_shapes[index - 1].disabled})
		_fail("Idle character did not walk to its rest spot: pos=%s route=%s route_index=%d velocity=%s next=%s stalled=%.2f repaths=%d yield=%s activity=%s state=%s pending=%s reaction=%s point=%s target=%s peers=%s social=%s guest=%s riverside=%s" % [actor.global_position, actor.route, actor.route_index, actor.velocity, actor.navigation_agent.get_next_path_position(), actor.stalled_seconds, actor.repath_attempts, actor.yield_target, controller.agent_activity, controller.behavior_state, controller.pending_activity, actor.reaction_kind, point.interaction_id if point != null else "<null>", point.action_position if point != null else Vector2.INF, peer_positions, world.social_director.social_scene, world.guest_visitors.momonga_encounter, world.riverside.visit])
		return
	for index in range(peer_collision_shapes.size()):
		peer_collision_shapes[index].set_deferred("disabled", peer_collision_states[index])
	await create_timer(0.35).timeout
	for index in range(3):
		var actor = world.agents[index]
		var controller = world.controllers[index]
		var point = controller.action_point
		if controller.behavior_state != "Resting" or actor.task_state != "idle" or actor.global_position.distance_to(point.action_position) > 32.0:
			_fail("Idle actor did not arrive at its reserved rest spot: %s / distance %.1f / state %s" % [IDS[index], actor.global_position.distance_to(point.action_position), controller.behavior_state])
			return
		if point.animation_state != "working" or point.work_tween == null or point.food_visible or not is_equal_approx(actor.behavior_profile.animation_speed, SPEEDS[index]):
			_fail("Idle rest without gathered food did not use the character profile: " + IDS[index])
			return
	var previous = world.controllers[0].action_point
	world.controllers[0].dwell_remaining = 6.0
	world.cast.assign_agent_state(0, "waiting_approval")
	if previous.food_visible or previous.animation_state != "idle" or previous.work_tween != null:
		_fail("New activity did not cancel food immediately")
		return
	world.controllers[0].dwell_remaining = 0.0
	world.controllers[0]._process(0.1)
	var board_point = world.controllers[0].action_point
	if board_point == previous or board_point == null or not board_point.interaction_id.begins_with("central_") or previous.reserved_by != -1:
		_fail("Approval did not move from its rest point to the request board")
		return
	world.agents[0]._arrive()
	await create_timer(0.35).timeout
	if previous.food_visible or previous.animation_state != "idle" or world.agents[0].active_action_point != null:
		_fail("Approval showed food or began a work action")
		return
	world.controllers[0].dwell_remaining = 0.0
	world.cast.assign_agent_state(0, "unknown")
	world.agents[0]._arrive()
	await create_timer(0.35).timeout
	if previous.food_visible or previous.animation_state != "idle" or world.controllers[0].current_action_type != "idle":
		_fail("Unknown activity showed food or began a work action")
		return
	world.controllers[0].dwell_remaining = 0.0
	world.cast.assign_agent_state(0, "coding")
	world.controllers[0].dwell_remaining = 0.0
	world.cast.assign_agent_state(0, "completed")
	var reward = world.controllers[0].action_point
	if reward == null or not reward.interaction_id.begins_with("central_") or reward.food_visible:
		_fail("Completion was assigned food instead of a central reward")
		return
	world.agents[0]._arrive()
	await create_timer(0.35).timeout
	if reward.animation_state != "reward_pickup" or reward.food_visible or world.controllers[0].current_action_type != "receive_reward":
		_fail("Completed pickup was replaced by idle eating")
		return
	var resting_point = world.controllers[1].action_point
	world.controllers[1].dwell_remaining = 0.0
	world.cast.assign_agent_state(1, "completed")
	var next_reward = world.controllers[1].action_point
	if next_reward == resting_point or next_reward == null or not next_reward.interaction_id.begins_with("central_") or resting_point.food_visible:
		_fail("Idle-to-completed transition reused the rest point instead of the reward counter")
		return
	print("IDLE REST PASS: walking arrival, three profiles, no food without gathering, immediate cancellation, neutral approval/unknown, reward exclusion")
	quit(0)


func _fail(message: String) -> void:
	push_error("IDLE REST FAIL: " + message)
	quit(1)
