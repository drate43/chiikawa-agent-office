extends Node

# Owns the local PoC visitors: the Kurimanju rest guest, debug Shisa and Momonga demos,
# and their encounter with an idle companion. World state is read through `world`.
const VILLAGE_DAY_NIGHT := preload("res://scripts/village_day_night.gd")
const FRAME_GEOMETRY := preload("res://scripts/frame_geometry.gd")
const CAST_DIRECTOR := preload("res://scripts/cast_director.gd")
var world: Node2D
# Legacy still-image encounters are opt-in test fixtures once their characters join the cast.
var allow_legacy_guest_demo := false
@export_range(0.0, 1.0) var rest_guest_start_phase := 0.55
@export_range(0.0, 1.0) var rest_guest_end_phase := 0.85
@export_range(0.0, 30.0) var rest_guest_fade_seconds := 2.0
var rest_guest: Node2D
var shisa_guest: Node2D
var shisa_demo_elapsed := 0.0
var momonga_guest: Node2D
var momonga_demo_elapsed := 0.0
var momonga_encounter := {}
var momonga_encounter_cooldown := 0.0
var momonga_hidden_labels: Array[Label] = []
var momonga_speech_layout := {}
# Session-free drop-ins (Live 0): an extra cast agent no session holds walks in, stays a while and
# leaves. It is the same agent a session would show, so world events can cast it while it is here.
@export var drop_in_first_seconds := 150.0
@export var drop_in_gap_seconds := Vector2(240.0, 480.0)
@export var drop_in_stay_seconds := Vector2(150.0, 240.0)
@export var drop_in_hop_seconds := Vector2(25.0, 45.0)
@export_range(0.0, 1.0) var drop_in_pair_chance := 0.35
const DROP_IN_LEAVE_SECONDS := 60.0
# Encounter bubbles carry no "(게임 연출)" tag; the F2 staged log keeps that distinction (docs/CHARACTER_ASSIGNMENT.md).
const GREET_BUBBLE := "안녕!"
const REPLY_BUBBLES := {"시사": "시사: 반가워요!", "모몽가": "모몽가: 흥, 안녕!"}
var drop_in_remaining := 0.0
var drop_ins := {} # cast index -> {"phase": arrive/stay/leave, "remaining", "hop", "points", "expanded_map"}
var drop_in_random := RandomNumberGenerator.new()


func _ready() -> void:
	drop_in_random.randomize()
	drop_in_remaining = drop_in_first_seconds


# Called by the world at the original encounter point in _process (set_process(false) on this node).
func _process(delta: float) -> void:
	tick_drop_ins(delta)
	if is_instance_valid(shisa_guest):
		shisa_demo_elapsed += delta
		update_guest_bob(shisa_guest, shisa_demo_elapsed)
	if is_instance_valid(momonga_guest):
		momonga_demo_elapsed += delta
		update_guest_bob(momonga_guest, momonga_demo_elapsed)
	tick_momonga_encounter(delta)
	update_rest_guest()


func setup_rest_guest(candidate_path: String = "res://assets/candidates/kurimanju_front_poc/front_reference_S.png") -> void:
	if not allow_legacy_guest_demo and _has_cast_character("kurimanju"):
		return
	if is_instance_valid(rest_guest):
		update_rest_guest()
		return
	rest_guest = create_rest_guest(candidate_path, "KurimanjuGuest", Vector2(-50, 105), "쿠리만쥬")
	update_rest_guest()


func create_rest_guest(candidate_path: String, guest_name: String, offset: Vector2, title: String) -> Node2D:
	# Local unapproved still only; never register this world guest as an agent.
	var image_path := ProjectSettings.globalize_path(candidate_path)
	if not FileAccess.file_exists(image_path):
		return null
	var image := Image.load_from_file(image_path)
	if image == null or image.is_empty():
		return null
	var guest := Node2D.new()
	guest.name = guest_name
	guest.position = world.ZONES["rest"] + offset
	guest.z_index = 1
	world.add_child(guest)
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = ImageTexture.create_from_image(image)
	sprite.position = FRAME_GEOMETRY.SPRITE_OFFSET
	guest.add_child(sprite)
	var label := Label.new()
	label.name = "GuestLabel"
	label.text = title + "\n로컬 PoC 게스트 · 미승인"
	label.position.y = -126
	# Fit the rendered two-line text; the two guests stand 190 pixels apart.
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", Color("#664d38"))
	label.add_theme_color_override("font_shadow_color", Color("#fff9e6"))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	guest.add_child(label)
	label.size = label.get_combined_minimum_size()
	label.position.x = -label.size.x * 0.5
	return guest


