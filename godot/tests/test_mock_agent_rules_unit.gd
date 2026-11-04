extends SceneTree

# Scene-free unit tests for the decisions split out of mock_agent.gd: rules/steering_rules.gd (facing, arrival,
# head-on sidestep, stall, booth guard for a sidestep) and rules/actor_pose_rules.gd (sprite-offset poses).
const Steer := preload("res://scripts/rules/steering_rules.gd")
const Pose := preload("res://scripts/rules/actor_pose_rules.gd")
var failures := 0


func _eq(label: String, got: Variant, want: Variant) -> void:
	if got != want:
		failures += 1
		push_error("MOCK AGENT RULES FAIL %s: got %s want %s" % [label, str(got), str(want)])


func _near(label: String, got: Vector2, want: Vector2) -> void:
	_eq(label, got.is_equal_approx(want), true)
	if not got.is_equal_approx(want):
		print("  ", label, " got ", got, " want ", want)


# Booth fixture: an axis-aligned rect standing in for ambient_villagers.in_booth(point, margin).
func _booth(point: Vector2, margin: float) -> bool:
	return Rect2(100, 100, 100, 100).grow(margin).has_point(point)


func _initialize() -> void:
	_eq("facing east", Steer.facing_for(Vector2.RIGHT), "E")
	_eq("facing south (y down)", Steer.facing_for(Vector2.DOWN), "S")
	_eq("facing north-west", Steer.facing_for(Vector2(-1, -1)), "NW")
	_eq("facing just under 22.5 deg stays E", Steer.facing_for(Vector2.RIGHT.rotated(deg_to_rad(22.0))), "E")
	_eq("facing just over 22.5 deg turns SE", Steer.facing_for(Vector2.RIGHT.rotated(deg_to_rad(23.0))), "SE")
	_eq("pass radius mid-route", Steer.waypoint_radius(false, false), Steer.PASS_RADIUS)
	_eq("arrive radius at the end", Steer.waypoint_radius(false, true), Steer.ARRIVE_RADIUS)
	_eq("arrive radius at a delivery stop", Steer.waypoint_radius(true, false), Steer.ARRIVE_RADIUS)
	# Head-on: walking east, the other walks west 90px ahead and slightly south -> step north (away from it).
	var east := Vector2(125, 0)
	var west := Vector2(-125, 0)
	_near("head-on sidestep away from the other", Steer.head_on_offset(east, west, Vector2(90, 5)), Vector2(0, -Steer.SIDESTEP))
	_near("head-on sidestep mirrors", Steer.head_on_offset(east, west, Vector2(90, -5)), Vector2(0, Steer.SIDESTEP))
	_eq("too close to sidestep", Steer.head_on_offset(east, west, Vector2(Steer.HEAD_ON_MIN, 0)), Vector2.ZERO)
	_eq("too far to sidestep", Steer.head_on_offset(east, west, Vector2(Steer.HEAD_ON_MAX, 0)), Vector2.ZERO)
	_eq("other behind me", Steer.head_on_offset(east, west, Vector2(-90, 0)), Vector2.ZERO)
	_eq("other walking away", Steer.head_on_offset(east, east, Vector2(90, 0)), Vector2.ZERO)
	_eq("other crossing at a right angle still counts", Steer.head_on_offset(east, Vector2(-1, -125), Vector2(90, 5)) != Vector2.ZERO, true)
	_eq("approaching on a similar heading is no head-on", Steer.head_on_offset(east, Vector2(50, -100), Vector2(90, 60)), Vector2.ZERO)
	# Stall bookkeeping.
	var waypoint := Vector2(500, 0)
	_eq("new waypoint is progress", Steer.made_progress(waypoint, 100.0, Vector2.INF, INF), true)
	_eq("closing in by more than a step", Steer.made_progress(waypoint, 97.0, waypoint, 100.0), true)
	_eq("closing in by exactly a step stalls", Steer.made_progress(waypoint, 98.0, waypoint, 100.0), false)
	_eq("blocked by someone ahead", Steer.blocks_path(Vector2(60, 10), Vector2.RIGHT), true)
	_eq("not blocked by someone behind", Steer.blocks_path(Vector2(-60, 0), Vector2.RIGHT), false)
	_eq("not blocked at BLOCK_DISTANCE", Steer.blocks_path(Vector2(Steer.BLOCK_DISTANCE, 0), Vector2.RIGHT), false)
	_near("odd repath steps left of travel", Steer.stall_offset(Vector2.RIGHT, 1), Vector2(0, Steer.SIDESTEP))
	_near("even repath steps the other side", Steer.stall_offset(Vector2.RIGHT, 2), Vector2(0, -Steer.SIDESTEP))
	# Booth guard (3차 수정): ends near the booth or a path through its corner are refused.
	var in_booth := Callable(self, "_booth")
	_eq("clear sidestep", Steer.sidestep_enters_booth(Vector2(0, 0), Vector2(0, 64), Vector2(60, 64), in_booth), false)
	_eq("sidestep ending inside", Steer.sidestep_enters_booth(Vector2(150, 40), Vector2(150, 150), Vector2(150, 300), in_booth), true)
	_eq("sidestep ending within the end margin", Steer.sidestep_enters_booth(Vector2(150, 40), Vector2(150, 85), Vector2(300, 85), in_booth), true)
	_eq("sidestep end just outside the margin", Steer.sidestep_enters_booth(Vector2(150, 40), Vector2(150, 79), Vector2(300, 79), in_booth), false)
	_eq("passing leg cuts the corner", Steer.sidestep_enters_booth(Vector2(50, 150), Vector2(50, 50), Vector2(250, 250), in_booth), true)
	_eq("return from passing leg cuts the corner", Steer.sidestep_enters_booth(Vector2(0, 0), Vector2(50, 50), Vector2(50, 250), in_booth, Vector2(250, 50)), true)
	# Poses.
	_eq("side toward the right", Pose.side_toward(3.0), 1.0)
	_eq("side toward the left", Pose.side_toward(-3.0), -1.0)
	_eq("straight above counts as right", Pose.side_toward(0.0), 1.0)
	_eq("unsupported hunter has no two-pose", Pose.action_motion("hunting", "momonga", 2, 10.0, 0.5), {})
	_eq("hunting needs two frames", Pose.action_motion("hunting", "usagi", 4, 10.0, 0.5), {})
	_eq("reward needs no frame count", Pose.action_motion("receive_reward", "rakko", 0, 0.0, 0.0).is_empty(), false)
	_near("hunt lunges toward a target on the left", Pose.action_motion("hunting", "usagi", 2, -10.0, 2.0 / 3.0).position, Vector2(-5, 0))
	_near("exam settles back at the end", Pose.action_motion("exam", "hachiware", 2, 0.0, 1.0).position, Vector2.ZERO)
	_eq("reaction sway only for its character", Pose.reaction_motion("clip_waiting_S", "approval_wait", 0.6, "usagi"), {})
	_eq("startled kurimanju dips", Pose.reaction_motion("clip_codex_surprised_S", "startled", 0.45, "kurimanju").position.y > 0.0, true)
	_eq("startled recovers by 0.9s", absf(Pose.reaction_motion("clip_codex_surprised_S", "startled", 0.9, "kurimanju").position.y) < 0.001, true)
	_eq("gathering starts with reach", Pose.gathering_stage(0.0, 5.0).stage, "reach")
	_eq("gathering deposits last", Pose.gathering_stage(Pose.GATHER_CYCLE * 0.9, 5.0).stage, "deposit")
	_eq("gathering cycle repeats", Pose.gathering_stage(Pose.GATHER_CYCLE + 0.1, 5.0).stage, "reach")
	_eq("gathering mirrors to the left", Pose.gathering_stage(0.0, -5.0).position.x < 0.0, true)
	var weapon := Pose.weapon_pose(Vector2(134, -38), 0.6, true, Color.RED)
	_eq("weapon points at the target", weapon.end.y == Pose.WEAPON_HAND.y and weapon.end.x > Pose.WEAPON_HAND.x, true)
	_eq("sweep style draws the fork", weapon.fork.size(), Pose.WEAPON_FORK.size())
	_eq("plain style has no fork", Pose.weapon_pose(Vector2(134, -38), 0.6, false, Color.RED).fork.size(), 0)
	if failures > 0:
		quit(1)
		return
	print("MOCK AGENT RULES PASS")
	quit(0)
