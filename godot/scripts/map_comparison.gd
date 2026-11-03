extends Node

const RoutePlanner := preload("res://scripts/route_planner.gd")

# Base and expanded village map selection.
# Shrinking waits until every actor walked back inside the base bounds (`tick_pending_shrink`).
# The shared state (`expanded_map`, `pending_existing_map`, `world_size`, `map_settings_path`, `map_comparison` widget) stays on the world.
var world


func actors_inside_existing() -> bool:
	var bounds := Rect2(Vector2(16, 16), Vector2(world.WORLD_SIZE) - Vector2(32, 32))
	for resident in world.resident_manager.orca_residents.values():
		if resident.home_index >= 0 or resident.passage_phase == "relocating":
			return false
	for actor in world.agents + world.resident_manager.orca_residents.values():
		if not bounds.has_point(actor.position):
			return false
	return true


func set_map_comparison(expanded: bool, persist_choice: bool = false) -> void:
	if world.world_events != null:
		world.world_events.cancel_all("map_changed")
	if not expanded and is_instance_valid(world.explorer.actor) and world.explorer.actor.position.x >= world.WORLD_SIZE.x - 16:
		world.explorer.stop()
	if persist_choice:
		var settings := ConfigFile.new()
		settings.set_value("village", "map", "expanded_candidate" if expanded else "base")
		if settings.save(world.map_settings_path) != OK:
			push_warning("지도 선택을 로컬 설정에 저장하지 못했습니다.")
	world.pending_existing_map = false
	if expanded == world.expanded_map:
		if expanded:
			world.resident_manager.relocate_resident_homes(true)
		return
	if not expanded and (not world.district_rest.visit.is_empty() or not actors_inside_existing()):
		world.pending_existing_map = true
		world.resident_manager.relocate_resident_homes(false)
		if not world.district_rest.visit.is_empty():
			if not Rect2(Vector2(16, 16), Vector2(world.WORLD_SIZE) - Vector2(32, 32)).has_point(world.district_rest.visit.origin):
				world.district_rest.visit.origin = world.ZONES.east_trail
			world.district_rest.return_home()
		return_outside_actors()
		world.status_label.text = "기본 마을로 걸어 돌아온 뒤 지도를 전환합니다."
		return
	apply_map_comparison(expanded)


func return_outside_actors() -> void:
	var bounds := Rect2(Vector2(16, 16), Vector2(world.WORLD_SIZE) - Vector2(32, 32))
	for actor in world.agents + world.resident_manager.orca_residents.values():
		if actor == world.district_rest.visit.get("actor") or bounds.has_point(actor.position):
			continue
		if actor in world.resident_manager.orca_residents.values() and world.registry.records.get(world.resident_manager.orca_residents.find_key(actor), {}).get("connectionStatus") != "connected":
			continue # Disconnected residents stay frozen; shrink waits for reconnection.
		# Preserve an ongoing walk home, including real resident departures.
		if not actor.route.is_empty() and bounds.has_point(actor.route[-1]):
			continue
		if actor in world.resident_manager.orca_residents.values() and not actor.passage_phase.is_empty():
			continue
		var route: PackedVector2Array = RoutePlanner.plan(world.path_graph, actor.position, world.zone_ids.east_trail)
		if actor is CharacterBody2D:
			actor.assign_task(actor.task_state, route)
		else:
			actor.set_strolling(false)
			actor.route = route


func apply_map_comparison(expanded: bool, fit_camera: bool = true) -> void:
	if world.world_events != null:
		world.world_events.cancel_all("map_changed")
	world.pending_existing_map = false
	world.expanded_map = expanded
	world.world_size = world.EXPANDED_SIZE if expanded else world.WORLD_SIZE
	world.ZONES = world.LAYOUT.zones.duplicate(true)
	world.ZONE_INFO = world.LAYOUT.zone_info.duplicate(true)
	world.LINKS = world.LAYOUT.links.duplicate(true)
	if expanded:
		world.ZONES.merge(world.DISTRICT_CANDIDATE.zones)
		world.ZONE_INFO.merge(world.DISTRICT_CANDIDATE.zone_info)
		world.LINKS.append_array(world.DISTRICT_CANDIDATE.links)
		world.district_rest.rest_point.action_position = world.ZONES.outer_living
		world.district_rest.rest_point.position = world.ZONES.outer_living + Vector2(0, -42)
	else:
		world.district_rest.cancel()
	world.world_builder.setup_ground()
	world.world_builder.setup_paths()
	world.world_builder.setup_navigation()
	if world.ambient_villagers != null:
		world.ambient_villagers.on_map_changed()
	if expanded:
		world.resident_manager.relocate_resident_homes(true)
	var scenery = world.get_node("DistrictScenery")
	world.get_node("VillageArt").painted_zones = scenery.active_zones
	world.get_node("VillageArt").painted_booths = scenery.active_booths
	world.get_node("VillageArt").painted_rects = scenery.covered_rects
	world.get_node("VillageArt").configure(world.ZONES, world.world_builder.visible_paths(), world.world_size, world.ZONE_INFO.central.get("requestBoard", {}), world.world_builder.visible_path_roles(), world.ZONE_INFO.central.get("rewardCounter", {}), world.ZONE_INFO)
	world.get_node("VillageTileBackground").painted_zones = scenery.active_zones
	world.get_node("VillageTileBackground").configure(world.ZONES, world.world_builder.visible_paths(), world.world_size, world.ZONE_INFO)
	world.district_rest.visible = expanded
	world.camera.limit_right = world.world_size.x
	world.camera.limit_bottom = world.world_size.y
	world.camera_director.follow_selected = false
	world.camera_director.stop_auto_camera_tour(false)
	world.camera_director.exit_group_camera(false)
	if fit_camera:
		world.camera.position = Vector2(world.world_size) / 2.0
		world.camera.zoom = Vector2.ONE * minf(world.get_viewport_rect().size.x / world.world_size.x, world.get_viewport_rect().size.y / world.world_size.y)
		world.camera.reset_smoothing()
		world.camera.force_update_scroll()
	world.minimap.queue_redraw()
	world.map_comparison.select(1 if expanded else 0)
	world.status_label.text = "지도: %s · %d×%d" % ["확장 마을" if expanded else "기본 마을", world.world_size.x, world.world_size.y]


func tick_pending_shrink() -> void:
	world.resident_manager.relocate_resident_homes(false)
	return_outside_actors()
	if world.district_rest.visit.is_empty() and actors_inside_existing():
		apply_map_comparison(false)