func update_rest_guest() -> void:
	for guest in [rest_guest, momonga_guest, shisa_guest]:
		if is_instance_valid(guest) and not guest.is_queued_for_deletion():
			layout_guest_label(guest)
	if not is_instance_valid(rest_guest):
		return
	# A cyclic phase envelope avoids timers/tweens surviving phase jumps.
	var duration := fposmod(rest_guest_end_phase - rest_guest_start_phase, 1.0)
	var elapsed := fposmod(world.day_night.phase - rest_guest_start_phase, 1.0)
	var alpha := 0.0
	if duration > 0.0 and elapsed < duration:
		var fade := minf(rest_guest_fade_seconds / VILLAGE_DAY_NIGHT.CYCLE_SECONDS, duration * 0.5)
		alpha = 1.0
		if fade > 0.0:
			alpha = smoothstep(0.0, fade, elapsed) * smoothstep(0.0, fade, duration - elapsed)
	if is_instance_valid(momonga_guest):
		alpha = 1.0
	rest_guest.modulate.a = alpha
	rest_guest.visible = alpha > 0.0
	update_guest_bob(rest_guest, elapsed * VILLAGE_DAY_NIGHT.CYCLE_SECONDS)
func layout_guest_label(guest: Node2D) -> void:
	var label: Label = guest.get_node("GuestLabel")
	label.position = Vector2(-label.size.x * 0.5, -126.0)
	var transform := label.get_global_transform_with_canvas()
	var bounds: Rect2 = transform * Rect2(Vector2.ZERO, label.size)
	var viewport := world.get_viewport_rect().grow(-6.0)
	var controls = world.control_panel.controls_host if world.control_panel != null else null
	for panel in [world.minimap, controls]:
		if panel == null or not panel.is_visible_in_tree():
			continue
		var obstacle: Rect2 = panel.get_global_rect().grow(4.0)
		if not bounds.intersects(obstacle):
			continue
		var offsets := [Vector2(0, obstacle.position.y - bounds.end.y), Vector2(0, obstacle.end.y - bounds.position.y), Vector2(obstacle.position.x - bounds.end.x, 0), Vector2(obstacle.end.x - bounds.position.x, 0)]
		var best := Vector2.ZERO
		for offset in offsets:
			if viewport.encloses(Rect2(bounds.position + offset, bounds.size)):
				best = offset
				break
		label.position += transform.affine_inverse().basis_xform(best)
		bounds.position += best


func update_guest_bob(guest: Node2D, elapsed_seconds: float) -> void:
	var sprite: Sprite2D = guest.get_node("Sprite")
	# Whole still only: a subpixel breathing drift, never a fabricated walk.
	sprite.position.y = FRAME_GEOMETRY.SPRITE_OFFSET.y
	if guest.visible:
		sprite.position.y += sin(elapsed_seconds * TAU / 6.0) * 0.35


func start_momonga_guest_demo() -> void:
	if not OS.is_debug_build() or is_instance_valid(momonga_guest) or (not allow_legacy_guest_demo and _has_cast_character("momonga")):
		return
	momonga_guest = create_rest_guest("res://assets/candidates/momonga_front_poc/front_reference_S.png", "MomongaGuest", Vector2(140, 105), "모몽가")
	momonga_demo_elapsed = 0.0
	update_rest_guest()


func stop_momonga_guest_demo() -> void:
	if momonga_encounter.get("guest") == momonga_guest:
		end_momonga_encounter(true)
	if is_instance_valid(momonga_guest):
		momonga_guest.queue_free()
	momonga_guest = null
	update_rest_guest()


# Both debug visitors share the existing encounter slot and its cancellation hooks.
func start_shisa_guest_demo() -> void:
	if not OS.is_debug_build() or is_instance_valid(shisa_guest) or (not allow_legacy_guest_demo and _has_cast_character("shisa")):
		return
	shisa_guest = create_rest_guest("res://assets/candidates/shisa_front_poc/official_front_S.png", "ShisaGuest", world.ZONES["east_trail"] - world.ZONES["rest"] + Vector2(0, 40), "시사")
	shisa_demo_elapsed = 0.0


