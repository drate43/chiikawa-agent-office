extends RefCounted

# Pure command scheduler. The renderer/path adapter must acknowledge every command;
# declaring a capability alone can never manufacture a completed village event.
const Rules := preload("res://scripts/rules/idle_world_event_rules.gd")
const EventPerformance := preload("res://scripts/event_performance.gd")
const Variants := preload("res://scripts/rules/event_variant_rules.gd")
const PREVIEW_SECONDS := 1.0
const ACK_GRACE_SECONDS := 2.0

var _catalog: Array = []
var _capabilities := {}
var _active := {}
var _groups: Array = []
var _pending: Array = []
var _cooldowns := {}
var _used := {}
var _last_variant := {}
var _positions := {}
var _next_start := 0.0
var _global_cooldown := 45.0
var _reaction_seconds := 1.5
var _sequence := 0
var _run_id := "%d-%d" % [int(Time.get_unix_time_from_system() * 1000000), OS.get_process_id()]


func configure(source: Dictionary, capabilities: Dictionary = {}, now: float = 0.0) -> void:
	_catalog = source.get("events", []).duplicate(true)
	_capabilities = capabilities.duplicate(true)
	_active.clear()
	_groups.clear()
	_pending.clear()
	_positions.clear()
	_cooldowns.clear()
	_used.clear()
	_last_variant.clear()
	_positions.clear()
	_global_cooldown = maxf(0.0, float(source.get("global_cooldown_seconds", 45.0)))
	_reaction_seconds = maxf(0.0, float(source.get("reaction_mark_seconds", 1.5)))
	_next_start = now + maxf(0.0, float(source.get("first_attempt_seconds", 45.0)))


func audit(residents: Array, context: Dictionary, now: float = 0.0) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	var observed := _with_usage(context)
	for definition in _catalog:
		var assessment := Rules.assess(definition, residents, observed, _capabilities)
		if assessment.status == "eligible" and now < float(_cooldowns.get(definition.id, 0.0)):
			assessment.status = "blocked"
			assessment.reason = "cooldown"
		results.append(assessment)
	return results


func choose_variant(definition: Dictionary, lead_id: String, roll: float) -> Dictionary:
	var pool: Array = Variants.candidates(definition.get("performance", {}))
	var allowed := {}
	for variant in definition.get("performance", {}).get("variants", []):
		if variant is Dictionary and variant.has("lead"):
			allowed[String(variant.id)] = String(variant.lead)
	pool = pool.filter(func(candidate: Dictionary) -> bool:
		return String(allowed.get(candidate.id, lead_id)) == lead_id)
	return Variants.pick(pool, String(_last_variant.get(definition.id, "")), roll)


func staged_definition(definition: Dictionary, variant_id: String) -> Dictionary:
	var staged: Dictionary = definition.duplicate(true)
	if variant_id == Variants.BASE:
		return staged
	for candidate: Dictionary in Variants.candidates(definition.get("performance", {})):
		if candidate.id == variant_id:
			staged.performance.steps = candidate.steps.duplicate(true)
			for step: Dictionary in staged.performance.steps:
				if step.get("do") != "walk_to" or step.get("who") == "creature":
					continue
				if staged.has("stage"):
					step.timeout = maxf(float(step.get("timeout", 0)), 60.0)
				elif step.get("target") == "away":
					step.timeout = maxf(float(step.get("timeout", 0)), 6.0)
			return staged
	return {}


func used_today(id: String, date: String) -> bool:
	return _used.has("%s:date:%s" % [id, date])


func on_cooldown(id: String, now: float) -> bool:
	return now < float(_cooldowns.get(id, 0.0))


func waiting_for_slot(now: float) -> bool:
	return not _active.is_empty() or now < _next_start


func start(id: String, residents: Array, context: Dictionary, now: float, observed: bool = true,
		variant_id: String = Variants.BASE) -> Dictionary:
	if waiting_for_slot(now):
		return {"status": "blocked", "id": id, "reason": "active_or_global_cooldown"}
	for definition in _catalog:
		if definition.id != id:
			continue
		var staged := staged_definition(definition, variant_id)
		if staged.is_empty():
			return {"status": "blocked", "id": id, "reason": "unknown_variant"}
		var plan := Rules.assess(staged, residents, _with_usage(context), _capabilities)
		if plan.status != "eligible":
			return plan
		if on_cooldown(id, now):
			return {"status": "blocked", "id": id, "reason": "cooldown"}
		_sequence += 1
		_positions.clear()
		for binding in plan.bindings.values():
			_positions[binding.id] = binding.position
		_groups.clear()
		_pending.clear()
		for command in plan.steps:
			if not command.get("with_previous", false) or _groups.is_empty():
				_groups.append([])
			_groups[-1].append(command)
		_active = {"event_id": "world-event:%s:%d" % [_run_id, _sequence], "id": id,
			"variant_id": variant_id,
			"title": definition.title, "source": "virtual_life", "source_ref": plan.source_ref,
			"definition": staged, "resident_ids": plan.resident_ids, "bindings": plan.bindings.duplicate(true),
			"skipped_steps": plan.skipped_steps, "phase": "preview", "elapsed": 0.0,
			"phase_elapsed": 0.0, "group": -1, "observed": observed,
			"canon_scope": definition.get("canon_scope", "inspired"),
			"staging": definition.get("staging", "game_reconstruction")}
		_cooldowns[id] = now + float(definition.cooldown_seconds)
		_last_variant[id] = variant_id
		for key in Rules.usage_keys(definition, context):
			var prefix: String = key.substr(0, key.find(":", key.find(":") + 1) + 1)
			for previous in _used.keys():
				if previous.begins_with(prefix):
					_used.erase(previous)
			_used[key] = true
		return {"status": "started", "event": snapshot(), "commands": []}
	return {"status": "blocked", "id": id, "reason": "unknown_event"}


