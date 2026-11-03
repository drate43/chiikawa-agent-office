extends RefCounted

# Pure sprite-offset poses for mock_agent.gd: two-pose action and reaction sway, the gathered berry's path and
# the hunting weapon line. Inputs are plain values (no sprite, no action point).
# Tests: tests/test_mock_agent_rules_unit.gd (scene-free), tests/test_action_clips.gd, tests/test_hunting_weapons.gd.
const HUNT_CAST := ["chiikawa", "hachiware", "usagi"]
const REWARD_CAST := ["hachiware", "usagi", "momonga", "kurimanju", "rakko"]
const GATHER_CYCLE := 2.4
const WEAPON_HAND := Vector2(34, -38)
# The V1 sasumata opens toward the target, rather than a circle around its face.
const WEAPON_FORK := [Vector2(-10, 16), Vector2(-10, 7), Vector2(-6, 0), Vector2(6, 0), Vector2(10, 7), Vector2(10, 16)]


# +1 or -1 toward a target dx away; straight above or below counts as the right.
static func side_toward(dx: float) -> float:
	var direction := signf(dx)
	return 1.0 if direction == 0.0 else direction


# frame_count: frames of the playing clip; target_dx: action point x minus actor x (hunting only).
static func action_motion(action_type: String, character: String, frame_count: int, target_dx: float, phase: float) -> Dictionary:
	var supported := action_type == "hunting" and character in HUNT_CAST and frame_count == 2
	supported = supported or (action_type == "exam" and character == "hachiware" and frame_count == 2)
	supported = supported or (action_type == "receive_reward" and character in REWARD_CAST)
	if not supported:
		return {}
	var points: Array[Vector2]
	var angles: Array[float]
	if action_type == "hunting":
		var direction := side_toward(target_dx)
		points = [Vector2.ZERO, Vector2(-direction * 2.0, 0), Vector2(direction * 5.0, 0), Vector2.ZERO]
		angles = [0.0, -direction * 0.025, direction * 0.05, 0.0]
	elif action_type == "exam":
		points = [Vector2.ZERO, Vector2(1.5, 1.0), Vector2(-1.5, 1.0), Vector2.ZERO]
		angles = [0.0, 0.018, -0.018, 0.0]
	else:
		points = [Vector2.ZERO, Vector2(0, 2.0), Vector2(0, -3.0), Vector2.ZERO]
		angles = [0.0, 0.035, -0.025, 0.0]
	var progress := clampf(phase, 0.0, 1.0) * 3.0
	var index := mini(floori(progress), 2)
	var weight := progress - float(index)
	return {"position": points[index].lerp(points[index + 1], weight), "rotation": lerpf(angles[index], angles[index + 1], weight)}


static func reaction_motion(animation: String, kind: String, elapsed: float, character: String) -> Dictionary:
	var waiting := kind == "approval_wait" and character == "hachiware" and animation.begins_with("clip_waiting_")
	var idle := kind == "idle" and character in ["kurimanju", "rakko"] and animation.begins_with("clip_codex_idle_")
	var failed := kind in ["startled", "test_failed"] and character in ["kurimanju", "rakko"] and (animation.begins_with("clip_codex_surprised_") or animation.begins_with("clip_codex_disappointed_"))
	var passed := kind == "test_passed" and character == "hachiware" and animation.begins_with("clip_celebrating_")
	if waiting or idle:
		var sway := sin(elapsed * TAU / 2.4)
		return {"position": Vector2(0, -1.5 * (sway + 1.0) * 0.5), "rotation": sway * 0.02}
	if failed or passed:
		var t := clampf(elapsed / 0.9, 0.0, 1.0)
		var pulse := sin(t * PI)
		return {"position": Vector2(0, (-3.5 if passed else 2.5) * pulse), "rotation": (-0.045 if failed else 0.035) * pulse}
	return {}


# The berry's stage and offset over one GATHER_CYCLE of action_clock.
static func gathering_stage(clock: float, target_dx: float) -> Dictionary:
	var phase := fmod(clock, GATHER_CYCLE) / GATHER_CYCLE
	var direction := side_toward(target_dx)
	var reach := Vector2(direction * 35.0, -26.0)
	var hand := Vector2(direction * 27.0, -27.0)
	var inspect := Vector2(direction * 31.0, -27.0)
	var basket := Vector2(direction * 31.0, -17.0)
	if phase < 0.25:
		return {"stage": "reach", "position": reach}
	if phase < 0.5:
		return {"stage": "pick", "position": reach.lerp(hand, (phase - 0.25) * 4.0)}
	if phase < 0.75:
		return {"stage": "inspect", "position": hand.lerp(inspect, (phase - 0.5) * 4.0)}
	return {"stage": "deposit", "position": inspect.lerp(basket, (phase - 0.75) * 4.0)}


# target: action point relative to the actor; sweep: the style draws a sasumata fork.
static func weapon_pose(target: Vector2, motion_phase: float, sweep: bool, color: Color) -> Dictionary:
	var direction := (target - WEAPON_HAND).normalized()
	var side := Vector2(-direction.y, direction.x)
	var phase: float = clampf((motion_phase - 0.25) / 0.65, 0.0, 1.0)
	var thrust := sin(phase * PI)
	var distance := WEAPON_HAND.distance_to(target)
	var reach := lerpf(maxf(28.0, distance * 0.35), maxf(28.0, distance - 14.0), thrust)
	var junction := WEAPON_HAND + direction * reach
	var fork := PackedVector2Array()
	if sweep:
		for point in WEAPON_FORK:
			fork.append(junction + side * point.x + direction * point.y)
	return {"start": WEAPON_HAND - direction * 18.0, "end": junction, "fork": fork, "color": color}
