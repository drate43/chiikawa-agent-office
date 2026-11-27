extends RefCounted

# Pure projection of observed NEW-scene facts. No world reference, catalog lookup,
# resource loading, clock reads, role spawning or legacy-map coordinate guesses.
const WorldRules := preload("res://scripts/rules/world_event_rules.gd")


# actor_facts: actual id/present/visible/position/zone/available, optional velocity,
# sleeping/assigned/food_visible and kind resident|staff|mob|creature. A worker
# target additionally needs activity_source=provider, activity_confirmed=true
# and activity_current=true (current connected live lease, not saved history).
# scene_facts: environment{period,raining}, game_day/local_date, role_ids,
# props[{path,ready}], anchors{key:{present,position,safe}},
# zones{zone:{present,reserved,work_active,pending_work}}, restoration_stages[].
static func build(actor_facts: Array, scene_facts: Dictionary, previous_weather: Dictionary = {}) -> Dictionary:
	var residents: Array[Dictionary] = []
	var actual: Array[Dictionary] = []
	var rejected: Array[Dictionary] = []
	var seen := {}
	for fact in actor_facts:
		if not fact is Dictionary or not fact.get("id") is String or fact.id.is_empty():
			rejected.append({"kind": "actor", "reason": "id_missing"})
			continue
		if seen.has(fact.id):
			rejected.append({"kind": "actor", "id": fact.id, "reason": "duplicate_id"})
			continue
		seen[fact.id] = true
		if fact.get("present") != true or not fact.get("position") is Vector2 or not fact.position.is_finite():
			rejected.append({"kind": "actor", "id": fact.id, "reason": "not_present_or_position_unknown"})
			continue
		var velocity: Variant = fact.get("velocity")
		var motion := motion_state(velocity)
		# Explicit moving-without-heading is useful for a passing witness, but it
		# never invents a motion octant for direction-gated V1 events.
		if not motion.known and fact.get("stationary") is bool:
			motion.stationary = fact.stationary
		var observation := {"id": fact.id, "position": fact.position,
			"zone": String(fact.get("zone", "")), "visible": fact.get("visible") == true,
			"available": fact.get("available") == true and fact.get("visible") == true,
			"ai_busy": fact.get("ai_busy", false) == true,
			"stationary": motion.stationary, "motion_octant": motion.octant,
			"sleeping": fact.get("sleeping", false) == true,
			"assigned": fact.get("assigned", false) == true,
			"food_visible": fact.get("food_visible", false) == true}
		# These are observed virtual-life facts, never inferred from Provider work.
		for field in ["life_action", "last_companion"]:
			if fact.get(field) is String:
				observation[field] = fact[field]
		var entry := {"observation": observation, "kind": String(fact.get("kind", "resident")),
			"anchor": String(fact.get("anchor", "")), "interacting": fact.get("interacting", false) == true,
			"activity": String(fact.get("activity", "")),
			"confirmed_work": fact.get("activity_source", "") == "provider" \
				and fact.get("activity_confirmed") == true and fact.get("activity_current") == true \
				and WorldRules.working(String(fact.get("activity", "")))}
		actual.append(entry)
		if entry.kind == "resident":
			residents.append(observation.duplicate(true))
	var environment: Variant = scene_facts.get("environment", {})
	if not environment is Dictionary:
		environment = {}
	var weather := weather_state(environment.get("raining"), previous_weather)
	var context := {"phase": String(environment.get("period", "")) if WorldRules.PHASES.has(environment.get("period")) else "",
		"weather": "rain" if weather.current_known and weather.raining else "clear" if weather.current_known else "",
		"roles": {}, "props": [], "anchors": {}, "quiet_zones": [], "restoration_stages": []}
	if weather.current_known:
		context.rain_serial = weather.rain_serial
	if scene_facts.get("game_day") is int and scene_facts.game_day >= 0:
		context.game_day = scene_facts.game_day
	var date: Variant = scene_facts.get("local_date")
	if date is String and _valid_date(date):
		context.local_date = date
	var selected: Variant = scene_facts.get("role_ids", {})
	if not selected is Dictionary:
		selected = {}
	for role in ["staff", "mob", "mob2", "creature", "worker"]:
		for entry in actual:
			var observation: Dictionary = entry.observation
			if selected.has(role) and selected[role] != observation.id:
				continue
			if not observation.visible:
				continue
			if role == "worker":
				if not entry.confirmed_work:
					continue
			else:
				if entry.kind != ("mob" if role == "mob2" else role) or not observation.available or observation.ai_busy:
					continue
			if role == "mob2" and context.roles.has("mob") and context.roles.mob.id == observation.id:
				continue
			var binding := observation.duplicate(true)
			# A worker is observable, not leased or made idle by this projection.
			binding.available = true
			if role == "worker":
				binding.activity = entry.activity
			elif role == "staff":
				binding.anchor = entry.anchor
			elif role in ["mob", "mob2"]:
				binding.interacting = entry.interacting
			context.roles[role] = binding
			break
		if selected.has(role) and not context.roles.has(role):
			rejected.append({"kind": "role", "id": String(selected[role]), "reason": "not_observed_as:" + role})
	var props: Variant = scene_facts.get("props", [])
	if props is Array:
		for prop in props:
			if prop is Dictionary and prop.get("ready") == true and prop.get("path") is String \
					and not prop.path.is_empty() and not context.props.has(prop.path):
				context.props.append(prop.path)
	var anchors: Variant = scene_facts.get("anchors", {})
	if anchors is Dictionary:
		for key in anchors:
			var anchor: Variant = anchors[key]
			if not key is String or not (key.begins_with("zone:") or key.begins_with("venue:")) \
					or not anchor is Dictionary or anchor.get("present") != true \
					or not anchor.get("position") is Vector2 or not anchor.position.is_finite():
				rejected.append({"kind": "anchor", "id": str(key), "reason": "not_present_or_position_unknown"})
				continue
			context.anchors[key] = {"position": anchor.position, "safe": anchor.get("safe") == true}
	var zones: Variant = scene_facts.get("zones", {})
	if zones is Dictionary:
		for id in zones:
			var zone: Variant = zones[id]
			if not id is String or not zone is Dictionary or zone.get("present") != true:
				continue
			if zone.get("reserved") != false or zone.get("work_active") != false or zone.get("pending_work") != false:
				continue
			var busy := false
			for entry in actual:
				if entry.confirmed_work and entry.observation.zone == id:
					busy = true
					break
			if not busy:
				context.quiet_zones.append(id)
	var stages: Variant = scene_facts.get("restoration_stages", [])
	if stages is Array:
		for id in stages:
			if id is String and not id.is_empty() and not context.restoration_stages.has(id):
				context.restoration_stages.append(id)
	return {"residents": residents, "context": context,
		"weather_state": {"known": weather.known, "raining": weather.raining, "rain_serial": weather.rain_serial},
		"rejected": rejected}


