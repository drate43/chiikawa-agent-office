extends RefCounted

# Scene-owned visual/path leases. Caller suspends participant life movement and
# synchronizes reached positions back into life state. No economy or save writes.
const Geometry := preload("res://scripts/frame_geometry.gd")
const Stages := preload("res://scripts/idle_game/idle_event_stages.gd")
const AgentArt := preload("res://scripts/agent_art.gd")
const ActorPoses := preload("res://scripts/rules/actor_pose_rules.gd")
const TICKET_CAST := ["chiikawa", "hachiware", "usagi", "rakko"]
const RAKKO_TICKET_SHEET := {"path": "res://assets/candidates/rakko_hunt_context_v1/hunt_S_0.png",
	"columns": 1, "cell_size": 128, "fps": 1, "scale": 0.993164, "foot_pivot": [64, 114]}
const TICKET_FORK_COLORS := {"chiikawa": Color("#e8a6bc"), "hachiware": Color("#86b6db")}
const BASE_STEPS := ["face", "say", "clip", "wait", "hop", "shake"]
const WALK_TIMEOUT_MARGIN_SECONDS := 0.5

var _actors := {}
var _graph: AStar2D
var _route_guard := Callable()
var _step_guard := Callable()
var _path_planner := Callable()
var _prop_parent: Node2D
var _held := {}
var _props := {}
var _jobs := {}
var _acks := {}
var _seen := {}
var _event_id := ""


func configure(actor_nodes: Dictionary, path_graph: AStar2D = null,
		route_guard: Callable = Callable(), prop_parent: Node2D = null,
		step_guard: Callable = Callable(), path_planner: Callable = Callable()) -> void:
	clear()
	_actors = actor_nodes.duplicate()
	_graph = path_graph
	_route_guard = route_guard
	_step_guard = step_guard
	_path_planner = path_planner
	_prop_parent = prop_parent


func capabilities() -> Dictionary:
	var steps := BASE_STEPS.duplicate()
	if _graph != null and _route_guard.is_valid():
		steps.append("walk_to")
	if is_instance_valid(_prop_parent):
		steps.append_array(["appear", "vanish"])
	return {"actor_ids": _actors.keys(), "steps": steps}


func spawned_actor(id: String) -> Node2D:
	return _props.get(id) if is_instance_valid(_props.get(id)) else null


# Failures are explicit unsupported results and produce a failed ack, never done.
# Re-submitting a token does not replay or overwrite its in-flight command.
func submit(commands: Array, event: Dictionary) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	var id := String(event.get("event_id", ""))
	if id.is_empty():
		return [{"status": "unsupported", "reason": "event_id_missing"}]
	if _event_id != id:
		clear()
		_event_id = id
	for command in commands:
		if not command is Dictionary or not command.get("token") is String:
			results.append({"status": "unsupported", "reason": "command_token_missing"})
			continue
		var token: String = command.token
		if not token.begins_with(id + ":"):
			results.append({"status": "unsupported", "token": token, "reason": "event_token_mismatch"})
			continue
		if _seen.has(token):
			results.append({"status": "duplicate", "token": token})
			continue
		_seen[token] = true
		var reason := _begin(command, event)
		if not reason.is_empty():
			_acks[token] = "failed"
			results.append({"status": "unsupported", "token": token, "reason": reason})
		else:
			var started := {"status": "started", "token": token}
			if command.do == "walk_to":
				started.timeout_seconds = float(_jobs[token].seconds)
			results.append(started)
	# A concurrently submitted walking group can yield to its longest real route.
	# Fix this budget once at submission; never renew older jobs or blocked ticks.
	var walking_group_seconds := 0.0
	for result in results:
		if result.get("status") == "started" and result.has("timeout_seconds"):
			walking_group_seconds = maxf(walking_group_seconds, float(result.timeout_seconds))
	for result in results:
		if result.get("status") == "started" and result.has("timeout_seconds"):
			_jobs[result.token].seconds = walking_group_seconds
			result.timeout_seconds = walking_group_seconds
	return results