func stop_shisa_guest_demo() -> void:
	if momonga_encounter.get("guest") == shisa_guest:
		end_momonga_encounter(true)
	if is_instance_valid(shisa_guest):
		shisa_guest.queue_free()
	shisa_guest = null


func _has_cast_character(character_id: String) -> bool:
	for entry in world.CHARACTER_CAST:
		if String(entry.profile.character_id) == character_id:
			return true
	return false


func encounter_guest() -> Node2D:
	if not momonga_encounter.is_empty():
		var guest = momonga_encounter.get("guest")
		return guest if is_instance_valid(guest) else null
	if is_instance_valid(shisa_guest) and not shisa_guest.is_queued_for_deletion():
		return shisa_guest
	return momonga_guest


func momonga_encounter_available(index: int = 0) -> bool:
	if (world.riverside != null and not world.riverside.visit.is_empty()) or (world.district_rest != null and not world.district_rest.visit.is_empty()):
		return false
	var guest := encounter_guest()
	if index < 0 or index >= world.agents.size() or not is_instance_valid(guest) or guest.is_queued_for_deletion() or not guest.is_visible_in_tree():
		return false
	var actor = world.agents[index]
	var controller = world.controllers[index]
	var key: String = world.actor_keys[index]
	var record: Dictionary = world.registry.records.get(key, {})
	var mock_demo: bool = world.live_mode == 1 and record.get("provider") == "mock" and index == 0
	if not mock_demo and not world._confirmed_live_npc_idle(index):
		return false
	if not momonga_encounter.is_empty() and momonga_encounter.get("key") != key:
		return false
	if not world.social_director.social_scene.is_empty() or not world.resident_manager.resident_greeting.is_empty() or not world.mock_demo.mock_demo_phase.is_empty():
		return false
	if controller.agent_activity not in ["idle", "unknown"] or not controller.pending_activity.is_empty() or controller.behavior_state != "Resting" or actor.task_state != "idle":
		return false
	if world.registry.status(key) in ["waiting_approval", "disconnected", "failed", "interrupted"] or record.get("orcaRequiresAction", false):
		return false
	if actor.controlled and Input.get_vector("move_left", "move_right", "move_up", "move_down") != Vector2.ZERO:
		return false
	return true


func tick_momonga_encounter(delta: float) -> void:
	momonga_encounter_cooldown = maxf(0.0, momonga_encounter_cooldown - delta)
	var index: int = momonga_encounter.get("index", -1)
	if momonga_encounter.is_empty():
		for candidate in range(world.agents.size()):
			if momonga_encounter_available(candidate) and world.agents[candidate].route.is_empty() and world.agents[candidate].reaction_kind.is_empty() and world.agents[candidate].social_destination == Vector2.INF:
				index = candidate
				break
	if not momonga_encounter_available(index):
		end_momonga_encounter()
		return
	var actor = world.agents[index]
	if momonga_encounter.is_empty():
		if momonga_encounter_cooldown > 0.0 or not actor.route.is_empty() or not actor.reaction_kind.is_empty() or actor.social_destination != Vector2.INF:
			return
		var guest := encounter_guest()
		var destination: Vector2 = guest.position + Vector2(-140 if guest == shisa_guest else -90, 0)
		var route: PackedVector2Array = world.path_graph.get_point_path(world.path_graph.get_closest_point(actor.position), world.path_graph.get_closest_point(destination))
		route.append(destination)
		# Release the old rest reservation; normal idle navigation restores it afterward.
		world.controllers[index].clear_assignment()
		momonga_encounter = {"index": index, "key": world.actor_keys[index], "live": world._confirmed_live_npc_idle(index), "phase": "approach", "remaining": 60.0, "destination": destination, "guest": guest, "origin": actor.position}
		actor.assign_task("idle", route)
		return
	momonga_encounter.remaining -= delta
	if momonga_encounter.phase == "approach":
		if actor.route.is_empty():
			if actor.position.distance_to(momonga_encounter.destination) > 20.0:
				end_momonga_encounter(true)
				return
			momonga_encounter.phase = "greet"
			momonga_encounter.remaining = 1.0
			actor.face_toward(encounter_guest().position)
			actor.show_reaction("social_greet")
			world.social_effects[index].text = GREET_BUBBLE
			world.debug_overlay.log_staged(world.actor_keys[index], "게스트 인사 (게임 연출)")
	elif momonga_encounter.phase == "greet" and momonga_encounter.remaining <= 0.0:
		momonga_encounter.phase = "reply"
		momonga_encounter.remaining = 0.8
		var guest_name := "시사" if encounter_guest() == shisa_guest else "모몽가"
		world.social_effects[index].text = REPLY_BUBBLES[guest_name]
		world.debug_overlay.log_staged(world.actor_keys[index], guest_name + " 화답 (게임 연출)")
	elif momonga_encounter.phase == "reply":
		# Tiny whole-still reply, without editing pixels or implying a walk sheet.
		encounter_guest().get_node("Sprite").position.y -= sin(clampf((0.8 - momonga_encounter.remaining) / 0.8, 0.0, 1.0) * PI) * 1.5
		if momonga_encounter.remaining <= 0.0:
			if encounter_guest() == shisa_guest or momonga_encounter.get("live", false):
				# Return to the neutral activity's actual departure point before reserving rest.
				momonga_encounter.phase = "return"
				momonga_encounter.remaining = 60.0
				actor.clear_reaction()
				world.social_effects[index].text = ""
				var origin: Vector2 = momonga_encounter.origin
				var route: PackedVector2Array = world.path_graph.get_point_path(world.path_graph.get_closest_point(actor.position), world.path_graph.get_closest_point(origin))
				route.append(origin)
				actor.assign_task("idle", route)
			else:
				end_momonga_encounter(true)
	elif momonga_encounter.phase == "return" and actor.route.is_empty():
		end_momonga_encounter(true)
	if not momonga_encounter.is_empty() and momonga_encounter.remaining <= 0.0 and momonga_encounter.phase in ["approach", "return"]:
		end_momonga_encounter(true)
	update_momonga_speech_labels()


