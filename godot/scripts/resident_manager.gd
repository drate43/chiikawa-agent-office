extends Node

# Owns the temporary residents once the world has identified them: creation/update/removal,
# hamlet entry/exit passage, district home assignment and the resident greeting. Deciding who
# is a resident (parentDispatchId / parentAgentId matching) is agent_slots.gd; the resident
# actor itself is temporary_resident.gd.
const TEMPORARY_RESIDENT := preload("res://scripts/temporary_resident.gd")
var world: Node2D
var orca_residents := {}
var resident_greeting := {}
var resident_greeting_seen := {}


func resident_greeting_neutral(key: String) -> bool:
	var record: Dictionary = world.registry.records.get(key, {})
	return record.get("connectionStatus") == "connected" and record.get("lifecycle") == "running" and record.get("currentActivity") in ["unknown", "idle"] and not record.get("orcaRequiresAction", false)


func resident_greeting_available(child_key: String, parent_key: String) -> bool:
	if world.riverside.owns(child_key) or world.riverside.owns(parent_key) or world.district_rest.owns(child_key) or world.district_rest.owns(parent_key):
		return false
	if world.live_mode == 1 or world.orca_connection != "connected" or not world.social_director.social_scene.is_empty() or not orca_residents.has(child_key) or not world.orca_slots.has(parent_key):
		return false
	if world.house_interior.owns(child_key):
		return false
	var child: Dictionary = world.registry.records.get(child_key, {})
	var parent: Dictionary = world.registry.records.get(parent_key, {})
	if child.get("worldRole") != "resident" or child.get("parentAgentId", "") != parent.get("dispatchId") or child.get("runId", "").is_empty() or child.get("runId") != parent.get("runId"):
		return false
	if not resident_greeting_neutral(child_key) or not resident_greeting_neutral(parent_key):
		return false
	# Retained world.registry history alone does not establish current Run presence.
	var present := {}
	for run in world.orca_runs:
		if run.get("id") == child.get("runId"):
			for worker in run.get("workers", []):
				present[String(worker.get("dispatchId", ""))] = true
	if not present.has(child.get("dispatchId")) or not present.has(parent.get("dispatchId")):
		return false
	var index: int = world.orca_slots[parent_key]
	var own_reply: bool = resident_greeting.get("parent") == parent_key and resident_greeting.get("phase") == "greet" and world.agents[index].reaction_kind == "social_acknowledge"
	if not world.agents[index].reaction_kind.is_empty() and not own_reply:
		return false
	return world.social_director.social_available(index) and world.controllers[index].behavior_state == "Resting" and world.agents[index].social_destination == Vector2.INF


func tick_resident_greeting(delta: float, allow_start: bool = true) -> void:
	if not resident_greeting.is_empty():
		var child_key: String = resident_greeting.child
		var parent_key: String = resident_greeting.parent
		if not resident_greeting_available(child_key, parent_key):
			end_resident_greeting()
			return
		var resident = orca_residents[child_key]
		resident_greeting.remaining -= delta
		if resident_greeting.remaining <= 0.0:
			end_resident_greeting()
		elif resident_greeting.phase == "approach" and resident.greeting_route.is_empty():
			var index: int = world.orca_slots[parent_key]
			if resident.position.distance_to(world.agents[index].position) > 110.0 or not world.agents[index].reaction_kind.is_empty():
				end_resident_greeting()
				return
			resident_greeting.phase = "greet"
			resident_greeting.remaining = 1.5
			resident.status_label.hide()
			resident.greeting_label.text = "안녕하세요! (게임 연출)"
			world.agents[index].face_toward(resident.global_position)
			world.agents[index].show_reaction("social_acknowledge")
			world.social_effects[index].text = "화답 (게임 연출)"
			world.debug_overlay.log_staged(child_key, "부모 에이전트에게 인사 (게임 연출)")
			world.debug_overlay.log_staged(parent_key, "임시 주민 인사에 화답 (게임 연출)")
		return
	if not allow_start or world.social_director.social_cooldown > 0.0:
		return
	for child_key in orca_residents:
		var child: Dictionary = world.registry.records.get(child_key, {})
		var parent_key := "orca:" + String(child.get("parentAgentId", ""))
		var seen_key := String(child.get("runId", "")) + ":" + String(child_key)
		if resident_greeting_seen.has(seen_key) or not resident_greeting_available(child_key, parent_key):
			continue
		var resident = orca_residents[child_key]
		var index: int = world.orca_slots[parent_key]
		if not resident.strolling or not resident.route.is_empty() or not world.agents[index].reaction_kind.is_empty():
			continue
		var destination: Vector2 = world.agents[index].position + Vector2(72, 0)
		resident.greeting_route = world.path_graph.get_point_path(world.path_graph.get_closest_point(resident.position), world.path_graph.get_closest_point(destination))
		resident.greeting_route.append(destination)
		resident.greeting_active = true
		resident_greeting_seen[seen_key] = true
		resident_greeting = {"child": child_key, "parent": parent_key, "index": index, "phase": "approach", "remaining": 60.0}
		break


