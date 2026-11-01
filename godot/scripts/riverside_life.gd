extends Node2D

const WATER_TEXTURE := preload("res://assets/candidates/village_life_generated_v1/reed_pool.png")
const WOOD_STEP_TEXTURE := preload("res://assets/candidates/village_bench_canon_style_v1/bench.png")
const PANTRY_BASKET_TEXTURE := preload("res://assets/candidates/village_pantry_basket_20261030/basket.png")
const WATER_PAIL_TEXTURE := preload("res://assets/candidates/village_water_pail_20261030/pail.png")

# Each water/rest place owns one game-only visit; no observed activity/progress writes.
var world
var zone_name := "riverside"
var is_rest_place := false
var rest_point: Node2D
var rest_tween: Tween
var visit := {}
var cooldown := 30.0
var last_key := ""
var water_phase := 0.0
# Ephemeral game-only state, scoped to this world; never persisted in Live/Fixture ledgers.
var pantry_item := false
var pantry_donor := -1
var basket_bounce := 0.0
var basket_tween: Tween


func _ready() -> void:
	if is_rest_place:
		rest_point = world.INTERACTION_OBJECT.new()
		rest_point.configure("RestSpot", "outer_shared_rest", world.DISTRICT_CANDIDATE.zones.outer_living)
		rest_point.position = rest_point.action_position + Vector2(0, -42)
		add_child(rest_point)
		rest_point.visible = world.restoration.is_open()


func owns(key: String) -> bool:
	return not key.is_empty() and visit.get("key", "") == key


func eligible(key: String) -> bool:
	if is_rest_place and not world.restoration.is_open():
		return false
	if not world.ZONES.has(zone_name) or (is_rest_place and world.pending_existing_map and not owns(key)):
		return false
	var other = world.riverside if is_rest_place else world.district_rest
	if other != null and other.owns(key):
		return false
	var record: Dictionary = world.registry.records.get(key, {})
	if record.get("connectionStatus") != "connected" or record.get("orcaRequiresAction", false) or record.get("lastEvent") == "session_end":
		return false
	if world.resident_manager.orca_residents.has(key):
		var resident = world.resident_manager.orca_residents[key]
		if owns(key) and visit.get("resident_meal", false) and not _resident_pantry_allowed(key):
			return false
		# Free residents may wander while activity is unknown; this does not infer Idle.
		return record.get("worldRole") == "resident" and record.get("lifecycle") == "running" and record.get("currentActivity") in ["idle", "unknown"] and resident.passage_phase.is_empty() and not resident.foraging_enabled and not resident.greeting_active
	var index: int = world.actor_keys.find(key)
	if index < 0 or index >= world.CHARACTER_CAST.size():
		return false
	var orca_idle: bool = record.get("provider") == "orca" and record.get("currentActivity") == "idle" and record.get("lifecycle") == "running" and world.orca_slots.get(key, -1) == index
	var explicit_idle: bool = orca_idle or (world.live_mode == 1 and record.get("provider") == "mock" and world.controllers[index].agent_activity == "idle") or world._confirmed_live_npc_idle(index)
	return explicit_idle and record.get("lifecycle") not in ["completed", "failed", "interrupted", "disconnected"] and not record.get("orcaRequiresAction", false) and world.controllers[index].agent_activity == "idle" and world.controllers[index].pending_activity.is_empty() and world.agents[index].social_destination == Vector2.INF