func advance(delta: float, residents: Array, context: Dictionary, now: float, acks: Dictionary = {}, observed: bool = true) -> Dictionary:
	if _active.is_empty():
		return {}
	if delta < 0.0 or not is_finite(delta):
		return {"status": "blocked", "reason": "invalid_delta"}
	# Cap consumption applies at start, not against the scene's own continuation.
	var continuation := context.duplicate(true)
	# Fair selection applies only at admission. Revalidate the same cast against
	# current ownership and conditions rather than swapping in newly free actors.
	continuation.event_bound_roles = {}
	for role in ["lead", "witness"]:
		if _active.bindings.has(role):
			continuation.event_bound_roles[role] = _active.bindings[role].id
	var usage: Dictionary = continuation.get("used", {}).duplicate()
	for key in Rules.usage_keys(_active.definition, context):
		usage.erase(key)
	continuation.used = usage
	# Start distance/place gates must not cancel movement that this same event
	# requested. Current ownership, AI, sleep and other world conditions still gate
	# every tick; only the initial placement/motion facts are held for eligibility.
	var staging := residents.duplicate(true)
	for resident in staging:
		if _active.resident_ids.has(resident.id) and (not resident.get("position") is Vector2 or not resident.position.is_finite()):
			return cancel(now, "invalid_participant_position")
		_positions[resident.id] = resident.get("position", Vector2.INF)
		for binding in _active.bindings.values():
			if binding.id == resident.id:
				for field in ["position", "zone", "stationary", "motion_octant"]:
					if binding.has(field):
						resident[field] = binding[field]
	for role in continuation.get("roles", {}).values():
		if role is Dictionary and role.has("id") and role.has("position"):
			_positions[role.id] = role.position
	var plan := Rules.assess(_active.definition, staging, continuation, _capabilities)
	if plan.status != "eligible" or plan.get("resident_ids", []) != _active.resident_ids:
		return cancel(now, "condition_changed:" + String(plan.reason))
	for role in _active.bindings:
		if not plan.bindings.has(role) or plan.bindings[role].id != _active.bindings[role].id:
			return cancel(now, "role_changed:" + String(role))
		if role == "stage" and plan.bindings[role].position != _active.bindings[role].position:
			return cancel(now, "stage_changed")
	_active.observed = bool(_active.observed) and observed
	_active.elapsed = float(_active.elapsed) + delta
	_active.phase_elapsed = float(_active.phase_elapsed) + delta
	if _active.phase == "preview":
		if float(_active.phase_elapsed) < PREVIEW_SECONDS:
			return {"status": "running", "event": snapshot(), "commands": []}
		return _enter_group(0)
	if _active.phase == "reaction":
		if float(_active.phase_elapsed) >= _reaction_seconds:
			var event := snapshot()
			event.phase = "completed"
			_reset(now)
			return {"status": "completed", "event": event, "commands": []}
		return {"status": "running", "event": snapshot(), "commands": []}
	var all_done := true
	for pending in _pending:
		if not pending.acknowledged and float(_active.phase_elapsed) > float(pending.timeout_seconds):
			return cancel(now, "step_timeout:" + String(pending.token))
		var ack: Variant = acks.get(pending.token)
		if ack == "failed":
			return cancel(now, "step_failed:" + String(pending.token))
		var walks: bool = pending.command.do == "walk_to"
		var requires_arrival: bool = walks and (_active.definition.get("require_arrival_ack", false) \
			or pending.command.get("return_origin", false))
		if (ack == "done" and not requires_arrival) or (walks and ack == "arrived"):
			pending.acknowledged = true
		if not pending.acknowledged or float(_active.phase_elapsed) < float(pending.minimum_seconds):
			all_done = false
			if float(_active.phase_elapsed) > float(pending.timeout_seconds):
				return cancel(now, "step_timeout:" + String(pending.token))
	if not all_done:
		return {"status": "running", "event": snapshot(), "commands": []}
	if int(_active.group) + 1 < _groups.size():
		return _enter_group(int(_active.group) + 1)
	_active.phase = "reaction"
	_active.phase_elapsed = 0.0
	_active.commands = []
	_pending.clear()
	return {"status": "running", "event": snapshot(), "commands": []}


