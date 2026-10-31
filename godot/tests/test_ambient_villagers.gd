extends SceneTree

const Ambient := preload("res://scripts/ambient_villagers.gd")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	var world = main.get_node("World")
	world.map_settings_path = "/private/tmp/ambient-map-fixture-%d.cfg" % OS.get_process_id()
	root.add_child(main)
	world.live_bridge.set_process(false)
	world.set_process(false)
	for _frame in range(7):
		await physics_frame
	world.cast.set_process(false)
	for core in world.agents:
		core.set_physics_process(false)
		core.set_process(false)
		core.hide()
	var ambient = world.get_node_or_null("AmbientVillagers")
	if ambient == null:
		ambient = Ambient.new()
		ambient.name = "AmbientVillagers"
		world.add_child(ambient)
		ambient.configure(world)
	var original_records: Dictionary = world.registry.records.duplicate(true)
	var original_agents: int = world.agents.size()
	var reservations := {}
	for objects in world.interactions.values():
		for object in objects:
			reservations[object] = object.reserved_by
	# Production startup may temporarily have both clearings occupied. Do not
	# refresh the map to make this pass: the never-placed residents must retry themselves.
	for index in range(2):
		var definition: Dictionary = ambient.data.residents[index]
		var entry: Vector2 = world.ZONE_INFO[definition.zone].roadEntry
		var offset: Array = definition.offsets[0]
		world.agents[index].position = entry + Vector2(offset[0], offset[1])
		world.agents[index].show()
	for _frame in range(3):
		await physics_frame
		ambient._process(1.0 / 60.0)
	_check(ambient.actors.size() == 2 and ambient.pending_spawns.size() == 2, "temporarily blocked startup keeps two unplaced pending residents")
	for actor in ambient.actors:
		_check(not actor.visible and actor.position == Vector2.ZERO and actor.route.is_empty(), "blocked new resident stays unplaced without route or reservation")
	for index in range(2):
		world.agents[index].hide()
	for _frame in range(3):
		await physics_frame
		ambient._process(1.0 / 60.0)
	_check(ambient.pending_spawns.is_empty() and ambient.actors[0].visible and ambient.actors[1].visible, "unplaced residents recover when startup blockage clears without map_changed")
	var externally_hidden = ambient.actors[1]
	externally_hidden.hide()
	var external_route := PackedVector2Array([externally_hidden.position + Vector2(0, 100)])
	externally_hidden.assign_route(external_route)
	ambient._process(0.0)
	_check(not externally_hidden.visible and externally_hidden.route == external_route, "spawn recovery does not restore existing hidden actors or replace their routes")
	externally_hidden.show()
	_check(ambient.actors.size() == 2 and not ambient.is_processing(), "base count two with world-owned process")
	var active_zones := {}
	for index in range(ambient.actors.size()):
		var actor = ambient.actors[index]
		_check(ambient.has_actor(actor) and not ambient.has_actor(world.agents[0]), "ambient identity excludes core cast")
		_check(actor.get_child_count() == 3 and not actor.is_in_group("village_agents"), "anonymous actor has no name/status widgets or cast membership")
		_check(actor.directional_frames_available and actor.art_status in ["temporary8dirCandidate", "unapproved_temporary_candidate"], "eight-direction frames remain explicitly temporary candidates")
		_check(not ambient.circuits[actor].is_empty(), "life circuit has safe usable points")
		active_zones[ambient.data.residents[index].zone] = true
		_check(actor.sprite.scale == Vector2.ONE and actor.sprite.position == Vector2(0, -48), "normalized frames keep one runtime scale and common foot pivot")
	_check(active_zones.size() == 2, "base residents occupy different life areas")
	_check(ambient.actors[1].art_status == "unapproved_temporary_candidate" and ambient.actors[1].sprite.sprite_frames.get_frame_count("walk_E") == 4, "pointed-ear candidate uses distinct eight-direction walk art")
	var pointed = ambient.actors[1]
	var pointed_manifest_path: String = ambient.data.residents[1].art_manifest
	var pointed_manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(pointed_manifest_path))
	for direction in pointed.DIRECTIONS:
		var pointed_walk: String = "walk_" + direction
		var frame_paths: Array = pointed_manifest.animations[pointed_walk].frames
		var frame_hashes := {}
		_check(pointed.sprite.sprite_frames.get_frame_count(pointed_walk) == 4, "pointed-ear walk has four runtime frames: " + direction)
		for frame_index in range(4):
			var frame_path := pointed_manifest_path.get_base_dir().path_join(frame_paths[frame_index])
			frame_hashes[FileAccess.get_sha256(frame_path)] = true
			_check(pointed.sprite.sprite_frames.get_frame_texture(pointed_walk, frame_index).get_size() == Vector2(160, 160), "pointed-ear frame retains common canvas: " + direction)
		_check(frame_hashes.size() == 4, "pointed-ear walk uses four distinct images: " + direction)
	var actor = ambient.actors[0]
	var walk_start: Vector2 = actor.position
	for _frame in range(100):
		await physics_frame
		ambient._process(0.1)
	_check(actor.position.distance_to(walk_start) > 15.0, "resident actually walks its existing road/navigation route")
	actor.pause_remaining = 0.0
	ambient._process(0.01)
	var saved_route: PackedVector2Array = actor.route.duplicate()
	var saved_position: Vector2 = actor.position
	var observer = ambient.claim_observer(actor.position + Vector2(25, 0), 80.0)
	_check(observer == actor and ambient.claim_observer(actor.position, 100.0) == null, "only one already-near observer may be claimed")
	for _frame in range(8):
		await physics_frame
		ambient._process(0.1)
	_check(actor.position == saved_position and actor.route == saved_route and actor.facing == "E", "observer looks toward origin without moving or losing route")
	_check(actor.sprite.visible and actor.sprite.animation == "idle_E", "observer uses the actual idle frame facing its subject")
	ambient.release_observer(actor)
	_check(not actor.observing and actor.route == saved_route, "release resumes saved walk/rest state")
	_check(ambient.claim_observer(Vector2(-10000, -10000), 30.0) == null, "distant observers are never summoned")
	var core = world.agents[0]
	core.position = actor.position + Vector2(-48, 0)
	core.show()
	actor.pause_remaining = 0.0
	ambient._process(0.1)
	_check(actor.yield_target != Vector2.INF or actor.pause_remaining > 0.0, "core cast receives right of way")
	if actor.yield_target != Vector2.INF:
		_check(ambient.safe_point(actor.yield_target) != Vector2.INF, "yield target avoids slots, counters, entrances and battle")
		var before_yield: float = actor.position.distance_to(core.position)
		for _frame in range(20):
			await physics_frame
			ambient._process(0.1)
		_check(actor.position.distance_to(core.position) > before_yield + 15.0, "yield walks aside instead of teleporting or blocking")
	core.hide()
	ambient._process(0.1)
	_check(actor.yield_target == Vector2.INF, "yield ends after core clears the lane")
	_check(ambient.data.art.approved_asset == false and ambient.data.art.distribution_allowed == false, "candidate use does not imply final approval or distribution")
	var frames: SpriteFrames = actor.sprite.sprite_frames
	for direction in actor.DIRECTIONS:
		var walk: String = "walk_" + direction
		var idle: String = "idle_" + direction
		var manifest_path: String = ambient.data.art.source_manifests[direction]
		var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(manifest_path))
		_check(frames.get_frame_count(walk) == 4 and frames.get_frame_count(idle) == 1 and frames.get_animation_speed(walk) == 5.0, "actual four-frame walk and single-frame idle loaded: " + direction)
		for index in range(4):
			var texture := frames.get_frame_texture(walk, index)
			var path: String = ambient.data.art.animations[walk][index]
			_check(texture.get_size() == Vector2(160, 160) and FileAccess.get_sha256(path) == manifest.frames[index].sha256, "runtime frame retains source-manifest image: " + direction + str(index))
		if direction in ["W", "NW", "SW"]:
			var source: String = {"W": "E", "NW": "NE", "SW": "SE"}[direction]
			_check(manifest.mirrored_from == source and manifest.independent_direction_art == false, "mirrored provenance retained: " + direction)
		var moving_frames := {}
		actor.velocity = Vector2(44, 0)
		actor.facing = direction
		actor.update_visual()
		for _frame in range(55):
			await physics_frame
			moving_frames[actor.sprite.frame] = true
		_check(moving_frames.size() == 4 and actor.sprite.visible and not actor.unsupported_motion and actor.sprite.animation == walk, "all directional walk frames actually advance: " + direction)
		actor.velocity = Vector2.ZERO
		actor.update_visual()
		await physics_frame
		_check(actor.sprite.visible and actor.sprite.animation == idle and actor.sprite.frame == 0 and actor.sprite.scale == Vector2.ONE, "stationary direction preserves its frame and common scale: " + direction)
	world.map_switcher.apply_map_comparison(true, false)
	ambient.on_map_changed()
	for _frame in range(4):
		await physics_frame
		ambient._process(0.02)
	_check(ambient.actors.size() == 4, "expanded map has at most four residents")
	var variants := {}
	var body_colors := {}
	for resident in ambient.actors:
		_check(not ambient.circuits[resident].is_empty(), "expanded circuits are safe and usable")
		variants[resident.wardrobe.variant] = true
		body_colors[resident.sprite.self_modulate.to_html()] = true
		_check(resident.collision_layer == 8 and resident.collision_mask == 12, "ambient residents collide with props and each other")
	_check(variants.size() == 4, "expanded residents have four distinct visual types")
	_check(body_colors.size() == 4, "expanded residents retain four distinct body colors across walk directions")
	var drooped = ambient.actors[2]
	var drooped_manifest_path: String = ambient.data.residents[2].art_manifest
	var drooped_manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(drooped_manifest_path))
	_check(drooped.art_status == "unapproved_temporary_candidate" and drooped.directional_frames_available, "drooped-ear candidate loads as an unapproved eight-direction resident")
	for direction in drooped.DIRECTIONS:
		var drooped_walk: String = "walk_" + direction
		var hashes := {}
		_check(drooped.sprite.sprite_frames.get_frame_count(drooped_walk) == 4, "drooped-ear walk has four runtime frames: " + direction)
		for filename in drooped_manifest.animations[drooped_walk].frames:
			hashes[FileAccess.get_sha256(drooped_manifest_path.get_base_dir().path_join(filename))] = true
		_check(hashes.size() == 4, "drooped-ear walk uses four distinct images: " + direction)
	_check(FileAccess.get_sha256(drooped_manifest_path.get_base_dir().path_join("walk_S_00.png")) != FileAccess.get_sha256(pointed_manifest_path.get_base_dir().path_join("walk_S_00.png")), "pointed and drooped ears use different source art")
	var kept: Node2D = ambient.actors[0]
	ambient.claim_observer(kept.position, 5.0)
	world.map_switcher.apply_map_comparison(false, false)
	ambient.on_map_changed()
	for _frame in range(4):
		await physics_frame
		ambient._process(0.02)
	_check(ambient.actors.size() == 2 and ambient.actors[0] == kept and not kept.observing, "map shrink removes expansion extras and releases observers")
	_check(world.registry.records == original_records and world.agents.size() == original_agents, "ambient life never changes real records or cast count")
	for object in reservations:
		_check(object.reserved_by == reservations[object], "ambient life never reserves a work/rest slot")
	main.free()
	print("AMBIENT VILLAGERS %s: base 2 / expanded 4, isolated identity/registry/reservations, nearby observer claim/release, core yield, map changes, temporary eight-direction frames/idle/provenance/common scale; GUI/Live NOT_TESTED" % ("PASS" if failures == 0 else "FAIL"))
	quit(1 if failures else 0)


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("AMBIENT VILLAGERS FAIL: " + message)