func start(key: String) -> bool:
	if not visit.is_empty() or not eligible(key) or not world.social_director.social_scene.is_empty() or not world.resident_manager.resident_greeting.is_empty() or not world.guest_visitors.momonga_encounter.is_empty() or not world.mock_demo.mock_demo_phase.is_empty():
		return false
	var index: int = world.actor_keys.find(key)
	var actor = world.resident_manager.orca_residents[key] if world.resident_manager.orca_residents.has(key) else world.agents[index]
	if is_rest_place and not rest_point.reserve(actor.get_instance_id(), "idle"):
		return false
	if index >= 0:
		if not actor.route.is_empty() or not actor.reaction_kind.is_empty():
			if is_rest_place:
				rest_point.release(actor.get_instance_id())
			return false
		world.cast.stop_waiting_roam(index)
		world.controllers[index].clear_assignment()
		if is_rest_place and world.controllers[index].foraged_items > 0:
			actor.set_carry_kind("berries")
	else:
		world.house_interior.exit(key)
		actor.set_strolling(false)
		actor.stroll_when_arrived = false
	var resident_meal: bool = index < 0 and pantry_item and _resident_pantry_allowed(key)
	visit = {"key": key, "actor": actor, "index": index, "origin": actor.stroll_anchor if resident_meal else actor.position, "phase": "approach", "remaining": 90.0, "resident_meal": resident_meal}
	if index >= 0:
		actor.navigation_failed.connect(_navigation_failed, CONNECT_ONE_SHOT)
	world.debug_overlay.log_staged(key, "공동 쉼터 방문 (게임 연출)" if is_rest_place else "물가 방문 (게임 연출)")
	_move(world.ZONES[zone_name])
	queue_redraw()
	return true


func _move(destination: Vector2) -> void:
	var actor = visit.actor
	var graph: AStar2D = world.path_graph
	var route := graph.get_point_path(graph.get_closest_point(actor.position), graph.get_closest_point(destination))
	route.append(destination)
	if visit.index >= 0:
		actor.assign_task("idle", route)
	else:
		actor.route = route


func cancel_key(key: String) -> void:
	if owns(key):
		cancel()


func cancel(resume: bool = false) -> void:
	if visit.is_empty():
		return
	var previous := visit
	visit = {}
	cooldown = 20.0
	last_key = previous.key
	var actor = previous.actor
	if is_instance_valid(actor) and previous.index >= 0 and actor.navigation_failed.is_connected(_navigation_failed):
		actor.navigation_failed.disconnect(_navigation_failed)
	if is_rest_place:
		if basket_tween != null:
			basket_tween.kill()
		basket_bounce = 0.0
		if is_instance_valid(actor):
			rest_point.release(actor.get_instance_id())
		if rest_tween != null:
			rest_tween.kill()
		rest_tween = null
	if is_instance_valid(actor):
		if is_rest_place:
			if previous.index >= 0:
				actor.bind_action_point(null)
			else:
				actor.body_offset = Vector2.ZERO
		actor.route.clear()
		if previous.index >= 0:
			actor.route_index = 0
			actor.velocity = Vector2.ZERO
			actor.clear_reaction()
			if resume and eligible(previous.key):
				world.cast.route_agent_state(previous.index, "idle")
		elif resume and eligible(previous.key):
			var record: Dictionary = world.registry.records[previous.key]
			world.resident_manager.update_orca_resident(previous.key, record.lifecycle, record.currentActivity)
	water_phase = 0.0
	queue_redraw()


func _navigation_failed() -> void:
	cancel()


func _pantry_allowed(index: int) -> bool:
	if not is_rest_place or not world.expanded_map or world.pending_existing_map or not world.restoration.is_open() or index < 0 or index >= world.CHARACTER_CAST.size():
		return false
	var record: Dictionary = world.registry.records.get(world.actor_keys[index], {})
	return eligible(world.actor_keys[index]) and (record.get("currentActivity") == "idle" or (world.live_mode == 1 and record.get("provider") == "mock" and world.controllers[index].agent_activity == "idle"))


# Registry worldRole is assigned only after the existing same-Run parent check.
func _resident_pantry_allowed(key: String) -> bool:
	if not is_rest_place or not world.expanded_map or world.pending_existing_map or not world.restoration.is_open() or not world.resident_manager.orca_residents.has(key):
		return false
	var record: Dictionary = world.registry.records.get(key, {})
	var resident = world.resident_manager.orca_residents[key]
	return record.get("provider") == "orca" and record.get("worldRole") == "resident" and not String(record.get("runId", "")).is_empty() and not String(record.get("parentAgentId", "")).is_empty() and record.get("currentActivity") == "idle" and record.get("lifecycle") == "running" and record.get("connectionStatus") == "connected" and not record.get("orcaRequiresAction", false) and resident.home_index >= 0 and (owns(key) or (resident.zone_name == "hamlet" and resident.position.distance_to(resident.stroll_anchor) <= 70.0))


