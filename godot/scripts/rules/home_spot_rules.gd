extends RefCounted

# Pure rest-spot choice for walk_home (cast_director.gd): own door first, then a free door, then beside/above
# a door (OVERFLOW), so several resting sessions never stack on one point. Tests: tests/test_cast_rules_unit.gd
# (scene-free) and tests/test_home_door_clearance.gd / test_live_display_polish.gd (spots reachable in the village).
const LIFT := Vector2(0, -24) # stand just north of the door point
const SPACING := 40.0
const OVERFLOW := [Vector2(48, 0), Vector2(0, -56)]


# Another actor holds its spot while walking to it (route ends there) or standing within SPACING of it.
static func spot_taken(spot: Vector2, route: PackedVector2Array, position: Vector2) -> bool:
	return (not route.is_empty() and route[-1] == spot) or position.distance_to(spot) < SPACING


# homes: door points (zone_info.hamlet.interactionPositions); taken: spots held by others.
# Falls back to the own door when every door and overflow spot is taken.
static func pick(homes: Array, agent_index: int, taken: Array) -> Vector2:
	for offset in [Vector2.ZERO] + OVERFLOW:
		for step in range(homes.size()):
			var candidate: Vector2 = homes[(agent_index + step) % homes.size()] + LIFT + offset
			if taken.all(func(point: Vector2) -> bool: return point.distance_to(candidate) >= SPACING):
				return candidate
	return homes[agent_index % homes.size()] + LIFT
