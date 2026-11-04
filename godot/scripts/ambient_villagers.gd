extends Node2D

const RoutePlanner := preload("res://scripts/route_planner.gd")
const StrollVarietyRules := preload("res://scripts/rules/stroll_variety_rules.gd")
const Actor := preload("res://scripts/ambient_villager_actor.gd")
const DATA_PATH := "res://data/ambient_villagers.json"
var world
var actors: Array[Node2D] = []
var data := {}
var circuits := {}
var destinations := {}
var claimed: Array = []
var map_ready_after_frame := 0
var pending_spawns := {}
var prop_targets := {}
var visiting := {} # actor -> venue id (venue_visits.gd mob guest): no new roam leg, no event pick while others are free


func configure(p_world) -> void:
	world = p_world
	set_process(false)
	z_index = -1 # Background art stays behind core bodies and their important labels.
	data = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	on_map_changed()


func on_map_changed() -> void:
	map_ready_after_frame = Engine.get_physics_frames() + 1
	for actor in claimed.duplicate():
		release_observer(actor)
	for actor in visiting.keys():
		release_from_visit(actor)
	var count := 4 if world.expanded_map else 2
	while actors.size() > count:
		var actor: Node2D = actors.pop_back()
		circuits.erase(actor)
		destinations.erase(actor)
		pending_spawns.erase(actor)
		actor.queue_free()
	# The navigation map synchronizes on the next physics frame. Spawn/routes wait for it.
	for actor in actors:
		actor.assign_route(PackedVector2Array())
		actor.interaction_target = Vector2.INF
		actor.interaction_prop = null
		actor.interacting = false
	circuits.clear()
	prop_targets.clear()