func tick(delta: float) -> Dictionary:
	if not is_finite(delta) or delta <= 0.0:
		return {}
	for token in _jobs.keys():
		var job: Dictionary = _jobs[token]
		job.elapsed = float(job.elapsed) + delta
		var complete := true
		var failed := false
		for id in job.ids:
			var actor: Node2D = _node(id)
			if not is_instance_valid(actor) or not actor.is_inside_tree() or not actor.is_visible_in_tree():
				failed = true
				break
			var sprite := _sprite(id)
			if job.kind == "walk_to" and float(job.elapsed) > float(job.seconds):
				failed = true
				break
			match String(job.kind):
				"walk_to":
					var points: PackedVector2Array = job.paths[id]
					# An arrived participant still needs ownership validation while peers wait.
					var guarded_points := points if not points.is_empty() else PackedVector2Array([actor.position])
					if not bool(_route_guard.call(String(id), guarded_points)):
						failed = true
						break
					var budget: float = float(job.speed) * delta
					while not points.is_empty() and budget > 0.0:
						var distance: float = actor.position.distance_to(points[0])
						var direction: Vector2 = points[0] - actor.position
						var next_position := actor.position.move_toward(points[0], budget)
						# Scene-owned dynamic occupancy, checked before every real segment.
						# Waiting consumes elapsed time; neither deadline nor waypoint resets.
						if next_position != actor.position and _step_guard.is_valid() \
								and not bool(_step_guard.call(String(id), actor.position, next_position)):
							points = _planned_path(String(id), actor.position, points)
							break
						if distance <= budget:
							actor.position = points[0]
							points.remove_at(0)
							budget -= distance
						else:
							actor.position = next_position
							budget = 0.0
						_set_facing(sprite, direction, true)
					job.paths[id] = points
					complete = complete and points.is_empty()
				"clip":
					if not is_instance_valid(sprite) or not sprite.is_visible_in_tree():
						failed = true
						break
					var count := sprite.sprite_frames.get_frame_count(sprite.animation)
					if count < 1:
						failed = true
						break
					var fps := sprite.sprite_frames.get_animation_speed(sprite.animation)
					sprite.frame = int(float(job.elapsed) * fps) % count
				"hop":
					if not is_instance_valid(sprite):
						failed = true
						break
					var base: Vector2 = job.bases[id]
					sprite.position = base + Vector2(0, -12.0 * absf(sin(minf(float(job.elapsed), float(job.seconds)) / 0.45 * PI)))
				"shake":
					if not is_instance_valid(sprite):
						failed = true
						break
					sprite.rotation = float(job.bases[id]) + sin(float(job.elapsed) * 40.0) * 0.06
				"say":
					var label: Label = _held[id].label
					if not is_instance_valid(label) or not label.is_visible_in_tree() or label.text != job.text:
						failed = true
				"appear", "vanish":
					actor.modulate.a = minf(1.0, float(job.elapsed) / float(job.seconds)) if job.kind == "appear" else maxf(0.0, 1.0 - float(job.elapsed) / float(job.seconds))
				"face", "wait":
					if not is_instance_valid(sprite) or not sprite.is_visible_in_tree():
						failed = true
					elif job.ticket_poses.has(id):
						_tick_ticket_pose(sprite, job.ticket_poses[id], float(job.elapsed))
		if not failed and job.kind != "walk_to":
			complete = float(job.elapsed) >= float(job.seconds)
		if failed:
			_acks[token] = "failed"
			_jobs.erase(token)
		elif complete:
			_finish(job, token)
			_acks[token] = "arrived" if job.kind == "walk_to" else "done"
			_jobs.erase(token)
	var result := _acks.duplicate()
	_acks.clear()
	return result


func clear() -> void:
	_jobs.clear()
	_acks.clear()
	_seen.clear()
	for held in _held.values():
		if is_instance_valid(held.overlay):
			held.overlay.free()
		if is_instance_valid(held.ticket_prop):
			held.ticket_prop.free()
		if is_instance_valid(held.label):
			held.label.free()
		if is_instance_valid(held.sprite):
			held.sprite.transform = held.transform
			held.sprite.visible = bool(held.visible)
			held.sprite.flip_h = bool(held.flip_h)
			if held.sprite.sprite_frames != null and held.sprite.sprite_frames.has_animation(held.animation):
				held.sprite.animation = held.animation
				held.sprite.set_frame_and_progress(int(held.frame), float(held.progress))
				if held.playing:
					held.sprite.play()
				else:
					held.sprite.pause()
	_held.clear()
	for prop in _props.values():
		if is_instance_valid(prop):
			prop.free()
	_props.clear()
	_event_id = ""


