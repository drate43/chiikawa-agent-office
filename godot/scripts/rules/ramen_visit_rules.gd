extends RefCounted

# Pure decisions for the ramen shop visit: a strolling cast member sometimes walks to the ramen booth,
# sits on one of the painted stools for a while and comes back out. Caller: scripts/ramen_visits.gd.
# Tests: tests/test_ramen_visit_rules.gd, tests/test_ramen_interior.gd. Game-only staging, no session state.
const MAX_GUESTS := 3
const CHECK_SECONDS := 5.0 # one roll per check, so the chance does not depend on the frame rate
const CHANCE := 0.25
const DEPART_GAP_SECONDS := 30.0 # between any two departures: guests never walk to the door together
const ACTOR_COOLDOWN_SECONDS := 120.0
const STAY_SECONDS := Vector2(20.0, 40.0)
const WALK_TIMEOUT_SECONDS := 45.0


static func has_room(guest_count: int, seat_count: int) -> bool:
	return guest_count < mini(MAX_GUESTS, seat_count)


static func should_depart(since_last_depart: float, since_actor_visit: float, roll: float) -> bool:
	return since_last_depart >= DEPART_GAP_SECONDS and since_actor_visit >= ACTOR_COOLDOWN_SECONDS and roll < CHANCE


# taken: seat indices in use. A random free seat, -1 when all are taken.
static func pick_seat(taken: Array, seat_count: int, roll: float) -> int:
	var free: Array = range(seat_count).filter(func(seat): return not taken.has(seat))
	if free.is_empty():
		return -1
	return free[mini(int(roll * free.size()), free.size() - 1)]


# candidates: [{index, last_visit_s}]. The one that visited least recently; -1 when empty.
static func pick_guest(candidates: Array) -> int:
	var best := -1
	var best_last := INF
	for candidate in candidates:
		if float(candidate.last_visit_s) < best_last:
			best_last = float(candidate.last_visit_s)
			best = int(candidate.index)
	return best


static func stay_seconds(roll: float) -> float:
	return lerpf(STAY_SECONDS.x, STAY_SECONDS.y, clampf(roll, 0.0, 1.0))
