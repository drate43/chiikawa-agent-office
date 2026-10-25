extends Node

# Owns the social scene: the greet/gather/encourage/celebrate/relax sequence for idle companions,
# its cooldown and the Run-success celebration queue. Labels (`social_effects`) stay on the world
# because guest visitors and resident greetings share them.
const BehaviorStyles := preload("res://scripts/behavior_styles.gd")
const SOCIAL_PHASES := ["greet", "acknowledge", "gather", "encourage", "relax"]
const SOCIAL_SECONDS := {"greet": 1.0, "acknowledge": 0.8, "gather": 2.2, "encourage": 1.0, "celebrate": 1.2, "relax": 1.0}
var world: Node2D
var social_scene := {}
var social_seen_runs := {}
var social_success_pending := {}
var social_cooldown := 0.0
var social_tweens := {}


func social_available(index: int) -> bool:
	if index < 0 or index >= mini(3, world.agents.size()):
		return false
	if world.district_rest.owns(world.actor_keys[index]):
		return false
	var controller = world.controllers[index]
	var record: Dictionary = world.registry.records.get(world.actor_keys[index], {})
	return controller.agent_activity in ["idle", "unknown"] and controller.pending_activity.is_empty() and world.agents[index].task_state == "idle" and world.agents[index].route.is_empty() and not world.agents[index].controlled and world.registry.status(world.actor_keys[index]) not in ["waiting_approval", "disconnected", "failed", "interrupted"] and record.get("lifecycle") != "waiting"


func start_social(indices: Array, run_id: String, mock_success: bool = false, celebration_only: bool = false) -> void:
	if not social_scene.is_empty() or social_cooldown > 0.0 or indices.is_empty():
		return
	for index in indices:
		if not social_available(index):
			return
	world.guest_visitors.end_momonga_encounter()
	world.resident_manager.end_resident_greeting()
	social_scene = {"indices": indices.duplicate(), "run_id": run_id, "mock_success": mock_success,
		"success": celebration_only, "phases": ["celebrate", "relax"] if celebration_only else SOCIAL_PHASES.duplicate(),
		"step": -1, "timer": 0.0, "phase": ""}
	advance_social()


# Called by the world at its original point in _process (set_process(false) on this node).
func tick_social(delta: float) -> void:
	social_cooldown = maxf(0.0, social_cooldown - delta)
	if social_scene.is_empty():
		if social_cooldown <= 0.0:
			for run_id in social_success_pending.keys():
				var idle_indices := []
				for key in world.orca_slots:
					var index: int = world.orca_slots[key]
					if world.registry.records.get(key, {}).get("runId", "") == run_id and social_available(index):
						idle_indices.append(index)
				social_success_pending.erase(run_id)
				if not idle_indices.is_empty():
					start_social(idle_indices.slice(0, 3), run_id, false, true)
				break
		return
	for index in social_scene.indices:
		if not social_available(index):
			end_social()
			return
	social_scene.timer -= delta
	if social_scene.timer <= 0.0:
		advance_social()


func advance_social() -> void:
	if social_scene.is_empty():
		return
	social_scene.step += 1
	if social_scene.step >= social_scene.phases.size():
		end_social()
		return
	var phase: String = social_scene.phases[social_scene.step]
	if phase == "relax" and (bool(social_scene.mock_success) or bool(social_scene.success)):
		social_scene.mock_success = false
		social_scene.success = false
		social_success_pending.erase(social_scene.run_id)
		social_scene.phases.insert(social_scene.step, "celebrate")
		phase = "celebrate"
	social_scene.phase = phase
	social_scene.timer = SOCIAL_SECONDS[phase]
	world.camera_director.focus_social_moment(phase)
	var indices: Array = social_scene.indices
	var center := Vector2.ZERO
	for index in indices:
		center += world.agents[index].global_position
	center /= float(indices.size())
	for order in range(indices.size()):
		var index: int = indices[order]
		var actor = world.agents[index]
		var style: String = world.controllers[index].style
		var cue := String(BehaviorStyles.value(style, "social_cue"))
		var label: String = {"greet": "인사", "acknowledge": "화답", "gather": "모임", "encourage": "응원", "celebrate": "축하", "relax": "휴식"}[phase]
		world.social_effects[index].text = "%s %s" % [cue, label]
		world.debug_overlay.log_staged(world.actor_keys[index], "소셜 장면 %s (게임 연출)" % label)
		actor.show_reaction("social_" + phase)
		if social_tweens.has(index):
			social_tweens[index].kill()
		actor.social_lift = 0.0
		if phase == "gather":
			# Keep separate standing spots; collision bodies perform the short approach.
			var target := center + Vector2((order - (indices.size() - 1) / 2.0) * 105.0, 0)
			if actor.global_position.distance_to(target) <= 220.0:
				actor.social_destination = target
		elif phase in ["greet", "acknowledge", "encourage", "celebrate"]:
			actor.face_toward(center + Vector2(0, -30))
			var lift := float(BehaviorStyles.value(style, "social_lift"))
			var tween := world.create_tween()
			tween.tween_property(actor, "social_lift", lift, float(BehaviorStyles.value(style, "social_lift_seconds")))
			tween.tween_property(actor, "social_lift", 0.0, 0.25)
			social_tweens[index] = tween
		else:
			actor.social_destination = Vector2.INF


func end_social() -> void:
	world.camera_director.social_focus_remaining = 0.0
	world.camera_director.social_focus_indices.clear()
	if social_scene.is_empty():
		return
	for index in social_scene.indices:
		world.agents[index].social_destination = Vector2.INF
		if social_tweens.has(index):
			social_tweens[index].kill()
			social_tweens.erase(index)
		world.agents[index].social_lift = 0.0
		if world.agents[index].reaction_kind.begins_with("social_"):
			world.agents[index].clear_reaction()
		world.social_effects[index].text = ""
	social_scene.clear()
	social_cooldown = 8.0
	if world.live_mode == 1 and not world.live_sessions.values().has(0) and not world.orca_slots.values().has(0):
		world.agents[0].controlled = true