func _begin(command: Dictionary, event: Dictionary) -> String:
	var kind := String(command.get("do", ""))
	if not capabilities().steps.has(kind):
		return "unsupported_step:" + kind
	var ids: Variant = command.get("actor_ids")
	if not ids is Array or ids.is_empty():
		return "actor_ids_missing"
	if kind == "appear":
		if command.get("who") != "creature" or ids.size() != 1:
			return "appear_requires_creature"
		if _props.has(ids[0]):
			return "prop_already_owned"
		var prop := _sheet(event.get("definition", {}).get("creature", {}).get("sheet", {}))
		if prop == null:
			return "prop_sheet_unavailable"
		var root := Node2D.new()
		root.name = "IdleWorldEventProp"
		root.add_child(prop)
		_prop_parent.add_child(root)
		root.position = command.get("target_position", Vector2.ZERO)
		root.position += _offset(command)
		root.modulate.a = 0.0
		_props[ids[0]] = root
	var paths := {}
	var bases := {}
	var ticket_poses := {}
	for id in ids:
		var actor := _node(id)
		if not is_instance_valid(actor) or not actor.is_inside_tree():
			return "actor_unavailable:" + String(id)
		if kind not in ["appear", "vanish"] and not actor.is_visible_in_tree():
			return "actor_hidden:" + String(id)
		_hold(String(id), actor)
		var sprite := _sprite(id)
		match kind:
			"clip":
				var visual: Variant = command.get("visual")
				if not visual is Dictionary:
					return "visual_missing"
				var overlay := _clip(actor, visual)
				if overlay == null:
					return "clip_unavailable:" + String(id)
				if is_instance_valid(_held[id].overlay):
					_held[id].overlay.free()
				actor.add_child(overlay)
				_held[id].overlay = overlay
				if is_instance_valid(_held[id].sprite):
					_held[id].sprite.visible = false
			"face":
				if not command.get("target_position") is Vector2:
					return "facing_unavailable:" + String(id)
				var direction: Vector2 = command.target_position - actor.position
				var clip_overlay: bool = is_instance_valid(sprite) and _held[id].overlay == sprite
				if not _set_facing(sprite, direction) and not clip_overlay:
					return "facing_unavailable:" + String(id)
				if clip_overlay and absf(direction.x) > 0.01:
					sprite.flip_h = direction.x < 0.0
			"say":
				if not command.get("text") is String or command.text.is_empty():
					return "say_text_missing"
				if not is_instance_valid(_held[id].label):
					var label := Label.new()
					label.position = Vector2(-120, -153)
					label.size = Vector2(240, 26)
					label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
					label.add_theme_font_size_override("font_size", 15)
					label.add_theme_color_override("font_color", Color("#45383e"))
					label.add_theme_color_override("font_outline_color", Color("#fff8e9"))
					label.add_theme_constant_override("outline_size", 3)
					label.z_index = 20
					actor.add_child(label)
					_held[id].label = label
				_held[id].label.text = command.text
				_held[id].label.show()
			"walk_to":
				var target: Variant = command.get("target_position")
				if command.get("target") == "away":
					var reference: Vector2 = event.get("bindings", {}).get("lead", {}).get("position", actor.position - Vector2.RIGHT)
					if event.get("bindings", {}).get("lead", {}).get("id") == id and not command.has("aside"):
						var witness: Dictionary = event.get("bindings", {}).get("witness", {})
						var witness_actor := _node(String(witness.get("id", "")))
						if is_instance_valid(witness_actor):
							reference = witness_actor.position
						elif witness.get("position") is Vector2:
							reference = witness.position
					if command.has("aside"):
						reference = event.get("bindings", {}).get(String(command.aside), {}).get("position", reference)
					var direction: Vector2 = (actor.position - reference).normalized()
					if direction.is_zero_approx():
						direction = Vector2.RIGHT
					if command.has("aside"):
						direction = direction.rotated(PI / 2.0)
					target = actor.position + direction * float(command.get("distance", 0.0))
				if not target is Vector2 or not target.is_finite():
					return "walk_target_missing"
				if command.has("fraction"):
					target = actor.position.lerp(target, clampf(float(command.fraction), 0.0, 1.0))
				var destination: Vector2 = target + _offset(command)
				var stage: Dictionary = event.get("bindings", {}).get("stage", {})
				var stage_endpoint: bool = command.get("target", "") == "stage" \
					and stage.get("position") is Vector2 and stage.position == command.get("target_position") \
					and stage.get("id") == command.get("target_id")
				var returning: bool = command.get("return_origin", false)
				if returning:
					var role: String = command.get("who", "")
					var bindings: Dictionary = event.get("bindings", {})
					var origin: Dictionary = bindings.get(role + "_origin", {})
					if origin.get("id") != command.get("target_id") or origin.get("position") != destination \
							or bindings.get(role, {}).get("id") != id:
						return "return_origin_mismatch:" + String(id)
				var endpoint_tolerance := 80.0 if not returning and command.get("target", "") in ["lead", "witness", "worker", "staff", "away"] \
					else Stages.OFFSET_SNAP_DISTANCE if stage_endpoint or returning else 1.0
				var local_exit: bool = command.get("target", "") == "away" \
					and actor.position.distance_to(destination) <= 80.0
				var local_stage_adjustment: bool = stage_endpoint \
					and actor.position.distance_to(stage.position) <= 80.0 \
					and destination.distance_to(stage.position) <= 80.0 \
					and actor.position.distance_to(destination) <= Stages.OFFSET_SNAP_DISTANCE
				var points := PackedVector2Array([destination]) if (_props.has(id) \
					and actor.position.distance_to(destination) <= 180.0 or local_exit or local_stage_adjustment) and destination.is_finite() \
					and _route_guard.is_valid() and bool(_route_guard.call(String(id), PackedVector2Array([destination]))) \
					else _path(String(id), actor.position, destination,
					endpoint_tolerance, returning)
				if points.is_empty() and command.get("target") == "away" and not _props.has(id) and _graph != null:
					var origin_node := _graph.get_closest_point(actor.position)
					var best_distance := INF
					for neighbor in _graph.get_point_connections(origin_node):
						var waypoint := _graph.get_point_position(neighbor)
						if waypoint.distance_to(actor.position) < 24.0 or waypoint.distance_to(actor.position) > actor.position.distance_to(destination) + 24.0:
							continue
						var distance := waypoint.distance_squared_to(destination)
						if distance >= best_distance:
							continue
						var route := _path(String(id), actor.position, waypoint)
						if not route.is_empty():
							best_distance = distance
							points = route
				if points.is_empty():
					return "safe_graph_route_unavailable:" + String(id)
				points = _planned_path(String(id), actor.position, points)
				if not _props.has(id) and not _set_facing(sprite, points[0] - actor.position, true):
					if is_instance_valid(_held[id].overlay):
						_held[id].overlay.free()
						_held[id].overlay = null
						sprite = _held[id].sprite
						if is_instance_valid(sprite):
							sprite.show()
					if not _set_facing(sprite, points[0] - actor.position, true):
						return "walk_animation_unavailable:" + String(id)
				paths[id] = points
			"hop", "shake", "wait":
				if kind == "wait" and command.get("ticket_pose") == "toy_reaction" \
						and event.get("id") in ["X25", "X26"] and command.get("who") == "lead" and id in TICKET_CAST:
					var pose := _begin_ticket_pose(id, actor)
					if not pose.is_empty():
						ticket_poses[id] = pose
						sprite = _sprite(id)
				if kind != "wait":
					sprite = _effect_sprite(String(id))
				if not is_instance_valid(sprite) or not sprite.is_visible_in_tree():
					return "visible_sprite_missing:" + String(id)
				bases[id] = sprite.position if kind == "hop" else sprite.rotation
			"vanish":
				if not _props.has(id):
					return "vanish_requires_owned_prop"
	var seconds := float(command.get("seconds", 0.0))
	if kind == "hop":
		seconds = 0.45 * maxi(1, int(command.get("count", 1)))
	elif kind == "walk_to":
		seconds = float(command.get("timeout", 0.0))
	if not is_finite(seconds) or seconds < 0.0 or (seconds == 0.0 and kind != "face"):
		return "invalid_duration"
	var speed := 82.0 * clampf(float(command.get("speed_scale", 1.0)), 0.1, 2.0)
	if kind == "walk_to":
		for id in ids:
			if _props.has(id):
				speed = maxf(speed, _node(id).position.distance_to(paths[id][-1]) / maxf(0.1, seconds - 0.1))
				if speed > 240.0:
					return "creature_motion_speed_unsupported"
			else:
				var previous: Vector2 = _node(id).position
				var distance := 0.0
				for point: Vector2 in paths[id]:
					distance += previous.distance_to(point)
					previous = point
				seconds = maxf(seconds, distance / speed + WALK_TIMEOUT_MARGIN_SECONDS)
	_jobs[command.token] = {"kind": kind, "ids": ids.duplicate(), "elapsed": 0.0,
		"seconds": seconds, "bases": bases, "paths": paths, "text": command.get("text", ""),
		"speed": speed, "ticket_poses": ticket_poses}
	return ""