func end_momonga_encounter(resume_idle: bool = false) -> void:
	if momonga_encounter.is_empty():
		return
	var index: int = momonga_encounter.index
	momonga_encounter.clear()
	momonga_encounter_cooldown = 20.0
	var actor = world.agents[index]
	if actor.reaction_kind == "social_greet":
		actor.clear_reaction()
	if world.social_effects[index].text == GREET_BUBBLE or world.social_effects[index].text in REPLY_BUBBLES.values():
		world.social_effects[index].text = ""
	update_momonga_speech_labels()
	if is_instance_valid(momonga_guest):
		update_guest_bob(momonga_guest, momonga_demo_elapsed)
	if is_instance_valid(shisa_guest):
		update_guest_bob(shisa_guest, shisa_demo_elapsed)
	if actor.task_state == "idle" and world.controllers[index].behavior_state == "Resting":
		actor.route.clear()
		actor.route_index = 0
		actor.velocity = Vector2.ZERO
		if resume_idle and world.controllers[index].agent_activity in ["idle", "unknown"] and world.controllers[index].pending_activity.is_empty():
			world.cast.route_agent_state(index, "idle")


func update_momonga_speech_labels() -> void:
	# Restore only labels hidden by this encounter, then remeasure moving actors.
	for label in momonga_hidden_labels:
		if is_instance_valid(label):
			label.show()
	momonga_hidden_labels.clear()
	var index: int = momonga_encounter.get("index", momonga_speech_layout.get("index", 0))
	var speech: Label = world.social_effects[index]
	if momonga_encounter.get("phase", "") not in ["greet", "reply"]:
		if not momonga_speech_layout.is_empty():
			speech.position = momonga_speech_layout.position
			speech.size = momonga_speech_layout.size
			momonga_speech_layout.clear()
		return
	if momonga_speech_layout.is_empty():
		momonga_speech_layout = {"index": index, "position": speech.position, "size": speech.size}
	# Reuse the existing social Label, centred above the speaker's head.
	speech.size = speech.get_combined_minimum_size()
	speech.position = Vector2(-speech.size.x * 0.5, world.agent_labels[index].position.y)
	var transform := speech.get_global_transform_with_canvas()
	var bounds: Rect2 = transform * Rect2(Vector2.ZERO, speech.size)
	var viewport := world.get_viewport_rect().grow(-6.0)
	var clamped := Vector2(clampf(bounds.position.x, viewport.position.x, viewport.end.x - bounds.size.x), clampf(bounds.position.y, viewport.position.y, viewport.end.y - bounds.size.y))
	speech.global_position += transform.basis_xform_inv(clamped - bounds.position)
	bounds = speech.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, speech.size)
	var labels: Array[Label] = world.agent_labels + world.agent_badges
	for guest in [rest_guest, momonga_guest, shisa_guest]:
		if is_instance_valid(guest) and not guest.is_queued_for_deletion():
			labels.append(guest.get_node("GuestLabel"))
	for resident in world.resident_manager.orca_residents.values():
		labels.append(resident.status_label)
		labels.append(resident.greeting_label)
	for label in labels:
		if label.is_visible_in_tree() and bounds.grow(3.0).intersects(label.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, label.size)):
			momonga_hidden_labels.append(label)
			label.hide()