func end_resident_greeting() -> void:
	if resident_greeting.is_empty():
		return
	var index: int = resident_greeting.index
	if resident_greeting.phase == "greet":
		if world.agents[index].reaction_kind == "social_acknowledge":
			world.agents[index].clear_reaction()
		if world.social_effects[index].text == "화답 (게임 연출)":
			world.social_effects[index].text = ""
	var child_key: String = resident_greeting.child
	if orca_residents.has(child_key):
		var resident = orca_residents[child_key]
		resident.greeting_active = false
		resident.greeting_route.clear()
		resident.greeting_label.text = ""
		resident.status_label.show()
		resident.set_strolling(false)
		resident.zone_name = "hamlet"
		var home_id: int = world.zone_ids["hamlet"] if resident.home_index < 0 else world.path_graph.get_closest_point(resident.stroll_anchor)
		resident.route = world.path_graph.get_point_path(world.path_graph.get_closest_point(resident.position), home_id)
		resident.route.append(resident.stroll_anchor)
		resident.stroll_when_arrived = true
	resident_greeting.clear()


# Reservations live on the existing actor, so removal/Mock reset cannot leave stale owners.
func configure_resident_home(resident, expanded: bool) -> void:
	if orca_residents.get(world.house_interior.occupant_key) == resident:
		world.house_interior.exit(world.house_interior.occupant_key)
	resident.home_interior = world.house_interior
	resident.home_index = -1
	resident.stroll_bounds = world.ZONE_INFO["hamlet"]["bounds"].grow(-24.0)
	resident.stroll_anchor = (world.ZONES["hamlet"] + resident.placement_offset).clamp(resident.stroll_bounds.position, resident.stroll_bounds.end)
	if not expanded:
		return
	var occupied := []
	for existing in orca_residents.values():
		if existing != resident and existing.home_index >= 0:
			occupied.append(existing.home_index)
	var homes: Array = world.DISTRICT_CANDIDATE.zone_info.outer_living.homeOffsets
	for index in range(homes.size()):
		if occupied.has(index):
			continue
		resident.home_index = index
		resident.stroll_anchor = world.ZONES.outer_living + homes[index] + Vector2(0, 60)
		resident.stroll_bounds = Rect2(resident.stroll_anchor - Vector2(65, 10), Vector2(130, 80))
		return


func relocate_resident_homes(expanded: bool) -> void:
	for key in orca_residents:
		var resident = orca_residents[key]
		var record: Dictionary = world.registry.records.get(key, {})
		if record.get("connectionStatus") != "connected" or record.get("worldRole") != "resident" or record.get("lifecycle") in ["completed", "failed", "interrupted"] or resident.passage_phase == "departing":
			continue
		if (expanded and resident.home_index >= 0) or (not expanded and resident.home_index < 0):
			continue
		configure_resident_home(resident, expanded)
		if expanded and resident.home_index < 0:
			continue
		world.riverside.cancel_key(key)
		world.district_rest.cancel_key(key)
		if resident_greeting.get("child", "") == key:
			end_resident_greeting()
		resident.set_foraging(false)
		resident.set_strolling(false)
		resident.stroll_when_arrived = false
		resident.route.clear()
		resident.passage_route = world.path_graph.get_point_path(world.path_graph.get_closest_point(resident.position), world.path_graph.get_closest_point(resident.stroll_anchor))
		resident.passage_route.append(resident.stroll_anchor)
		resident.passage_phase = "relocating"
		resident.passage_paused = false
		resident.status_label.text = "임시 주민 · 이사 (게임)"