func _planned_path(id: String, from: Vector2, remaining: PackedVector2Array) -> PackedVector2Array:
	if not _path_planner.is_valid() or remaining.is_empty():
		return remaining
	# The scene validates detours. The adapter preserves the real final destination
	# and never lets a callback mutate the pending path or extend a running deadline.
	var planned: Variant = _path_planner.call(id, from, remaining.duplicate())
	if not planned is PackedVector2Array or planned.is_empty() or planned[-1] != remaining[-1]:
		return remaining
	for point: Vector2 in planned:
		if not point.is_finite():
			return remaining
	if not bool(_route_guard.call(id, planned)):
		return remaining
	return planned


func _finish(job: Dictionary, token: String) -> void:
	for id in job.ids:
		var sprite := _sprite(id)
		if job.ticket_poses.has(id):
			_held[id].overlay.free()
			_held[id].overlay = null
			if is_instance_valid(_held[id].ticket_prop):
				_held[id].ticket_prop.free()
				_held[id].ticket_prop = null
			_held[id].sprite.show()
		elif job.kind == "hop" and is_instance_valid(sprite):
			sprite.position = job.bases[id]
		elif job.kind == "shake" and is_instance_valid(sprite):
			sprite.rotation = float(job.bases[id])
		elif job.kind == "say" and is_instance_valid(_held[id].label):
			var still_speaking := false
			for other_token in _jobs:
				if other_token == token:
					continue
				var other: Dictionary = _jobs[other_token]
				if other.kind == "say" and other.ids.has(id) and other.text == job.text:
					still_speaking = true
					break
			if not still_speaking:
				_held[id].label.hide()
		elif job.kind == "vanish" and is_instance_valid(_node(id)):
			_node(id).hide()


