extends Node

# Owns the local PoC visitors: the Kurimanju rest guest, debug Shisa and Momonga demos,
# and their encounter with an idle companion. World state is read through `world`.
const VILLAGE_DAY_NIGHT := preload("res://scripts/village_day_night.gd")
const FRAME_GEOMETRY := preload("res://scripts/frame_geometry.gd")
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


# Called by the world at the original encounter point in _process (set_process(false) on this node).
func _process(delta: float) -> void:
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
			world.social_effects[index].text = "인사 (게임 연출)"
			world.debug_overlay.log_staged(world.actor_keys[index], "게스트 인사 (게임 연출)")
	elif momonga_encounter.phase == "greet" and momonga_encounter.remaining <= 0.0:
		momonga_encounter.phase = "reply"
		momonga_encounter.remaining = 0.8
		world.social_effects[index].text = "시사 화답 (게임 연출)" if encounter_guest() == shisa_guest else "모몽가 화답 (게임 연출)"
		world.debug_overlay.log_staged(world.actor_keys[index], world.social_effects[index].text)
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
	if world.social_effects[index].text in ["인사 (게임 연출)", "모몽가 화답 (게임 연출)", "시사 화답 (게임 연출)"]:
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