func _process(delta: float) -> void:
	if world == null or Engine.get_physics_frames() <= map_ready_after_frame:
		return
	var map: RID = world.navigation_region.get_navigation_map()
	if NavigationServer2D.map_get_iteration_id(map) == 0:
		return
	var count := 4 if world.expanded_map else 2
	for index in range(count):
		if index >= actors.size():
			var actor := Actor.new()
			actor.name = "AmbientVillager%d" % (index + 1)
			add_child(actor)
			var art: Dictionary = data.art.duplicate(true)
			var manifest_path := String(data.residents[index].get("art_manifest", ""))
			if not manifest_path.is_empty():
				var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(manifest_path))
				var animations := {}
				for animation in manifest.animations:
					var paths := []
					for filename in manifest.animations[animation].frames:
						paths.append(manifest_path.get_base_dir().path_join(filename))
					animations[animation] = paths
				art.animations = animations
				art.status = manifest.status
				art.foot_pivot = manifest.foot_pivot
			actor.configure_art(art)
			actor.configure_visual_variant(data.residents[index])
			actor.travel_speed *= 0.92 + 0.06 * index # residents walk at slightly different paces
			actors.append(actor)
			pending_spawns[actor] = true
		var actor = actors[index]
		# Only our never-placed actors retry a blocked spawn. Existing hidden actors,
		# event observers and externally assigned routes keep their current intent.
		if pending_spawns.has(actor) and (actor.observing or actor.position != Vector2.ZERO or not actor.route.is_empty()):
			pending_spawns.erase(actor)
		if not circuits.has(actor) or (pending_spawns.has(actor) and circuits[actor].is_empty()):
			var definition: Dictionary = data.residents[index]
			var zone: String = definition.zone
			var entry: Vector2 = world.ZONE_INFO[zone].get("roadEntry", world.ZONES[zone])
			var points := PackedVector2Array()
			for offset in definition.offsets:
				var point := safe_point(entry + Vector2(offset[0], offset[1]))
				if point != Vector2.INF:
					points.append(point)
			# Keep spawn eligibility local; additional destinations must not bypass it.
			if not points.is_empty():
				for visit_zone in definition.get("visit_zones", []):
					if not world.zone_ids.has(visit_zone):
						continue
					var road: Vector2 = world.ZONE_INFO[visit_zone].get("roadEntry", world.ZONES[visit_zone])
					for offset in [Vector2(65, 65), Vector2(-65, 65), Vector2(65, -65)]:
						var visit := safe_point(road + offset)
						if visit != Vector2.INF:
							points.append(visit)
							break
				var prop_start := points.size()
				# Only instantiated props and occupied furniture tiles are real scene objects.
				for prop in world.get_children():
					if prop.get_script() == preload("res://scripts/village_prop.gd") and prop.kind in ["bush", "flower_bush", "tree", "rock", "log"]:
						add_prop_destination(points, prop.global_position, prop.kind, prop)
				var furniture: TileMapLayer = world.get_node("VillageTileBackground").furniture_layer
				for cell in furniture.get_used_cells():
					add_prop_destination(points, furniture.to_global(furniture.map_to_local(cell)), "bench")
				# Every resident shares the same prop list; start each at a different prop so they spread out.
				var props := points.slice(prop_start)
				var shift := floori(float(props.size() * index) / count)
				points = points.slice(0, prop_start) + props.slice(shift) + props.slice(0, shift)
			circuits[actor] = points
			destinations[actor] = 0
			if points.is_empty():
				if pending_spawns.has(actor):
					actor.hide()
				continue
			if pending_spawns.has(actor):
				var spawn := Vector2.INF
				for point in points:
					var occupied := false
					for other in actors:
						if other != actor and other.is_visible_in_tree() and other.position.distance_to(point) < 54.0:
							occupied = true
							break
					if not occupied:
						spawn = point
						break
				if spawn == Vector2.INF:
					actor.hide()
					continue
				actor.position = spawn
				actor.pause_remaining = 1.0 + index * 1.0
				actor.show()
				pending_spawns.erase(actor)
		if not actor.is_visible_in_tree() or actor.observing:
			actor.tick(delta)
			continue
		var nearby: Node2D
		for core in world.agents + world.resident_manager.orca_residents.values():
			var clearance := 156.0 if actor.yield_target != Vector2.INF else 112.0
			if is_instance_valid(core) and core.is_visible_in_tree() and actor.global_position.distance_to(core.global_position) < clearance:
				nearby = core
				break
		var other_mob: Node2D
		if nearby == null:
			for other in actors:
				if other == actor or not other.is_visible_in_tree():
					continue
				var clearance := 116.0 if actor.yield_target != Vector2.INF else 78.0
				if actor.global_position.distance_to(other.global_position) < clearance:
					other_mob = other
					break
		# Higher-index background residents step aside; the other keeps its route.
		# Only one side yields, so two walkers cannot mirror each other into a deadlock.
		if nearby == null and other_mob != null and actors.find(actor) > actors.find(other_mob):
			if actor.yield_target == Vector2.INF:
				var forward: Vector2 = actor.velocity.normalized()
				if forward == Vector2.ZERO and actor.route_index < actor.route.size():
					forward = actor.global_position.direction_to(actor.route[actor.route_index])
				if forward == Vector2.ZERO:
					forward = actor.global_position.direction_to(other_mob.global_position)
				var away: Vector2 = actor.global_position.direction_to(other_mob.global_position) * -1.0
				for offset in [forward.rotated(PI * 0.5) * 48.0, forward.rotated(-PI * 0.5) * 48.0, forward.rotated(PI * 0.5) * 72.0, forward.rotated(-PI * 0.5) * 72.0, away * 72.0]:
					var requested: Vector2 = actor.global_position + offset
					# A brief sidestep may pass near an empty work point; visible workers still have 96px clearance.
					var point := safe_point(requested, 44.0)
					if point != Vector2.INF and point.distance_to(requested) < 12.0 and point.distance_to(other_mob.global_position) > 52.0:
						actor.yield_target = point
						break
			# No side-step: keep the route. Bodies still collide, and the actor's blocked-leg check
			# breaks a face-off; pausing here left two residents waiting on each other for minutes.
		elif nearby != null and actor.yield_target == Vector2.INF:
			var away: Vector2 = (actor.global_position - nearby.global_position).normalized()
			if away == Vector2.ZERO:
				away = Vector2.RIGHT
			for offset in [away * 90.0, away.rotated(PI * 0.5) * 90.0, away.rotated(-PI * 0.5) * 90.0]:
				var point := safe_point(actor.global_position + offset)
				if point != Vector2.INF and point.distance_to(nearby.global_position) > 100.0:
					actor.yield_target = point
					break
			# No side-step: keep walking (core bodies never collide with residents). Pausing here
			# froze a resident for as long as a core stood at its work spot.
		elif nearby == null and other_mob == null:
			actor.yield_target = Vector2.INF
		if actor.route.is_empty() and actor.pause_remaining <= 0.0 and not world.pending_existing_map and not visiting.has(actor):
			var points: PackedVector2Array = circuits[actor]
			if not points.is_empty():
				# Every hop is 1 or 2 stops ahead (deterministic per walker) so circuits do not repeat in one fixed order; pending_existing_map and tiny circuits keep the old +1.
				var hops := int(actor.get_meta("circuit_hops", 0))
				actor.set_meta("circuit_hops", hops + 1)
				var step := 1 if world.pending_existing_map or points.size() < 4 else 1 + hash([String(actor.name), hops]) % 2
				destinations[actor] = (int(destinations[actor]) + step) % points.size()
				var destination: Vector2 = points[destinations[actor]]
				var prop: Dictionary = prop_targets.get(destination, {})
				actor.interaction_target = prop.get("position", Vector2.INF)
				actor.interaction_kind = prop.get("kind", "")
				actor.interaction_prop = prop.get("node")
				var route := RoutePlanner.plan_to(world.path_graph, actor.global_position, destination, RoutePlanner.stroll_seed(world, actor))
				route.append(destination)
				var variety := stroll_variety(actor, route)
				actor.assign_route(variety.route)
				actor.look_around(variety.look)
		actor.tick(delta)