# Existing hamlet entry points and resident AStar graph are the only route source.
# Validate each segment against the same baked-navigation obstacle clearance.
func resident_passage(position: Vector2, arriving: bool) -> PackedVector2Array:
	if world.path_graph.get_point_count() == 0:
		return PackedVector2Array()
	for entry: Vector2 in world.ZONE_INFO["hamlet"].get("entryPoints", []):
		var start := entry if arriving else position
		var destination := position if arriving else entry
		var passage: PackedVector2Array = world.path_graph.get_point_path(world.path_graph.get_closest_point(start), world.path_graph.get_closest_point(destination))
		if passage.is_empty():
			continue
		passage.insert(0, start)
		passage.append(destination)
		var safe := true
		for index in range(passage.size()):
			if not Rect2(Vector2(8, 8), Vector2(world.world_size) - Vector2(16, 16)).has_point(passage[index]):
				safe = false
				break
			var previous: Vector2 = passage[maxi(0, index - 1)]
			var segment: Vector2 = passage[index] - previous
			for obstacle in world.blocking_props:
				var t := clampf((obstacle - previous).dot(segment) / maxf(segment.length_squared(), 0.001), 0.0, 1.0)
				if obstacle.distance_to(previous + segment * t) < 63.0:
					safe = false
					break
		if safe:
			return passage
	return PackedVector2Array()


func remove_resident(key: String) -> void:
	world.house_interior.exit(key)
	world.riverside.cancel_key(key)
	world.district_rest.cancel_key(key)
	if resident_greeting.get("child", "") == key:
		end_resident_greeting()
	if world.monitor_panel.selected_key == key:
		world.camera_director.follow_selected = false
		world.monitor_panel.follow_button.set_pressed_no_signal(false)
	orca_residents[key].set_foraging(false)
	orca_residents[key].queue_free()
	orca_residents.erase(key)


func on_resident_passage_finished(phase: String, key: String) -> void:
	if not orca_residents.has(key):
		return
	if phase == "departing":
		remove_resident(key)
	else:
		var record: Dictionary = world.registry.records[key]
		update_orca_resident(key, String(record.get("lifecycle", "running")), String(record.get("currentActivity", "unknown")))


