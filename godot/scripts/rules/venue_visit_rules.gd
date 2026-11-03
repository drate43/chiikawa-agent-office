extends RefCounted

# Pure decisions for venue visits: a strolling cast member sometimes walks to a venue booth and either sits on
# one of the painted seats inside (mode enter) or stands at the shop front looking at the stall (mode browse)
# for a while, then strolls on. trigger long_rest (mode enter, entrance "character_home"): a session napping past
# 15 min goes inside the home spot cast_director.walk_home gave it. Every number comes from the venue definition
# (data/venues.json). Caller: scripts/venue_visits.gd. Tests: tests/test_venue_visit_rules.gd, tests/test_venue_browse.gd,
# tests/test_venue_interior.gd, tests/test_venue_sleep.gd, tests/test_venue_mobs.gd (mob guests). Game-only staging,
# no session state.
const MODES := ["enter", "browse"]
const TRIGGERS := ["roam", "long_rest"]
const IMPLEMENTED_MODES := ["enter", "browse"]
const IMPLEMENTED_TRIGGERS := ["roam", "long_rest"]
# Named entrances resolved per character at run time instead of one fixed [x, y].
const CHARACTER_HOME := "character_home"
# long_rest has no roll, cooldown, stay, staff or booth: the nap itself decides when to go in and out.
const REQUIRED_LONG_REST := ["id", "label", "f2_id", "mode", "trigger", "entrance"]
const REQUIRED := ["id", "label", "f2_id", "mode", "trigger", "booth_key", "staff_id", "entrance", "max_guests", "check_seconds", "chance", "depart_gap_seconds", "actor_cooldown_seconds", "stay_seconds", "walk_timeout_seconds", "clip", "clip_variant"]
const REQUIRED_INTERIOR := ["room_kind", "caption", "caption_color", "background", "texture", "image_size", "seats", "seat_drop", "front_rect", "guest_scale"]
# guest_kinds (optional, default ["cast"]): "mob" lets background residents (ambient_villagers.gd) visit too, with
# their own cap, roll and cooldowns; max_mob_guests counts inside the venue cap max_guests (cast + mob <= max_guests).
const GUEST_KINDS := ["cast", "mob"]
const REQUIRED_MOB := ["max_mob_guests", "mob_chance", "mob_gap_seconds", "mob_cooldown_seconds", "mob_pick_distance", "mob_entrances"]


# "" when the definition can run; otherwise why it is skipped.
static func validate(venue: Dictionary) -> String:
	if venue.get("trigger", "") == "long_rest":
		return _validate_long_rest(venue)
	for key in REQUIRED:
		if not venue.has(key):
			return "missing field %s" % key
	if not MODES.has(venue.mode):
		return "unknown mode %s" % venue.mode
	if not TRIGGERS.has(venue.trigger):
		return "unknown trigger %s" % venue.trigger
	if not IMPLEMENTED_MODES.has(venue.mode):
		return "mode %s is not implemented yet" % venue.mode
	if not IMPLEMENTED_TRIGGERS.has(venue.trigger):
		return "trigger %s is not implemented yet" % venue.trigger
	if not (venue.entrance is Array) or venue.entrance.size() != 2 or venue.stay_seconds.size() != 2:
		return "entrance and stay_seconds need two numbers"
	var mob_problem := _validate_mob(venue)
	if not mob_problem.is_empty():
		return mob_problem
	if venue.mode == "browse":
		return "" # stands outside at the entrance: no interior
	if not venue.has("interior"):
		return "missing field interior"
	for key in REQUIRED_INTERIOR:
		if not venue.interior.has(key):
			return "missing field interior.%s" % key
	if venue.interior.seats.is_empty():
		return "interior.seats needs at least one seat"
	return ""


static func _validate_mob(venue: Dictionary) -> String:
	var kinds = venue.get("guest_kinds", ["cast"])
	if not (kinds is Array) or kinds.is_empty() or kinds.any(func(kind): return not GUEST_KINDS.has(kind)):
		return "guest_kinds needs a non-empty list of %s" % [GUEST_KINDS]
	if not kinds.has("mob"):
		return ""
	for key in REQUIRED_MOB:
		if not venue.has(key):
			return "missing field %s" % key
	if int(venue.max_mob_guests) < 1 or int(venue.max_mob_guests) > int(venue.max_guests):
		return "max_mob_guests must be 1..max_guests"
	if not (venue.mob_entrances is Array) or venue.mob_entrances.size() < int(venue.max_mob_guests) or venue.mob_entrances.any(func(point): return not (point is Array) or point.size() != 2):
		return "mob_entrances needs one [x, y] per mob guest"
	return ""


static func guest_kinds(venue: Dictionary) -> Array:
	return venue.get("guest_kinds", ["cast"])


# Mobs take only what the cast leaves: their own cap, and cast + mob within the venue cap (and the seats inside).
static func has_mob_room(venue: Dictionary, cast_count: int, mob_count: int, seat_count: int) -> bool:
	return guest_kinds(venue).has("mob") and mob_count < int(venue.max_mob_guests) and cast_count + mob_count < mini(int(venue.max_guests), seat_count)


static func should_mob_depart(venue: Dictionary, since_last_mob_depart: float, since_mob_visit: float, roll: float) -> bool:
	return since_last_mob_depart >= float(venue.mob_gap_seconds) and since_mob_visit >= float(venue.mob_cooldown_seconds) and roll < float(venue.mob_chance)


static func _validate_long_rest(venue: Dictionary) -> String:
	for key in REQUIRED_LONG_REST:
		if not venue.has(key):
			return "missing field %s" % key
	if venue.mode != "enter":
		return "trigger long_rest needs mode enter"
	if not (venue.entrance is String and venue.entrance == CHARACTER_HOME):
		return "trigger long_rest needs entrance %s" % CHARACTER_HOME
	# No room view yet: the only home picture (Chiikawa's room_shell.png) has no bed to put sleepers on.
	if venue.has("interior"):
		return "trigger long_rest has no interior yet"
	return ""


# Places a guest can take: painted seats inside (enter), or the guest cap itself at the shop front (browse).
static func spots(venue: Dictionary) -> int:
	return int(venue.max_guests) if venue.mode == "browse" else venue.interior.seats.size()


static func has_room(venue: Dictionary, guest_count: int, seat_count: int) -> bool:
	return guest_count < mini(int(venue.max_guests), seat_count)


static func should_depart(venue: Dictionary, since_last_depart: float, since_actor_visit: float, roll: float) -> bool:
	return since_last_depart >= float(venue.depart_gap_seconds) and since_actor_visit >= float(venue.actor_cooldown_seconds) and roll < float(venue.chance)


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


static func stay_seconds(venue: Dictionary, roll: float) -> float:
	return lerpf(float(venue.stay_seconds[0]), float(venue.stay_seconds[1]), clampf(roll, 0.0, 1.0))