# The scene adapter supplies its measured safe route budget once at submission.
# This is not an arrival acknowledgement; missing/failed/late acks still cancel.
func accept_started_commands(results: Array) -> void:
	for result in results:
		if not result is Dictionary or result.get("status") != "started":
			continue
		var timeout: Variant = result.get("timeout_seconds")
		if not (timeout is int or timeout is float) or not is_finite(float(timeout)) or float(timeout) <= 0.0:
			continue
		for pending in _pending:
			if pending.token == result.get("token") and pending.command.do == "walk_to" \
					and not pending.get("started", false) and not pending.acknowledged:
				pending.started = true
				pending.timeout_seconds = maxf(float(pending.timeout_seconds), float(timeout))


func cancel(now: float, reason: String = "interrupted") -> Dictionary:
	if _active.is_empty():
		return {}
	var event := snapshot()
	event.phase = "cancelled"
	var tokens: Array = []
	for pending in _pending:
		tokens.append(pending.token)
	_reset(now)
	return {"status": "cancelled", "reason": reason, "event": event, "cancel_tokens": tokens, "commands": []}


func participant_ids() -> Array:
	var ids: Array = _active.get("resident_ids", [])
	return ids.duplicate()


func snapshot() -> Dictionary:
	return _active.duplicate(true)


func save_snapshot(now: float) -> Dictionary:
	var remaining := {}
	for id in _cooldowns:
		remaining[id] = maxf(0.0, float(_cooldowns[id]) - now)
	return {"cooldowns": remaining, "used": _used.duplicate(), "last_variant": _last_variant.duplicate(),
		"start_remaining": maxf(0.0, _next_start - now)}


# No action or unacknowledged command survives restart; no offline completion.
func load_snapshot(value: Variant, now: float) -> void:
	_active.clear()
	_groups.clear()
	_pending.clear()
	_positions.clear()
	_cooldowns.clear()
	_used.clear()
	if not value is Dictionary:
		return
	var cooldowns: Variant = value.get("cooldowns", {})
	var used: Variant = value.get("used", {})
	var saved_variants: Variant = value.get("last_variant", {})
	for event in _catalog:
		if saved_variants is Dictionary and saved_variants.get(event.id) is String:
			for candidate: Dictionary in Variants.candidates(event.get("performance", {})):
				if candidate.id == saved_variants[event.id]:
					_last_variant[event.id] = candidate.id
					break
		var delay: Variant = cooldowns.get(event.id, 0.0) if cooldowns is Dictionary else 0.0
		if (delay is int or delay is float) and is_finite(float(delay)):
			_cooldowns[event.id] = now + clampf(float(delay), 0.0, float(event.cooldown_seconds))
		if used is Dictionary:
			for key in used:
				if _used.size() >= _catalog.size() * 3:
					break
				if key is String and key.length() <= 100 and used[key] == true:
					for prefix in [event.id + ":game:", event.id + ":date:", event.id + ":rain:"]:
						if key.begins_with(prefix):
							_used[key] = true
	var delay: Variant = value.get("start_remaining", 0.0)
	if (delay is int or delay is float) and is_finite(float(delay)):
		_next_start = now + clampf(float(delay), 0.0, _global_cooldown)


func _enter_group(index: int) -> Dictionary:
	_active.phase = "action"
	_active.phase_elapsed = 0.0
	_active.group = index
	_pending.clear()
	var commands: Array = []
	var concurrent_destinations := {}
	for template: Dictionary in _groups[index]:
		if template.get("do", "") == "walk_to" and template.get("target", "") == "stage" \
				and template.get("target_position") is Vector2:
			var offset: Array = template.get("offset", [0, 0])
			if offset.size() == 2:
				for actor_id in template.actor_ids:
					concurrent_destinations[actor_id] = template.target_position + Vector2(float(offset[0]), float(offset[1]))
	for template in _groups[index]:
		var command: Dictionary = template.duplicate(true)
		if command.has("target_id"):
			command.target_position = concurrent_destinations.get(command.target_id,
				_positions.get(command.target_id, command.target_position))
		command.token = "%s:%d" % [_active.event_id, int(template.source_index)]
		var seconds := EventPerformance.step_seconds(command)
		var walking: bool = command.do == "walk_to"
		_pending.append({"token": command.token, "command": command, "acknowledged": false,
			"minimum_seconds": 0.0 if walking else seconds,
			"timeout_seconds": seconds if walking else seconds + ACK_GRACE_SECONDS})
		commands.append(command)
	_active.commands = commands.duplicate(true)
	return {"status": "running", "event": snapshot(), "commands": commands}


func _reset(now: float) -> void:
	_active.clear()
	_groups.clear()
	_pending.clear()
	_next_start = now + _global_cooldown


func _with_usage(context: Dictionary) -> Dictionary:
	var combined := context.duplicate(true)
	var usage: Dictionary = combined.get("used", {}).duplicate()
	usage.merge(_used, true)
	combined.used = usage
	return combined



