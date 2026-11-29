extends RefCounted

# This adapter reads the original and expanded event catalogs. It produces commands only;
# capabilities describe what the receiving NEW world can actually execute.
const ResidentRules := preload("res://scripts/rules/idle_resident_rules.gd")
const EventPerformance := preload("res://scripts/event_performance.gd")
const Legacy := preload("res://scripts/rules/world_event_rules.gd")
const ACTORS := ["chiikawa", "hachiware", "usagi", "momonga", "kurimanju", "rakko", "shisa", "kani"]
const STATIC_STEPS := ["face", "say", "clip", "wait", "hop", "shake"]


static func assess(event: Dictionary, residents: Array, context: Dictionary, capabilities: Dictionary = {}) -> Dictionary:
	var result := {"id": String(event.get("id", "")), "title": String(event.get("title", "")),
		"status": "blocked", "reason": "", "unsupported_steps": [], "unsupported_actors": [],
		"source_ref": String(event.get("source_ref", "res://data/world_events.json#" + String(event.get("id", ""))))}
	var allowed_actors: Array = capabilities.get("actor_ids", ACTORS)
	var actors: Array = event.actor if event.get("actor") is Array else [event.get("actor", "")]
	if not actors.any(func(id): return allowed_actors.has(id)):
		result.unsupported_actors = actors.duplicate()
	var witnesses: Array = event.get("witnesses", [])
	if not witnesses.is_empty() and not witnesses.any(func(id): return allowed_actors.has(id)):
		result.unsupported_actors.append_array(witnesses)
	var invalid := EventPerformance.invalid(event)
	if invalid.is_empty():
		invalid = weather_invalid(event)
	if not invalid.is_empty():
		result.status = "unsupported"
		result.reason = "invalid_performance: " + invalid
		return result
	var steps: Array = event.performance.steps
	for index in range(steps.size()):
		if not capabilities.get("steps", STATIC_STEPS).has(steps[index].do):
			result.unsupported_steps.append({"index": index, "do": steps[index].do})
	if not result.unsupported_actors.is_empty() or not result.unsupported_steps.is_empty():
		result.status = "unsupported"
		result.reason = "unsupported_actor" if not result.unsupported_actors.is_empty() else "unsupported_step"
		return result
	var failure := condition_failure(event, context)
	if not failure.is_empty():
		result.reason = failure
		return result
	var bindings := _bindings(event, residents, context, allowed_actors)
	if bindings.has("reason"):
		result.reason = bindings.reason
		return result
	# Every referenced role and target must be supplied. Optional V1 background
	# observers can be absent: only their own steps are then omitted, explicitly.
	var executable: Array = []
	var skipped: Array = []
	for index in range(steps.size()):
		var step: Dictionary = steps[index]
		var who := String(step.who)
		var optional_mob: bool = event.get("mob_observer", "") == "optional"
		if who == "mob" and not bindings.has("mob") and optional_mob:
			skipped.append({"index": index, "reason": "optional_mob_absent"})
			continue
		if who != "both" and not bindings.has(who):
			result.reason = "role_missing:" + who
			return result
		if who == "both" and (not bindings.has("lead") or not bindings.has("witness")):
			result.reason = "role_missing:witness"
			return result
		var target := String(step.get("target", ""))
		if not target.is_empty() and target != "away" and not bindings.has(target):
			result.reason = "target_missing:" + target
			return result
		var command := step.duplicate(true)
		if step.get("return_origin", false):
			if step.do != "walk_to" or who not in ["lead", "witness"] or target != who \
					or step.has("offset") or step.has("fraction"):
				result.reason = "invalid_return_origin"
				return result
			target = who + "_origin"
			bindings[target] = {"id": "origin:" + who, "position": bindings[who].position}
		command.source_index = index
		command.actor_ids = [bindings.lead.id, bindings.witness.id] if who == "both" else [bindings[who].id]
		if not target.is_empty() and target != "away":
			command.target_position = bindings[target].position
			command.target_id = bindings[target].id
		if step.do == "say" and not command.has("text"):
			command.text = String(step.get("text_by_actor", {}).get(command.actor_ids[0], ""))
			if command.text.is_empty():
				result.reason = "text_missing_for_actor"
				return result
		executable.append(command)
	result.status = "eligible"
	result.reason = ""
	result.bindings = bindings
	result.steps = executable
	result.skipped_steps = skipped
	result.resident_ids = [bindings.lead.id]
	if bindings.has("witness") and allowed_actors.has(bindings.witness.id):
		result.resident_ids.append(bindings.witness.id)
	result.definition = event.duplicate(true)
	return result