func _node(id: String) -> Node2D:
	return _props.get(id, _actors.get(id))


func _sprite(id: String) -> AnimatedSprite2D:
	if _held.has(id) and is_instance_valid(_held[id].overlay):
		return _held[id].overlay
	var actor := _node(id)
	if _props.has(id) and is_instance_valid(actor) and actor.get_child_count() > 0:
		return actor.get_child(0) as AnimatedSprite2D
	return actor.get("sprite") as AnimatedSprite2D if is_instance_valid(actor) else null


func _hold(id: String, actor: Node2D) -> void:
	if _held.has(id):
		return
	var sprite := _sprite(id)
	_held[id] = {"actor": actor, "sprite": sprite, "overlay": null, "label": null, "ticket_prop": null,
		"visible": sprite.visible if sprite != null else false,
		"transform": sprite.transform if sprite != null else Transform2D.IDENTITY,
		"flip_h": sprite.flip_h if sprite != null else false,
		"animation": sprite.animation if sprite != null else "",
		"frame": sprite.frame if sprite != null else 0,
		"progress": sprite.frame_progress if sprite != null else 0.0,
		"playing": sprite.is_playing() if sprite != null else false}


func _effect_sprite(id: String) -> AnimatedSprite2D:
	if is_instance_valid(_held[id].overlay):
		return _held[id].overlay
	var original := _sprite(id)
	if original == null or original.sprite_frames == null:
		return null
	var overlay := AnimatedSprite2D.new()
	overlay.name = "IdleWorldEventVisual"
	overlay.sprite_frames = original.sprite_frames
	overlay.animation = original.animation
	overlay.transform = original.transform
	overlay.flip_h = original.flip_h
	overlay.set_frame_and_progress(original.frame, original.frame_progress)
	_node(id).add_child(overlay)
	_held[id].overlay = overlay
	original.hide()
	return overlay