func add_prop_destination(points: PackedVector2Array, position: Vector2, kind: String, node: Node2D = null) -> void:
	if in_booth(position, 0.0):
		return # furniture painted over by a shop booth is not a visible seat
	var map: RID = world.navigation_region.get_navigation_map()
	for offset in [Vector2(0, 90), Vector2(90, 0), Vector2(-90, 0), Vector2(0, -90)]:
		var requested: Vector2 = position + offset
		var approach := safe_point(requested)
		if approach == Vector2.INF or approach.distance_to(requested) > 8.0 or safe_point(approach + Vector2(0, 4)) == Vector2.INF:
			continue
		var blocked := false
		for obstacle in world.blocking_props:
			if approach.distance_to(obstacle) < 75.0:
				blocked = true
				break
		if blocked or NavigationServer2D.map_get_path(map, approach, position + offset * 1.4, true).is_empty():
			continue
		points.append(approach)
		prop_targets[approach] = {"position": position, "kind": kind, "node": node}
		return


# Stroll walks only (cast waiting roam, mob circuits): the route with a per-trip sideways lane offset and an
# optional look-around stop (StrollVarietyRules). An offset point is dropped unless it stays on the mesh (8 px,
# props are mesh holes), outside booths (+20 px) and in the same zone rectangles. The destination never moves.
# While the legacy map is pending nothing varies, like RoutePlanner.stroll_seed.
func stroll_variety(walker: Node2D, route: PackedVector2Array) -> Dictionary:
	if world.pending_existing_map:
		return {"route": route, "look": {}}
	var trip := int(walker.get_meta("stroll_trips", 0))
	walker.set_meta("stroll_trips", trip + 1)
	var seed := hash([String(walker.name), "stroll", trip]) & 0x7fffffff
	var map: RID = world.navigation_region.get_navigation_map()
	if NavigationServer2D.map_get_iteration_id(map) == 0:
		return {"route": route, "look": {}} # the mesh is not synchronized yet: a closest-point query would fail
	var offsets := StrollVarietyRules.lane_offsets(route, walker.global_position, seed)
	var varied := route.duplicate()
	for index in range(route.size()):
		var moved: Vector2 = route[index] + offsets[index]
		if offsets[index] != Vector2.ZERO and NavigationServer2D.map_get_closest_point(map, moved).distance_to(moved) <= 8.0 and not in_booth(moved, 20.0) and not StrollVarietyRules.crosses_zone_edge(route[index], moved, world.ZONE_INFO):
			varied[index] = moved
	return {"route": varied, "look": StrollVarietyRules.look_pause(varied, walker.global_position, seed)}


func safe_point(point: Vector2, work_clearance: float = 76.0) -> Vector2:
	var map: RID = world.navigation_region.get_navigation_map()
	var candidate := NavigationServer2D.map_get_closest_point(map, point)
	if not Rect2(Vector2(24, 24), Vector2(world.world_size) - Vector2(48, 48)).has_point(candidate):
		return Vector2.INF
	for zone in ["central", "battle"]:
		if world.ZONE_INFO[zone].bounds.grow(36.0).has_point(candidate):
			return Vector2.INF
	for objects in world.interactions.values():
		for object in objects:
			if candidate.distance_to(object.action_position) < work_clearance:
				return Vector2.INF
	for staff in world.LAYOUT.staff:
		if candidate.distance_to(staff.position) < 90.0:
			return Vector2.INF
	if in_booth(candidate, 20.0): # half a body clear of the booth wall
		return Vector2.INF
	for info in world.ZONE_INFO.values():
		for entrance in info.get("entryPoints", []):
			if candidate.distance_to(entrance) < 54.0:
				return Vector2.INF
	for core in world.agents + world.resident_manager.orca_residents.values():
		if is_instance_valid(core) and core.is_visible_in_tree() and candidate.distance_to(core.global_position) < 96.0:
			return Vector2.INF
	return candidate