static func weather_invalid(event: Dictionary) -> String:
	return "" if event.get("weather") == "clear" else Legacy.weather_invalid(event)


static func condition_failure(event: Dictionary, context: Dictionary) -> String:
	if not event.get("enabled", true) or float(event.get("weight", 1.0)) <= 0.0:
		return "disabled"
	if event.has("phase") and context.get("phase", "") != event.phase:
		return "phase"
	if event.has("weather") and context.get("weather", "") != event.weather:
		return "weather"
	if event.has("zone_quiet") and not context.get("quiet_zones", []).has(event.zone_quiet):
		return "zone_not_quiet:" + String(event.zone_quiet)
	if event.has("restoration_stage") and not context.get("restoration_stages", []).has(event.restoration_stage):
		return "restoration_stage"
	if event.get("once_per_day", false) and not context.get("game_day") is int:
		return "game_day_unknown"
	if event.get("once_per_local_date", false) and String(context.get("local_date", "")).is_empty():
		return "local_date_unknown"
	if event.get("weather") == "rain" and not context.get("rain_serial") is int:
		return "rain_serial_unknown"
	var usage: Dictionary = context.get("used", {})
	for key in usage_keys(event, context):
		if usage.get(key, false):
			return "already_used:" + key
	if event.has("creature"):
		var path := String(event.creature.get("sheet", {}).get("path", ""))
		if not context.get("props", []).has(path):
			return "prop_unavailable:" + path
	return ""


static func usage_keys(event: Dictionary, context: Dictionary) -> Array[String]:
	var result: Array[String] = []
	if event.get("once_per_day", false) and context.get("game_day") is int:
		result.append("%s:game:%d" % [event.id, context.game_day])
	if event.get("once_per_local_date", false) and not String(context.get("local_date", "")).is_empty():
		result.append("%s:date:%s" % [event.id, context.local_date])
	if event.get("weather") == "rain" and context.get("rain_serial") is int:
		result.append("%s:rain:%d" % [event.id, context.rain_serial])
	return result


