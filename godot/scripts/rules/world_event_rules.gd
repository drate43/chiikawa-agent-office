extends RefCounted

# No registry writes: unknown / response-waiting never establish leisure.
static func eligible(state: Dictionary) -> bool:
	if not state.visible or state.hidden or state.controlled or state.busy or not state.assignment_matches:
		return false
	if state.activity != "idle" or not state.pending_activity.is_empty():
		return false
	if state.requires_action or state.last_event == "session_end":
		return false
	if not state.assigned:
		return state.lifecycle not in ["completed", "failed", "interrupted", "disconnected"]
	if state.connection != "connected" or state.observed_activity != "idle":
		return false
	# Claude log adapter observes end_turn and emits session_idle with heuristic confidence.
	# Its Stop hook emits turn_completed instead; never treat that or an input wait as idle.
	if state.provider == "claude":
		return state.live_slot >= 0 and state.last_event == "session_idle" and state.lifecycle == "waiting" and state.connected
	if state.provider == "codex":
		return state.confirmed_codex_idle
	return state.provider == "orca" and state.lifecycle == "running"


const PHASES := {"morning": [0.0, 0.18], "day": [0.18, 0.55], "evening": [0.55, 0.72], "night": [0.72, 1.0]}
# Behavior activities that mean a character is doing real work (action_clips.gd BEHAVIOR_ACTIVITY).
const WORK_ACTIVITIES := ["coding", "researching", "planning", "testing", "debugging", "reviewing"]
const RECENT_LEADS := 2


static func in_phase(name: String, phase: float) -> bool:
	return phase >= float(PHASES[name][0]) and phase < float(PHASES[name][1])


# Key an event's "once a day" cap is counted in, or "" when uncapped. Rare scenes count real local
# dates: a game day is 720 s, shorter than their 1800 s cooldown, so a game-day cap never bit.
static func day_key(event: Dictionary, game_day: int, local_date: String) -> String:
	if event.get("once_per_local_date", false):
		return "date:" + local_date
	if event.get("once_per_day", false):
		return "game:%d" % game_day
	return ""


# Optional event "restoration_stage": the shared shelter must have reached that stage id (community_restoration stages order).
# An unknown id never starts (restoration_invalid is for data checks, not play).
static func restoration_open(event: Dictionary, stage_ids: Array, stage_index: int) -> bool:
	if not event.has("restoration_stage"):
		return true
	var needed := stage_ids.find(String(event.restoration_stage))
	return needed >= 0 and stage_index >= needed


# Optional event "weather" (weather_layer.gd): "rain" starts only while it rains, once per shower, and the
# scene is cancelled (weather_ended) when the shower stops. Any other value never starts (weather_invalid says why).
const WEATHERS := ["rain"]


static func weather_invalid(event: Dictionary) -> String:
	return "weather must be one of %s: %s" % [WEATHERS, event.weather] if event.has("weather") and not WEATHERS.has(event.weather) else ""


static func weather_open(event: Dictionary, raining: bool) -> bool:
	return not event.has("weather") or (event.weather == "rain" and raining)


# Key an event's "once per shower" cap is counted in, or "" when it has no weather.
static func weather_key(event: Dictionary, rain_serial: int) -> String:
	return "rain:%d" % rain_serial if event.get("weather") == "rain" else ""


static func morning(phase: float) -> bool:
	return in_phase("morning", phase)


static func working(activity: String) -> bool:
	return WORK_ACTIVITIES.has(activity)


# Fairness group of an event: its lead field, else its actor (a candidate list counts as one group).
static func lead(event: Dictionary) -> String:
	if event.has("lead"):
		return String(event.lead)
	return "|".join(event.actor) if event.actor is Array else String(event.actor)