func tick_drop_ins(delta: float) -> void:
	for index in drop_ins.keys():
		_tick_drop_in(index, delta)
	if world.live_mode != 0 or world.pending_existing_map or world.world_events == null:
		return
	drop_in_remaining -= delta
	if drop_in_remaining <= 0.0:
		drop_in_remaining = drop_in_random.randf_range(drop_in_gap_seconds.x, drop_in_gap_seconds.y)
		start_drop_in()


func _cast_index(character: String) -> int:
	for index in range(world.agents.size()):
		if world.agents[index].behavior_profile.character_id == character:
			return index
	return -1


# Absent extra cast only: a slot a session holds or could show is never borrowed.
func _drop_in_free(index: int) -> bool:
	return index >= CAST_DIRECTOR.FIXED_PROTAGONIST_COUNT and index < world.agents.size() and not drop_ins.has(index) and not world.agents[index].visible and world.actor_keys[index].is_empty() and world.agent_slots.cast_index_available(index)


func _event_cast(event: Dictionary) -> Array:
	return (event.actor if event.actor is Array else [event.actor]) + event.get("witnesses", [])


# Pairs come from the catalog: events whose lead and a witness are both extra cast (E, V10, V25).
func _drop_in_pairs() -> Array:
	var pairs: Array = []
	for event in world.world_events.catalog.events:
		var lead := _cast_index(String(event.actor)) if event.actor is String else -1
		for witness in event.get("witnesses", []):
			var other := _cast_index(String(witness))
			if lead >= CAST_DIRECTOR.FIXED_PROTAGONIST_COUNT and other >= CAST_DIRECTOR.FIXED_PROTAGONIST_COUNT and not pairs.has([lead, other]):
				pairs.append([lead, other])
	return pairs


# Clearings in the zones of the events these visitors can join, so they wait where those events happen.
func _drop_in_points(characters: Array) -> Array:
	var points: Array = []
	for event in world.world_events.catalog.events:
		if characters.all(func(character): return _event_cast(event).has(character)):
			for zone in event.zones:
				if world.ZONE_INFO.has(zone):
					for point: Vector2 in world.ZONE_INFO[zone].get("leisurePoints", []):
						if not points.has(point):
							points.append(point)
	return points


func _pick_point(index: int, points: Array, near: Vector2 = Vector2.INF) -> Vector2:
	var usable := points.filter(func(point): return world.cast._roam_clearing_available(point, index) and (near == Vector2.INF or (point.distance_to(near) >= 96.0 and point.distance_to(near) <= 160.0)))
	return usable[drop_in_random.randi_range(0, usable.size() - 1)] if not usable.is_empty() else Vector2.INF


func _walk(index: int, destination: Vector2) -> void:
	var actor = world.agents[index]
	var route: PackedVector2Array = world.path_graph.get_point_path(world.path_graph.get_closest_point(actor.position), world.path_graph.get_closest_point(destination))
	route.append(destination)
	actor.assign_task("idle", route)


func _entry_points() -> Array:
	var entries: Array = []
	for info in world.ZONE_INFO.values():
		entries.append_array(info.get("entryPoints", []))
	return entries


# Returns the indices that arrived; tests name characters, the timer picks at random.
func start_drop_in(characters: Array = []) -> Array:
	var indices: Array = characters.map(func(character): return _cast_index(String(character)))
	var entries := _entry_points()
	if not entries.is_empty() and indices.is_empty():
		var candidates: Array = []
		var pairs := _drop_in_pairs().filter(func(pair): return pair.all(_drop_in_free))
		var free := range(world.agents.size()).filter(_drop_in_free)
		pairs.shuffle()
		free.shuffle()
		var prefer_pairs: bool = not pairs.is_empty() and drop_in_random.randf() < drop_in_pair_chance
		for group in ([pairs, free.map(func(i): return [i])] if prefer_pairs else [free.map(func(i): return [i]), pairs]):
			for candidate in group:
				candidates.append(candidate)
		for candidate in candidates:
			var added := _start_drop_in_indices(candidate, entries)
			if not added.is_empty():
				return added
		return []
	if indices.is_empty() or not indices.all(_drop_in_free) or entries.is_empty():
		return []
	return _start_drop_in_indices(indices, entries)