func _set_facing(sprite: AnimatedSprite2D, direction: Vector2, walking: bool = false) -> bool:
	if sprite == null or sprite.sprite_frames == null:
		return false
	var facing := "E" if absf(direction.x) > absf(direction.y) else "N" if direction.y < 0 else "S"
	if facing == "E" and direction.x < 0:
		facing = "W"
	var name := ("walk_" if walking else "idle_") + facing
	if not sprite.sprite_frames.has_animation(name) or sprite.sprite_frames.get_frame_count(name) == 0:
		return false
	sprite.play(name)
	return true


func _path(id: String, from: Vector2, to: Vector2, endpoint_tolerance: float = 1.0,
		exact_endpoint: bool = false) -> PackedVector2Array:
	if _graph == null or _graph.get_point_count() == 0:
		return PackedVector2Array()
	var start := _graph.get_closest_point(from)
	var end := _graph.get_closest_point(to)
	if _graph.get_point_position(start).distance_to(from) > endpoint_tolerance \
			or _graph.get_point_position(end).distance_to(to) > endpoint_tolerance:
		return PackedVector2Array()
	var points := _graph.get_point_path(start, end)
	if points.is_empty():
		return PackedVector2Array()
	if (exact_endpoint and points[-1] != to) or (endpoint_tolerance > 1.0 and points[-1].distance_to(to) > 1.0):
		points.append(to)
	if points[0].distance_to(from) <= 1.0 and points.size() > 1:
		points.remove_at(0)
	if not bool(_route_guard.call(id, points)):
		return PackedVector2Array()
	return points


func _offset(command: Dictionary) -> Vector2:
	var value: Variant = command.get("offset", [0, 0])
	return Vector2(float(value[0]), float(value[1])) if value is Array and value.size() == 2 else Vector2.ZERO


func _begin_ticket_pose(id: String, actor: Node2D) -> Dictionary:
	var creature := _node("creature")
	if not is_instance_valid(creature):
		return {}
	var side := ActorPoses.side_toward(creature.position.x - actor.position.x)
	var overlay := _sheet(RAKKO_TICKET_SHEET) if id == "rakko" else _clip(actor, {"variant": "hunting"}, "E")
	if overlay == null:
		return {}
	overlay.name = "IdleTicketPose"
	overlay.pause()
	overlay.flip_h = side < 0.0
	if is_instance_valid(_held[id].overlay):
		_held[id].overlay.free()
	actor.add_child(overlay)
	_held[id].overlay = overlay
	_held[id].sprite.hide()
	var pose := {"origin": overlay.position, "side": side, "fork": {}, "prop": null}
	if TICKET_FORK_COLORS.has(id):
		var prop := Node2D.new()
		prop.name = "IdleTicketProp"
		prop.z_index = 1
		prop.draw.connect(func() -> void: AgentArt.draw_weapon(prop, pose.fork))
		actor.add_child(prop)
		_held[id].ticket_prop = prop
		pose.prop = prop
		pose.color = TICKET_FORK_COLORS[id]
	elif id == "usagi":
		var prop := Node2D.new()
		prop.name = "IdleTicketProp"
		prop.z_index = 2
		prop.draw.connect(func() -> void: _draw_ticket_sparks(prop, pose))
		actor.add_child(prop)
		_held[id].ticket_prop = prop
		pose.spark = prop
	_tick_ticket_pose(overlay, pose, 0.0)
	return pose