func update_orca_resident(key: String, lifecycle: String, activity: String) -> void:
	if world.house_interior.owns(key):
		if world.house_interior.eligible(key):
			return
		world.house_interior.exit(key)
	if world.riverside.owns(key):
		if world.riverside.eligible(key):
			return
		world.riverside.cancel_key(key)
	if world.district_rest.owns(key):
		if world.district_rest.eligible(key):
			return
		world.district_rest.cancel_key(key)
	world.registry.records[key]["characterName"] = "임시 주민"
	if lifecycle in ["completed", "failed", "interrupted"] or (world.registry.records[key].get("provider") == "claude" and world.registry.records[key].get("lastEvent") == "session_end"):
		if orca_residents.has(key):
			var resident = orca_residents[key]
			if lifecycle not in ["failed", "interrupted"]:
				if resident.passage_phase == "departing":
					resident.passage_paused = false
					return
				if resident_greeting.get("child", "") == key:
					end_resident_greeting()
				resident.set_foraging(false)
				resident.set_strolling(false)
				var departure := resident_passage(resident.position, false)
				if not departure.is_empty():
					resident.passage_phase = "departing"
					resident.passage_paused = false
					resident.passage_route = departure
					resident.status_label.text = "임시 주민 · 퇴장 (게임)"
					return
			remove_resident(key)
		return
	if not orca_residents.has(key):
		var resident := TEMPORARY_RESIDENT.new()
		var occupied := []
		for existing in orca_residents.values():
			occupied.append(existing.placement_index)
		while occupied.has(resident.placement_index):
			resident.placement_index += 1
		resident.placement_offset = Vector2((resident.placement_index % 5 - 2) * 36, int(resident.placement_index / 5.0) * 32)
		configure_resident_home(resident, world.expanded_map and not world.pending_existing_map)
		var arrival := resident_passage(resident.stroll_anchor, true)
		if arrival.is_empty():
			resident.free()
			return
		resident.position = arrival[0]
		resident.zone_name = "hamlet"
		resident.passage_phase = "arriving"
		resident.passage_route = arrival
		resident.passage_finished.connect(on_resident_passage_finished.bind(key))
		world.add_child(resident)
		resident.ground_motion.connect(world.movement_dust.record_motion)
		orca_residents[key] = resident
	var resident = orca_residents[key]
	if resident.passage_phase == "departing":
		return
	if resident.passage_phase in ["arriving", "relocating"]:
		resident.passage_paused = false
		resident.status_label.text = "임시 주민 · 입장 (게임)"
		return
	var confirmed_resource: bool = lifecycle == "running" and (activity == "researching" or (activity in ["coding", "testing", "debugging", "planning"] and world.registry.records[key].get("provider") == "orca")) and world.registry.records[key].get("worldRole") == "resident" and world.registry.records[key].get("connectionStatus") == "connected" and not world.registry.records[key].get("orcaRequiresAction", false)
	var resource_zone := "meadow" if activity == "coding" else "exam" if activity == "testing" else "battle" if activity == "debugging" else "study" if activity == "planning" else "forest"
	resident.set_foraging(confirmed_resource, world.interactions[resource_zone], world.path_graph, world.zone_ids[resource_zone], activity)
	if confirmed_resource:
		resident.zone_name = resource_zone
		resident.status_label.text = "주민 · 잡초 뽑기 (게임)" if activity == "coding" else "주민 · 시험 필기 (게임)" if activity == "testing" else "주민 · 토벌 (게임)" if activity == "debugging" else "주민 · 독서 (게임)" if activity == "planning" else "주민 · 채집 (게임)"
		return
	var zone_name: String = "hamlet" if lifecycle == "waiting" or activity in ["unknown", "idle", "waiting_approval"] else world.STATE_ZONES[activity]
	resident.status_label.text = "임시 주민 · " + ("조치 필요" if lifecycle == "waiting" else "상태 미확인" if activity == "unknown" else world.STATE_LABELS[world.STATES.find(activity)])
	var neutral: bool = lifecycle == "running" and activity in ["unknown", "idle"]
	if resident.greeting_active and neutral:
		return
	# Returning from a work zone uses the existing route before local strolling resumes.
	if not neutral:
		resident.set_strolling(false)
	var indoor_return: bool = neutral and activity == "idle" and resident.home_index == 0 and world.expanded_map and not world.pending_existing_map and not world.registry.records[key].get("orcaRequiresAction", false)
	if indoor_return:
		resident.set_strolling(false)
	resident.stroll_when_arrived = neutral and not indoor_return
	if neutral and not indoor_return and resident.zone_name == "hamlet" and resident.route.is_empty() and resident.position.distance_to(resident.stroll_anchor) <= 70.0:
		resident.set_strolling(true)
	if resident.strolling:
		return
	var destination: Vector2 = resident.stroll_anchor if zone_name == "hamlet" else world.ZONES[zone_name] + resident.placement_offset
	if resident.zone_name == zone_name and (not resident.route.is_empty() or resident.position.distance_to(destination) < 1.0):
		return
	resident.zone_name = zone_name
	var destination_id: int = world.zone_ids[zone_name]
	if zone_name == "hamlet" and resident.home_index >= 0:
		destination_id = world.path_graph.get_closest_point(destination)
	resident.route = world.path_graph.get_point_path(world.path_graph.get_closest_point(resident.position), destination_id)
	resident.route.append(destination)


func disconnect_live_resident(key: String) -> void:
	world.house_interior.exit(key)
	world.riverside.cancel_key(key)
	world.district_rest.cancel_key(key)
	if not orca_residents.has(key):
		return
	orca_residents[key].passage_paused = true
	orca_residents[key].set_foraging(false)
	orca_residents[key].set_strolling(false)
	orca_residents[key].route = PackedVector2Array()
	orca_residents[key].status_label.text = "임시 주민 · 연결 끊김"
