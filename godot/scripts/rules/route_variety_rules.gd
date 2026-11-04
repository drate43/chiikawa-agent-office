extends RefCounted

# Route variety decisions for route_planner.gd and cast_director.route_agent_state.
# Tests: tests/test_route_variety_rules_unit.gd.

# Work zones whose next slot is reached straight from inside the zone. The graph has one node per zone (its
# entrance), so the graph route sent a worker out to the entrance and back between slots.
const INSIDE_SKIP_ZONES := ["forest", "forest_observe", "meadow", "battle"]
const NEAR_BEST_RATIO := 1.3


# True when a walker already inside a work zone should skip the graph and go straight to the next slot.
static func inside_zone_skip(zone_name: String, bounds: Rect2, from: Vector2) -> bool:
	return zone_name in INSIDE_SKIP_ZONES and bounds.has_point(from)


# Picks one route among candidates ({"cost": float, "route": PackedVector2Array}) whose cost is within
# ratio of best_cost. Same seed and candidates always give the same route; an empty list gives an empty route.
static func pick_route(candidates: Array, best_cost: float, ratio: float = NEAR_BEST_RATIO, seed: int = 0) -> PackedVector2Array:
	var near: Array = []
	for candidate: Dictionary in candidates:
		if candidate.cost <= best_cost * ratio + 0.001 and not near.any(func(other: Dictionary) -> bool: return other.route == candidate.route):
			near.append(candidate)
	if near.is_empty():
		return PackedVector2Array()
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.cost < b.cost)
	return near[posmod(seed, near.size())].route