func _tick_ticket_pose(overlay: AnimatedSprite2D, pose: Dictionary, elapsed: float) -> void:
	# One stylized beat at the anchor. The target only supplies the left/right facing.
	var phase := 0 if elapsed < 0.55 else 1 if elapsed < 1.05 else 2
	var side: float = pose.side
	var angle: float = [-0.12, 0.15, 0.0][phase] * side
	if pose.has("spark"):
		angle = [-0.09, -0.20, 0.0][phase] * side
	overlay.set_meta("ticket_phase", phase)
	overlay.frame = mini(1 if phase == 1 else 0, overlay.sprite_frames.get_frame_count(overlay.animation) - 1)
	overlay.rotation = angle
	overlay.position = Vector2(pose.origin).rotated(angle)
	if is_instance_valid(pose.prop):
		var prop: Node2D = pose.prop
		var direction: Vector2 = [Vector2(24, -31), Vector2(40, 3), Vector2(16, 20)][phase]
		# The two front hunting cels put the wrist beside the lower cheek.
		# Anchor the shaft there instead of extending its rear through the face.
		var hand: Vector2 = [Vector2(29, -29), Vector2(31, -22), Vector2(29, -29)][phase]
		var fork := ActorPoses.weapon_pose(ActorPoses.WEAPON_HAND + direction, 0.0, true, pose.color)
		fork.start = Vector2.ZERO
		fork.end -= ActorPoses.WEAPON_HAND
		for index in fork.fork.size():
			fork.fork[index] -= ActorPoses.WEAPON_HAND
		pose.fork = fork
		prop.position = Vector2(hand.x * side, hand.y)
		prop.scale.x = side
		prop.queue_redraw()
	if pose.has("spark"):
		# Ends on the existing two weapon-in-art frames, in the 128px source canvas.
		var ends := [Vector2(64, 96), Vector2(116, 83)] if phase == 1 else [Vector2(18, 81), Vector2(101, 104)]
		pose.ends = []
		for end: Vector2 in ends:
			var tip := (end - Geometry.FOOT_PIVOT) * overlay.scale
			tip.x *= side
			pose.ends.append(Vector2(0, Geometry.AGENT_GROUND_SINK).rotated(angle) + tip.rotated(angle))
		pose.phase = phase
		pose.elapsed = elapsed
		var spark_stage := "prepare" if elapsed < 0.20 else ["charge", "release", "recover"][phase] as String
		pose.spark.set_meta("ticket_stage", spark_stage)
		pose.spark.queue_redraw()


func _draw_ticket_sparks(canvas: Node2D, pose: Dictionary) -> void:
	if float(pose.get("elapsed", 0.0)) < 0.20 or pose.get("phase", 2) == 2:
		return
	for index: int in [0, 1]:
		var tip: Vector2 = pose.ends[index]
		if pose.phase == 0:
			var charge := clampf((float(pose.elapsed) - 0.20) / 0.35, 0.0, 1.0)
			canvas.draw_circle(tip, 3.0 + charge * 4.0, Color("#ffdf8b"), true, -1.0, true)
			canvas.draw_circle(tip, 2.0 + charge * 2.0, Color("#fff8cb"), true, -1.0, true)
			continue
		var progress := clampf((float(pose.elapsed) - 0.55) / 0.50, 0.0, 1.0)
		var outward: Vector2 = (tip - Vector2(pose.ends[1 - index])).normalized()
		var cross := outward.orthogonal()
		for ray: int in [-1, 0, 1]:
			var mote := tip + (outward * 26.0 + cross * 11.0 * ray) * progress
			var alpha := 1.0 - progress * 0.9
			canvas.draw_circle(mote, (4.5 if ray == 0 else 3.0) * (1.0 - progress * 0.55),
				Color(1.0, 0.79, 0.35, alpha), true, -1.0, true)