static func _bindings(event: Dictionary, residents: Array, context: Dictionary, allowed: Array) -> Dictionary:
	var candidates: Array = event.actor if event.actor is Array else [event.actor]
	candidates = _rank_cast(candidates, context, "lead")
	var fixed: Dictionary = context.get("event_bound_roles", {})
	if fixed.has("lead"):
		candidates = candidates.filter(func(id): return id == fixed.lead)
	var witness_ids: Array = _rank_cast(residents.map(func(row): return row.id), context, "witness")
	var witnesses := residents.duplicate()
	witnesses.sort_custom(func(a, b): return witness_ids.find(a.id) < witness_ids.find(b.id))
	var roles: Dictionary = context.get("roles", {})
	var candidate_failure := "participants_unavailable"
	var everyone := residents.duplicate()
	for role in ["mob", "mob2"]:
		if roles.get(role) is Dictionary:
			everyone.append(roles[role])
	for lead_id in candidates:
		if not allowed.has(lead_id):
			continue
		for lead in everyone:
			if lead.get("id") != lead_id or not _resident_open(lead, event, true):
				continue
			var bindings := {"lead": lead}
			if not event.get("witnesses", []).is_empty() or event.get("witness_any", false):
				var activity := String(event.get("relationship_activity", ""))
				var best_cost := INF
				for other in witnesses:
					if fixed.has("witness") and other.id != fixed.witness:
						continue
					if other.id == lead_id or not allowed.has(other.id) or not _resident_open(other, event, false):
						continue
					if not event.get("witness_any", false) and not event.witnesses.has(other.id):
						continue
					if event.get("require_recent_companion", false) and (lead.get("last_companion", "") != other.id \
							or other.get("last_companion", "") != lead.id):
						continue
					var distance: float = lead.position.distance_to(other.position)
					if not (distance >= float(event.min_distance) and distance <= float(event.max_distance)):
						continue
					if activity.is_empty():
						bindings.witness = other
						break
					var related := ResidentRules.share_activity(lead_id, other.id, activity)
					if event.get("require_relationship", false) and not related:
						continue
					# The prior cast order resolves ties. Recent event appearances and
					# the last companion take precedence over a familiar pairing.
					var cost := 4 * int(context.get("recent_event_cast_counts", {}).get(other.id, 0))
					if lead.get("last_companion") == other.id or other.get("last_companion") == lead.id:
						cost += 2
					if related:
						cost -= 1
					if cost < best_cost:
						best_cost = cost
						bindings.witness = other
				if not bindings.has("witness") and event.get("mob_observer", "") != "fallback":
					continue
			for role in ["mob", "mob2", "staff", "creature", "worker"]:
				var value: Variant = roles.get(role)
				if value is Dictionary and value.get("position") is Vector2 and value.position.is_finite() \
						and value.get("available", false) and value.has("id"):
					bindings[role] = value
			if not bindings.has("witness") and event.get("mob_observer", "") == "fallback" and bindings.has("mob"):
				bindings.witness = bindings.mob
			if event.has("staff_anchor"):
				if not bindings.has("staff") or bindings.staff.get("anchor", "") != event.staff_anchor:
					return {"reason": "staff_anchor_missing:" + String(event.staff_anchor)}
				var distance: float = lead.position.distance_to(bindings.staff.position)
				if distance < float(event.staff_distance[0]) or distance > float(event.staff_distance[1]):
					candidate_failure = "staff_distance"
					continue
			if event.get("look_at", "") == "worker":
				if not bindings.has("worker") or not Legacy.working(String(bindings.worker.get("activity", ""))):
					return {"reason": "worker_missing"}
				if event.has("worker_activity") and bindings.worker.activity != event.worker_activity:
					return {"reason": "worker_activity"}
				var distance: float = lead.position.distance_to(bindings.worker.position)
				if distance < float(event.min_distance) or distance > float(event.max_distance):
					candidate_failure = "worker_distance"
					continue
			if event.get("look_at", "") == "mob_interacting" and (not bindings.has("mob") or not bindings.mob.get("interacting", false)):
				return {"reason": "interacting_mob_missing"}
			if event.has("stage"):
				var key := "venue:" + String(event.stage.venue) if event.stage.has("venue") else "zone:" + String(event.stage.zone)
				var anchor: Variant = context.get("anchors", {}).get(key)
				if not anchor is Dictionary or not anchor.get("safe", false) or not anchor.get("position") is Vector2:
					return {"reason": "safe_stage_missing:" + key}
				var required_anchor: Variant = event.stage.get("required_anchor")
				if required_anchor is Array and required_anchor.size() == 2 \
						and anchor.position != Vector2(float(required_anchor[0]), float(required_anchor[1])):
					return {"reason": "stage_anchor_mismatch:" + key}
				bindings.stage = {"id": key, "position": anchor.position}
			return bindings
	return {"reason": candidate_failure}


static func _rank_cast(ids: Array, context: Dictionary, role: String) -> Array:
	var result := ids.duplicate()
	if not context.has("recent_event_cast_counts") and not context.has("event_selection_attempt"):
		return result
	var counts: Dictionary = context.get("recent_event_cast_counts", {})
	var attempt := int(context.get("event_selection_attempt", 0))
	var offset := posmod(attempt + absi(role.hash()), maxi(1, ids.size()))
	result.sort_custom(func(a, b):
		var left := int(counts.get(a, 0))
		var right := int(counts.get(b, 0))
		if left != right:
			return left < right
		return posmod(ids.find(a) - offset, ids.size()) < posmod(ids.find(b) - offset, ids.size()))
	return result


static func _resident_open(resident: Dictionary, event: Dictionary, lead: bool) -> bool:
	if not resident.get("available", false) or resident.get("ai_busy", false) or not resident.get("visible", true) \
			or not resident.get("position") is Vector2 or not resident.position.is_finite() \
			or not event.get("zones", []).has(resident.get("zone", "")):
		return false
	if event.has("relationship_activity") and (resident.get("sleeping", false) or resident.get("assigned", false)):
		return false
	if lead and event.has("lead_life_actions") and (not event.lead_life_actions is Array \
			or not event.lead_life_actions.has(resident.get("life_action", ""))):
		return false
	if event.get("requires_sleep", false) and not resident.get("sleeping", false):
		return false
	if event.get("require_stationary", false) and not resident.get("stationary", false):
		return false
	if lead and event.get("require_unassigned", false) and resident.get("assigned", false):
		return false
	if lead and event.get("forbid_food_visible", false) and resident.get("food_visible", false):
		return false
	if lead and event.has("actor_motion_octants"):
		var octant := int(resident.get("motion_octant", -1))
		if resident.get("stationary", true) or not event.actor_motion_octants.any(func(value): return int(value) == octant):
			return false
	if not lead and event.get("witness_passing", "") == "required" and resident.get("stationary", true):
		return false
	return true