func _transfer_item() -> void:
	if visit.is_empty() or visit.has("sharing") or visit.phase != "resting":
		return
	var index: int = visit.index
	if rest_point.reserved_by != visit.actor.get_instance_id():
		return
	if index < 0:
		if visit.get("resident_meal", false) and _resident_pantry_allowed(visit.key) and pantry_item:
			pantry_item = false
			pantry_donor = -1
			visit["sharing"] = "resident_meal"
		return
	if not _pantry_allowed(index):
		return
	var controller = world.controllers[index]
	if not pantry_item and controller.foraged_items == 1:
		visit.actor.set_carry_kind("berries")
		visit.actor.begin_carry_transfer()
		controller.foraged_items = 0
		pantry_item = true
		pantry_donor = index
		visit["sharing"] = "deposit"
	elif pantry_item and controller.foraged_items == 0 and pantry_donor != index:
		controller.foraged_items = 1
		visit.actor.set_carry_kind("berries")
		pantry_item = false
		pantry_donor = -1
		visit["sharing"] = "pickup"
	else:
		return
	if basket_tween != null:
		basket_tween.kill()
	basket_tween = create_tween()
	basket_tween.tween_property(self, "basket_bounce", -8.0, 0.15)
	basket_tween.tween_property(self, "basket_bounce", 0.0, 0.2)


func return_home() -> void:
	if visit.is_empty():
		return
	if is_rest_place:
		if rest_point.reserved_by == visit.actor.get_instance_id():
			rest_point.stop_work()
		if rest_tween != null:
			rest_tween.kill()
		rest_tween = null
		if visit.index >= 0:
			visit.actor.bind_action_point(null)
		else:
			visit.actor.body_offset = Vector2.ZERO
	visit.phase = "return"
	visit.remaining = 90.0
	_move(visit.origin)