func _start_drop_in_indices(indices: Array, entries: Array) -> Array:
	var names: Array = indices.map(func(index): return String(world.agents[index].behavior_profile.character_id))
	var points := _drop_in_points(names)
	var start_points := points.duplicate()
	start_points.shuffle()
	var destinations: Array = []
	for first in start_points:
		if not world.cast._roam_clearing_available(first, indices[0]):
			continue
		if indices.size() == 1:
			destinations = [first]
			break
		var second := _pick_point(indices[1], points, first)
		if second != Vector2.INF:
			destinations = [first, second]
			break
	if destinations.size() != indices.size():
		return []
	var entry: Vector2 = entries[drop_in_random.randi_range(0, entries.size() - 1)]
	for slot in range(indices.size()):
		var index: int = indices[slot]
		var actor = world.agents[index]
		actor.position = entry + Vector2(slot * 36.0, 0.0)
		actor.velocity = Vector2.ZERO
		world.cast.set_actor_presence(index, true)
		world.controllers[index].clear_assignment()
		world.controllers[index].agent_activity = "idle"
		_walk(index, destinations[slot])
		drop_ins[index] = {"phase": "arrive", "remaining": DROP_IN_LEAVE_SECONDS, "hop": 0.0, "points": points, "expanded_map": world.expanded_map}
	return indices


# Another staged scene owns the actor: the visit waits instead of walking it away mid-scene.
func _drop_in_held(index: int) -> bool:
	var actor = world.agents[index]
	return world.world_events.has_actor(actor) or world.cast.reward_greeting.get("index", -1) == index or momonga_encounter.get("index", -1) == index or world.social_director.social_scene.get("indices", []).has(index) or not actor.reaction_kind.is_empty() or actor.social_destination != Vector2.INF


func _tick_drop_in(index: int, delta: float) -> void:
	var visit: Dictionary = drop_ins[index]
	var actor = world.agents[index]
	if world.live_sessions.values().has(index) or world.orca_slots.values().has(index) or not world.actor_keys[index].is_empty():
		drop_ins.erase(index) # A real session took the slot and now owns its presence.
		return
	if world.live_mode != 0 or world.pending_existing_map or visit.expanded_map != world.expanded_map:
		end_drop_in(index)
		return
	if _drop_in_held(index):
		return
	visit.remaining -= delta
	match String(visit.phase):
		"arrive":
			if actor.route.is_empty() or visit.remaining <= 0.0:
				visit.phase = "stay"
				visit.remaining = drop_in_random.randf_range(drop_in_stay_seconds.x, drop_in_stay_seconds.y)
				visit.hop = drop_in_random.randf_range(drop_in_hop_seconds.x, drop_in_hop_seconds.y)
		"stay":
			visit.hop -= delta
			if visit.remaining <= 0.0:
				var entries := _entry_points()
				visit.phase = "leave"
				visit.remaining = DROP_IN_LEAVE_SECONDS
				_walk(index, entries[drop_in_random.randi_range(0, entries.size() - 1)])
			elif visit.hop <= 0.0 and actor.route.is_empty():
				# Idle art is one frame; a short hop keeps a long stay from reading as frozen.
				visit.hop = drop_in_random.randf_range(drop_in_hop_seconds.x, drop_in_hop_seconds.y)
				var destination := _pick_point(index, visit.points)
				if destination != Vector2.INF:
					_walk(index, destination)
		"leave":
			if actor.route.is_empty() or visit.remaining <= 0.0:
				end_drop_in(index)


func end_drop_in(index: int) -> void:
	if not drop_ins.has(index):
		return
	drop_ins.erase(index)
	var actor = world.agents[index]
	if world.world_events.has_actor(actor):
		world.world_events.cancel_actor(actor, "visitor_left")
	if world.live_sessions.values().has(index) or world.orca_slots.values().has(index) or not world.actor_keys[index].is_empty():
		return
	actor.route.clear()
	actor.route_index = 0
	actor.velocity = Vector2.ZERO
	world.controllers[index].clear_assignment()
	world.cast.set_actor_presence(index, false)