func _clip(actor: Node2D, visual: Dictionary, direction: String = "S") -> AnimatedSprite2D:
	if visual.has("sheet"):
		return _sheet(visual.sheet)
	var clips: Variant = actor.get("clips")
	var original: AnimatedSprite2D = actor.get("sprite")
	if clips == null or original == null or original.sprite_frames == null:
		return null
	var variant := String(visual.get("variant", ""))
	var animation := ""
	if not variant.is_empty():
		# animation_for() intentionally permits same-activity substitutes in normal
		# life. A scripted named event pose needs its exact variant instead.
		var by_variant: Variant = clips.get("by_variant")
		if by_variant is Dictionary:
			for entries in by_variant.values():
				for entry in entries:
					if entry.get("id", "") == variant and entry.get("required_props", []).is_empty():
						animation = String(entry.get("directions", {}).get(direction, ""))
	else:
		animation = String(clips.animation_for(String(visual.get("behavior", "")), direction))
	if not original.sprite_frames.has_animation(animation) or original.sprite_frames.get_frame_count(animation) == 0:
		return null
	var overlay := AnimatedSprite2D.new()
	overlay.sprite_frames = original.sprite_frames
	overlay.animation = animation
	var frame := original.sprite_frames.get_frame_texture(animation, 0)
	var factor := float(actor.get("standing_scale"))
	if clips.display_scales.has(animation):
		factor = float(clips.display_scales[animation])
	elif clips.body_heights.has(animation):
		factor = Geometry.TARGET_BODY_HEIGHT / float(clips.body_heights[animation])
	var pivot := Geometry.RUNTIME_FOOT_PIVOT if frame.get_size() == Vector2(Geometry.RUNTIME_FRAME_SIZE, Geometry.RUNTIME_FRAME_SIZE) else Geometry.FOOT_PIVOT
	overlay.scale = Vector2.ONE * factor
	overlay.position = (frame.get_size() * 0.5 - pivot) * factor + Vector2(0, Geometry.AGENT_GROUND_SINK)
	return overlay


func _sheet(sheet: Variant) -> AnimatedSprite2D:
	if not sheet is Dictionary or not sheet.get("path") is String:
		return null
	var texture: Texture2D = null
	if ResourceLoader.exists(sheet.path):
		texture = load(sheet.path) as Texture2D
	elif FileAccess.file_exists(sheet.path):
		var image := Image.load_from_file(ProjectSettings.globalize_path(sheet.path))
		if image != null and not image.is_empty():
			texture = ImageTexture.create_from_image(image)
	if texture == null:
		return null
	var cell: Variant = sheet.get("cell_size", 0)
	var size := Vector2(float(cell[0]), float(cell[1])) if cell is Array and cell.size() == 2 else Vector2.ONE * float(cell) if cell is int or cell is float else Vector2.ZERO
	var columns := int(sheet.get("columns", 0))
	var fps := float(sheet.get("fps", 0.0))
	var factor := float(sheet.get("scale", 1.0))
	var pivot: Variant = sheet.get("foot_pivot", [])
	if not size.is_finite() or size.x <= 0 or size.y <= 0 or columns <= 0 or texture.get_size() != Vector2(size.x * columns, size.y) \
			or not is_finite(fps) or fps <= 0 or not is_finite(factor) or factor <= 0 or not pivot is Array or pivot.size() != 2:
		return null
	var frames := SpriteFrames.new()
	frames.set_animation_speed("default", fps)
	for index in range(columns):
		var frame := AtlasTexture.new()
		frame.atlas = texture
		frame.region = Rect2(Vector2(index * size.x, 0), size)
		frames.add_frame("default", frame)
	var overlay := AnimatedSprite2D.new()
	overlay.name = "IdleWorldEventVisual"
	overlay.sprite_frames = frames
	overlay.scale = Vector2.ONE * factor
	overlay.position = (size * 0.5 - Vector2(float(pivot[0]), float(pivot[1]))) * factor + Vector2(0, Geometry.AGENT_GROUND_SINK)
	overlay.play("default")
	return overlay