func _process(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	if visit.is_empty():
		var available := false
		for key in world.actor_keys + world.resident_manager.orca_residents.keys():
			if eligible(key):
				available = true
				break
		if not available or not world.mock_demo.mock_demo_phase.is_empty():
			cooldown = maxf(cooldown, 30.0)
			return
		if cooldown > 0.0:
			return
		var keys: Array = world.actor_keys.duplicate()
		keys.append_array(world.resident_manager.orca_residents.keys())
		# Let another free visitor use the single point before repeating.
		keys.erase(last_key)
		keys.append(last_key)
		for key in keys:
			if start(key):
				break
		return
	if visit.index >= 0 and visit.actor.controlled and Input.get_vector("move_left", "move_right", "move_up", "move_down") != Vector2.ZERO:
		cancel()
		return
	if not is_instance_valid(visit.actor) or not eligible(visit.key) or (is_rest_place and rest_point.reserved_by != visit.actor.get_instance_id()):
		cancel()
		return
	visit.remaining -= delta
	if visit.remaining <= 0.0 and visit.phase not in ["drawing", "pickup"]:
		cancel(true)
		return
	var actor = visit.actor
	if visit.phase == "approach" and actor.route.is_empty():
		if actor.position.distance_to(world.ZONES[zone_name]) > 18.0:
			cancel(true)
			return
		visit.phase = "drawing"
		visit.remaining = 2.4
		if is_rest_place:
			visit.phase = "resting"
			_transfer_item()
			rest_point.start_work(actor.get_instance_id(), 1.0, visit.get("sharing") == "resident_meal")
			if visit.get("sharing") == "pickup":
				visit.phase = "pickup"
				visit.remaining = 0.45
			if visit.index >= 0:
				actor.bind_action_point(rest_point, "resting")
			else:
				# Same bounded gentle body motion used by existing resident life actions.
				rest_tween = create_tween().set_loops()
				rest_tween.tween_property(actor, "body_offset", Vector2(0, 2), 0.55).set_trans(Tween.TRANS_SINE)
				rest_tween.tween_property(actor, "body_offset", Vector2.ZERO, 0.55).set_trans(Tween.TRANS_SINE)
		if visit.index >= 0:
			actor.face_toward(world.ZONES[zone_name] + Vector2(28, 35))
	elif visit.phase == "pickup":
		if visit.remaining <= 0.0:
			world.controllers[visit.index].start_idle_rest(rest_point, actor.get_instance_id())
			visit.phase = "resting"
			visit.remaining = 2.4
	elif visit.phase == "resting":
		if visit.remaining <= 0.1:
			return_home()
	elif visit.phase == "drawing":
		water_phase += delta
		if visit.remaining <= 0.1:
			visit.phase = "return"
			visit.remaining = 90.0
			_move(visit.origin)
	elif visit.phase == "return" and actor.route.is_empty():
		cancel(true)
	queue_redraw()


func _draw() -> void:
	if not world.ZONES.has(zone_name):
		return
	var center: Vector2 = world.ZONES[zone_name]
	if is_rest_place:
		var count: int = world.restoration.credited.size()
		var opened: bool = world.restoration.is_open()
		if not opened:
			# Existing Godot shapes: boards and striped repair barrier, no new assets.
			for x in [-65, 65]:
				draw_line(center + Vector2(x, -65), center + Vector2(x, 25), Color("#89684b"), 8.0)
			draw_line(center + Vector2(-80, -45), center + Vector2(80, -45), Color("#e4b955"), 16.0)
			for x in range(-70, 80, 25):
				draw_line(center + Vector2(x, -52), center + Vector2(x + 12, -38), Color("#795d42"), 5.0)
			for i in range(count + 1):
				draw_line(center + Vector2(-35, i * 10), center + Vector2(35, i * 10 - 5), Color("#bd9168"), 7.0)
		if opened:
			# Keep the shared basket beside the reserved rest spot, on the land side.
			var basket := center + Vector2(-36, 18 + basket_bounce)
			draw_texture_rect(PANTRY_BASKET_TEXTURE, Rect2(basket + Vector2(-24, -23), Vector2(48, 36)), false)
			if pantry_item:
				draw_circle(basket + Vector2(0, -3), 7, Color("#fff4da"))
			draw_string(ThemeDB.fallback_font, center + Vector2(-82, 56), "나눔 바구니 %d/1" % int(pantry_item), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#304e35"))
		var stage: int = world.restoration.stage_index()
		var title := "공동 쉼터 · " + String(world.restoration.stages[stage].get("name", ""))
		if stage + 1 < world.restoration.stages.size():
			title += " %d/%d" % [count, int(world.restoration.stages[stage + 1].at)]
		draw_string(ThemeDB.fallback_font, center + Vector2(-110, 80), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("#304e35"))
		draw_string(ThemeDB.fallback_font, center + Vector2(-170, 105), "가상 마을 복원 · 실제 업무 생산성 지표 아님", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#304e35"))
		if visit.get("phase") == "resting":
			draw_string(ThemeDB.fallback_font, center + Vector2(-55, -75), "잠깐 쉬기 (게임)", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#304e35"))
		return
	# A short river reach, shared wooden step and a moving pail.
	draw_texture_rect_region(WATER_TEXTURE, Rect2(center + Vector2(-91, 39), Vector2(182, 55)), Rect2(103, 124, 1962, 455))
	draw_texture_rect_region(WOOD_STEP_TEXTURE, Rect2(center + Vector2(-35, 9), Vector2(70, 33)), Rect2(368, 324, 983, 356))
	if visit.get("phase") == "drawing":
		var pail := center + Vector2(25, 24 + sin(water_phase * 5.0) * 12.0)
		draw_line(center + Vector2(10, -9), pail + Vector2(0, -15), Color("#705b44"), 2.0, true)
		draw_texture_rect(WATER_PAIL_TEXTURE, Rect2(pail + Vector2(-9, -16), Vector2(18, 23)), false)
		draw_arc(center + Vector2(28, 49), 10 + fmod(water_phase * 15, 22), 0.0, TAU, 28, Color(0.85, 0.98, 1, 0.8), 2.0, true)
		draw_string(ThemeDB.fallback_font, center + Vector2(-45, -63), "물 긷기 (게임)", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#304e35"))