# Octants match V1 velocity.angle(): E=0, SE=1, S=2, SW=3, W=4, NW=5, N=6, NE=7.
# Route goals and actor facing never prove current movement direction.
static func motion_state(velocity: Variant) -> Dictionary:
	if not velocity is Vector2 or not velocity.is_finite():
		return {"known": false, "stationary": true, "octant": -1}
	if velocity.length_squared() <= 1.0:
		return {"known": true, "stationary": true, "octant": -1}
	return {"known": true, "stationary": false,
		"octant": posmod(roundi(wrapf(velocity.angle(), 0.0, TAU) / (PI / 4.0)), 8)}


# The first observed rainy state is a baseline (serial 0), not an invented
# historical clear->rain transition. Unknown samples preserve the last fact.
static func weather_state(raining: Variant, previous: Dictionary = {}) -> Dictionary:
	var known: bool = previous.get("known") == true and previous.get("raining") is bool
	var was_raining: bool = previous.get("raining", false) == true
	var serial := 0
	var saved: Variant = previous.get("rain_serial", 0)
	if (saved is int or saved is float) and is_finite(float(saved)) and float(saved) >= 0 \
			and float(saved) == floorf(float(saved)):
		serial = int(saved)
	if not raining is bool:
		return {"current_known": false, "known": known, "raining": was_raining, "rain_serial": serial}
	if known and not was_raining and raining:
		serial += 1
	return {"current_known": true, "known": true, "raining": raining, "rain_serial": serial}


static func _valid_date(date: String) -> bool:
	if date.length() != 10 or date[4] != "-" or date[7] != "-":
		return false
	var digits := date.substr(0, 4) + date.substr(5, 2) + date.substr(8, 2)
	for character in digits:
		if not character in "0123456789":
			return false
	var year := int(date.substr(0, 4))
	var month := int(date.substr(5, 2))
	var day := int(date.substr(8, 2))
	if year < 1 or month < 1 or month > 12:
		return false
	var days := [31, 29 if year % 4 == 0 and (year % 100 != 0 or year % 400 == 0) else 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
	return day >= 1 and day <= days[month - 1]