# Ids to try this round. The lead that started longest ago goes first (random among ties) and its
# events follow in a weighted random order. Recent ids and the last RECENT_LEADS leads are tried only
# after every fresh event: a hard exclusion starved the base screen, where few leads can act
# (1200 s headless run 2026-10-31: nothing after 412 s while V03/C/V01 were ready).
static func attempt_order(events: Array, recent: Array, lead_started: Dictionary, random: RandomNumberGenerator) -> Array:
	var recent_ids: Array = recent.map(func(entry): return entry.id)
	var recent_leads: Array = recent.slice(-RECENT_LEADS).map(func(entry): return entry.lead)
	var tiers := [{}, {}, {}] # fresh, recent lead, recent id; each lead -> [[key, id]]
	for event in events:
		var weight := float(event.get("weight", 1.0))
		if not event.get("enabled", true) or weight <= 0.0:
			continue
		var key := lead(event)
		var groups: Dictionary = tiers[2 if recent_ids.has(event.id) else 1 if recent_leads.has(key) else 0]
		if not groups.has(key):
			groups[key] = []
		# Sorting by u^(1/w) descending is a weighted draw without replacement.
		groups[key].append([pow(random.randf(), 1.0 / weight), event.id])
	var order: Array = []
	for groups in tiers:
		var ties := {}
		for key in groups:
			ties[key] = random.randf()
		var leads: Array = groups.keys()
		leads.sort_custom(func(a, b):
			var first := float(lead_started.get(a, -INF))
			var second := float(lead_started.get(b, -INF))
			return first < second or (first == second and ties[a] < ties[b]))
		for key in leads:
			var entries: Array = groups[key]
			entries.sort_custom(func(a, b): return a[0] > b[0])
			for entry in entries:
				order.append(entry[1])
	return order


static func segment_distance(point: Vector2, start: Vector2, end: Vector2) -> float:
	return point.distance_to(Geometry2D.get_closest_point_to_segment(point, start, end))


# Optional event "stage", in preference order. Either {"venue": venue id, "offsets": [[dx, dy], ...]} from that
# venue's entrance (V14/V06 ramen front; each spot keeps the venue-guest door gap, no one within 96 px), or
# {"zone": zone id, "points": [[x, y], ...]} absolute spots inside that zone's bounds (V30 battle north strip).
const STAGE_DOOR_GAP := 96.0


static func stage_invalid(stage) -> String:
	if stage is Dictionary and stage.has("zone"):
		if not stage.zone is String or String(stage.zone).is_empty() or stage.has("venue"):
			return "stage.zone must be a zone id (and no venue)"
		var points = stage.get("points")
		if not points is Array or points.is_empty():
			return "stage.points must be a non-empty list"
		for point in points:
			if not point is Array or point.size() != 2 or not point.all(func(value): return typeof(value) in [TYPE_INT, TYPE_FLOAT]):
				return "stage point is [x, y]: %s" % [point]
		return ""
	if not stage is Dictionary or not stage.get("venue") is String or String(stage.venue).is_empty():
		return "stage.venue must be a venue id"
	var offsets = stage.get("offsets")
	if not offsets is Array or offsets.is_empty():
		return "stage.offsets must be a non-empty list"
	for offset in offsets:
		if not offset is Array or offset.size() != 2 or not offset.all(func(value): return typeof(value) in [TYPE_INT, TYPE_FLOAT]):
			return "stage offset is [x, y]: %s" % [offset]
		if Vector2(float(offset[0]), float(offset[1])).length() < STAGE_DOOR_GAP:
			return "stage offset within %d px of the entrance: %s" % [STAGE_DOOR_GAP, offset]
	return ""


static func stage_spots(stage: Dictionary, entrance: Vector2) -> Array:
	return stage.offsets.map(func(offset): return entrance + Vector2(float(offset[0]), float(offset[1])))


# Zone stage spots that lie inside the zone's bounds (a point outside them is dropped, not moved).
static func zone_stage_spots(stage: Dictionary, bounds: Rect2) -> Array:
	return stage.points.map(func(point): return Vector2(float(point[0]), float(point[1]))).filter(func(spot: Vector2): return bounds.has_point(spot))


# A zone is quiet when no work slot there is reserved and nobody is doing or about to do that zone's work
# (activity_zones: debugging -> battle). Real work always wins over a staged scene.
static func zone_busy(zone: String, reserved_by: Array, activities: Array, activity_zones: Dictionary) -> bool:
	if reserved_by.any(func(owner): return int(owner) != -1):
		return true
	return activities.any(func(activity): return not String(activity).is_empty() and activity_zones.get(activity) == zone)