# Shop booth art (district_scenery.json) covers its rect; residents neither stop inside nor crowd its front.
func in_booth(point: Vector2, margin: float) -> bool:
	var scenery = world.get_node_or_null("DistrictScenery")
	if scenery == null:
		return false
	for booth in scenery.booths:
		if booth.rect.grow(margin).has_point(point):
			return true
	return false


func has_actor(actor: Node2D) -> bool:
	return is_instance_valid(actor) and actors.has(actor)


# limit > 1 only for one event that stages several residents together (world_events.json V17).
func claim_observer(origin: Vector2, max_distance: float, limit: int = 1) -> Node2D:
	claimed = claimed.filter(func(actor): return is_instance_valid(actor))
	if claimed.size() >= limit:
		return null
	var nearest: Node2D
	var distance := max_distance
	# Strolling temporary residents (same actor base) may watch too; work, passage and greetings keep them.
	var audience: Array = actors.duplicate()
	var residents: Array = world.resident_manager.orca_residents.values() if world != null and world.get("resident_manager") != null else []
	for resident in residents:
		if is_instance_valid(resident) and resident.strolling and resident.passage_phase.is_empty() and not resident.greeting_active and not resident.foraging_enabled:
			audience.append(resident)
	# A visiting resident watches only when no free one is in range; then the event wins and the visit ends.
	for allow_visitors in [false, true]:
		for actor in audience:
			var current_distance: float = actor.global_position.distance_to(origin)
			if actor.is_visible_in_tree() and actor.yield_target == Vector2.INF and current_distance <= distance and not claimed.has(actor) and visiting.has(actor) == allow_visitors:
				nearest = actor
				distance = current_distance
		if nearest != null:
			break
	if nearest != null:
		release_from_visit(nearest)
		claimed.append(nearest)
		nearest.observing = true
		nearest.observer_origin = origin
		nearest.velocity = Vector2.ZERO
		nearest.face_toward(origin)
		nearest.update_visual()
	return nearest


func release_observer(actor: Node2D) -> void:
	if not claimed.has(actor):
		return
	claimed.erase(actor)
	if is_instance_valid(actor):
		actor.observing = false
		actor.update_visual()


# Venue mob guest (venue_visits.gd): a free strolling resident walks to target on the road graph. Refused while it
# watches an event, reacts to a prop, steps aside, waits to spawn or is hidden.
func claim_for_visit(actor: Node2D, venue_id: String, target: Vector2) -> bool:
	if not has_actor(actor) or visiting.has(actor) or claimed.has(actor) or actor.observing or actor.interacting or actor.yield_target != Vector2.INF or pending_spawns.has(actor) or not actor.is_visible_in_tree():
		return false
	visiting[actor] = venue_id
	actor.interaction_target = Vector2.INF
	actor.interaction_prop = null
	actor.pause_remaining = 0.0
	var route := RoutePlanner.plan_to(world.path_graph, actor.global_position, target, RoutePlanner.stroll_seed(world, actor))
	route.append(target)
	actor.assign_route(route)
	return true


# Inside a venue (enter): hidden and out of other residents' way (layer 8 is what they collide with).
func set_visit_inside(actor: Node2D, inside: bool) -> void:
	actor.visible = not inside
	actor.collision_layer = 0 if inside else 8
	actor.velocity = Vector2.ZERO


# Back to strolling where it stands (at the door when it was inside); the next leg starts within a second.
func release_from_visit(actor: Node2D) -> void:
	if not visiting.has(actor):
		return
	visiting.erase(actor)
	if is_instance_valid(actor):
		set_visit_inside(actor, false)
		actor.pose_animation = ""
		actor.assign_route(PackedVector2Array())
		actor.pause_remaining = minf(actor.pause_remaining, 1.0)
