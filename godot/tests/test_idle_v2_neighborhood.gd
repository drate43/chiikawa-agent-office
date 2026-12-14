extends "res://tests/test_idle_armor_requests_world.gd"

const GrayPasser := preload("res://scripts/idle_game/idle_market_neighbor.gd")
const Mob := preload("res://scripts/idle_game/idle_v2_neighborhood_actor.gd")
const FoldedBookAtlas := "res://assets/candidates/v2_neighborhood_mobs/round_v3/folded_book.png"

var capture_dir := OS.get_temp_dir().path_join("chi-v2-neighborhood-%d" % OS.get_process_id())


func _run() -> void:
	var village := _spawn()
	for mode: String in ["base", "east", "full"]:
		_check(village.set_map_mode(mode), mode + " loads")
		_check(village.background_mobs.is_empty() and village.neighborhood_passers.is_empty()
			and not village.get_children().any(func(n): return n is Mob), "retired anonymous walkers stay out of the new village")
		var passers := village.find_children("*", "Node2D", true, false).filter(func(n): return n is GrayPasser)
		_check(passers.size() == 3 and passers.all(func(n):
			return n.sprite.texture.resource_path in [GrayPasser.FOLDER + n.model.id + "_idle.png",
				GrayPasser.FOLDER + n.model.id + ".png"]) and ["round", "point", "long"].all(func(id):
					return passers.any(func(n): return n.model.id == id)),
			"only gray walkers on " + mode)
		var names: Array = village.resident_nodes.map(func(n): return n.character_id)
		_check(names.size() == 8 and village.roster_catalog.keys().all(func(id): return names.count(id) == 1),
			"each named resident appears once")
		for event in village.world_event_catalog.events:
			_check(not (event.actor is String and event.actor == "mob") and event.get("mob_observer") != "required" and event.get("look_at") != "mob_interacting",
				"no required anonymous participant in " + event.id)
	_check_detail(village)
	_dispose(village)
	village = _spawn()
	preload("res://tests/legacy_neighborhood_fixture.gd").attach(village)
	var actors: Array = village.background_mobs + village.neighborhood_passers
	if not actors.all(func(actor): return actor is Mob) or actors.size() != 4:
		_check(false, "legacy fixture can still load the old four actors")
		_dispose(village)
		quit(1)
		return
	_check_art(village, actors)
	var folded_book: Node2D = village.neighborhood_passers[0]
	var frame: Texture2D = folded_book.sprite.sprite_frames.get_frame_texture("idle_S", 0)
	var expected_atlas := Image.new()
	var loaded := expected_atlas.load_png_from_buffer(FileAccess.get_file_as_bytes(FoldedBookAtlas)) == OK
	_check(folded_book.role.art == "folded_book" and loaded and frame is AtlasTexture
		and frame.atlas.get_image().get_data() == expected_atlas.get_data(),
		"the legacy fixture renders the retired atlas")
	_check(folded_book.sprite.animation == &"routine_SW", "the book opens while the reader is stopped")
	folded_book.sprite.set_frame_and_progress(2, 0.25)
	folded_book.update_visual()
	_check(folded_book.sprite.frame == 2, "updating the stopped reader preserves page-turn progress")
	folded_book.velocity = Vector2.RIGHT * folded_book.travel_speed
	folded_book.facing = "E"
	folded_book.update_visual()
	folded_book.sprite.set_frame_and_progress(2, 0.375)
	folded_book.facing = "NE"
	folded_book.update_visual()
	_check(folded_book.sprite.animation == &"walk_NE" and folded_book.sprite.frame == 2
		and is_equal_approx(folded_book.sprite.frame_progress, 0.375), "the same foot stays planted on a turn")
	folded_book.velocity = Vector2.ZERO
	folded_book.facing = "SW"
	folded_book.update_visual()
	_check_spawn_separation(village, actors)
	var event_actors: Dictionary = village.world_event_adapter._actors
	_check(event_actors.mob == actors[0] and event_actors.mob2 == actors[1]
		and not event_actors.values().has(actors[2]) and not event_actors.values().has(actors[3]),
		"only the original pair hold V17 role IDs")
	for mode: String in ["base", "east", "full"]:
		_dispose(village)
		village = _spawn()
		_check(village.set_map_mode(mode), "%s mode is available" % mode)
		preload("res://tests/legacy_neighborhood_fixture.gd").attach(village)
		_check_routes(village, mode)
	_dispose(village)
	if "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		await _capture()
	print("IDLE V2 NEIGHBORHOOD: %d/%d PASS" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)


func _check_art(village: Node, actors: Array) -> void:
	var masks := {}
	for actor in actors:
		var frames: SpriteFrames = actor.sprite.sprite_frames
		var artwork: String = actor.role.art
		_check(actor.art_status == "original_local_candidate" and actor.directional_frames_available,
			"%s has eight idle and walking directions" % artwork)
		var front := frames.get_frame_texture("idle_S", 0).get_image()
		var mask := PackedByteArray()
		for y in front.get_height():
			for x in front.get_width():
				mask.append(1 if front.get_pixel(x, y).a > 0.6 else 0)
		_check(not masks.values().has(mask), "%s has its own opaque silhouette" % artwork)
		masks[artwork] = mask
		var activity := {}
		for frame in frames.get_frame_count("routine_S"):
			var image := frames.get_frame_texture("routine_S", frame).get_image()
			activity[hash(image.get_data())] = true
			_check(_opaque_sole(image)==81, "%s activity remains grounded" % artwork)
		_check(activity.size()>=3, "%s has distinct handling poses" % artwork)
		var moving_frames := {}
		var grounded_loop: bool = actor.sprite_base_scale == Vector2.ONE and actor.sprite_base_position == Vector2(0, -36)
		for direction: String in Mob.DIRECTIONS:
			var walk := "walk_" + direction
			grounded_loop = grounded_loop and frames.get_animation_loop(walk) \
				and frames.get_frame_count(walk) == 4 and frames.get_animation_speed(walk) == 7.0
			for frame in frames.get_frame_count(walk):
				var image := frames.get_frame_texture(walk, frame).get_image()
				var used := image.get_used_rect()
				grounded_loop = grounded_loop and image.get_size() == Mob.ATLAS_SIZE \
					and used.end.y >= 82 and used.end.y <= image.get_height() \
					and _opaque_sole(image) == 81
				moving_frames[image.get_data().hex_encode().sha256_text()] = true
		_check(grounded_loop, "%s uses a fixed foot pivot and four-frame loop at display scale" % artwork)
		_check(moving_frames.size() >= 24, "%s has distinct direction and stride frames" % artwork)
		_check(village.resident_nodes.all(func(resident): return resident.is_greater_than(actor)),
			"%s draws behind the main cast during an overlap" % artwork)


func _opaque_sole(image: Image) -> int:
	for y in range(image.get_height() - 1, -1, -1):
		for x in image.get_width():
			if image.get_pixel(x, y).a >= 0.63:
				return y
	return -1


func _check_spawn_separation(village: Node, actors: Array) -> void:
	_check(village.resident_nodes.size() == 8 and actors.all(
		func(actor): return not village.resident_nodes.has(actor)),
		"the eight main residents are distinct from the four neighborhood actors")
	var pool = village.world_event_creatures
	var battle: Rect2 = village.map_zones.battle.bounds
	_check(actors.all(func(actor): return not battle.has_point(actor.position)) and pool.actor_facts().is_empty(),
		"daily neighbors start outside the battle clearing and no event creature is visible")
	var planned: Dictionary = pool.prepare("V30", "creature", battle.get_center())
	_check(planned.planned and not planned.visible, "V30 prepares a separate, initially hidden creature")
	var creature: Node2D = pool.spawn("creature")
	_check(is_instance_valid(creature) and not actors.has(creature) and not village.resident_nodes.has(creature)
		and not pool.status("creature").visible, "V30 spawns a separate creature in a hidden state")
	if is_instance_valid(creature):
		creature.show()
	_check(pool.status("creature").visible, "the separate creature is observable when revealed")
	pool.release("creature")
	_check(pool.actor_facts().is_empty(), "releasing V30 removes its visible creature fact")


func _check_routes(village: Node, mode: String) -> void:
	var actors: Array = village.background_mobs + village.neighborhood_passers
	var seen := [{}, {}, {}, {}]
	var stride_ok := true
	for frame in 1200:
		var before := actors.map(func(actor): return actor.position)
		village.tick_game(0.1)
		for index in actors.size():
			var actor: Node2D = actors[index]
			var distance: float = actor.position.distance_to(before[index])
			stride_ok = stride_ok and distance <= actor.travel_speed * 0.1 + 0.02
			if actor.dwell > 1.0 and not actor.routine_pose.is_empty() and actor.route.is_empty():
				seen[index][actor.position] = true
	for index in actors.size():
		var actor: Node2D = actors[index]
		_check(seen[index].size() == actor.role.stops.size(),
			"%s %s visits and dwells at all %d stops (%s)" % [mode, actor.role.art,
				actor.role.stops.size(), str(seen[index].keys())])
	_check(stride_ok, "%s movement stays within stride speed" % mode)


func _capture() -> void:
	seed(20261128)
	var path := "%s/world-%d.json" % [capture_dir, OS.get_process_id()]
	DirAccess.make_dir_recursive_absolute(capture_dir)
	print("Native capture directory: ", capture_dir)
	# Instantiate through the normal scene entry point with an isolated save.
	var world := SCENE.instantiate()
	world.save_path = path
	world.settings_path = path + ".cfg"
	world.live_bridge_enabled = false
	root.add_child(world)
	world.set_process(false)
	world.window_lifecycle.focused = true
	world._toggle_observation_mode()
	world.settings.weather_mode = "clear"
	world.environment_elapsed_offset = 0.0
	world.game_seconds = 180.0
	for frame in 140:
		world.tick_game(0.1)
	await _capture_frame(world, "overview-day", world.map_bounds)
	await _capture_frame(world, "seed-basket", Rect2(265, 920, 260, 175))
	await _capture_frame(world, "day", Rect2(110, 205, 1200, 676))
	for frame in 80:
		world.tick_game(0.1)
	await _capture_frame(world, "day-west", Rect2(104, 202, 647, 555))
	await _capture_frame(world, "day-east", Rect2(572, 263, 727, 555))
	for actor in world.background_mobs + world.neighborhood_passers:
		var area := Rect2(actor.position - Vector2(224, 156), Vector2(448, 260))
		await _capture_frame(world, "detail-" + String(actor.role.art), area)
	world.game_seconds = 540.0
	for frame in 140:
		world.tick_game(0.1)
	await _capture_frame(world, "night", Rect2(110, 205, 1200, 676))
	await _capture_frame(world, "night-west", Rect2(104, 202, 647, 555))
	_dispose(world)


func _capture_frame(world: Node, name: String, area: Rect2) -> void:
	world.camera_controller.frame_area(area)
	world.camera_controller.camera.force_update_scroll()
	await process_frame
	RenderingServer.force_draw()
	var display := root.get_texture().get_image()
	_check(DisplayServer.window_can_draw() and display != null and not display.is_empty()
		and display.save_png(capture_dir.path_join(name + ".png")) == OK, "%s native frame captured" % name)


func _check_detail(village: Node) -> void:
	var actor: Node2D = village.resident_nodes.filter(func(node): return node.character_id == "momonga")[0]
	actor.show()
	var adapter: RefCounted = village.world_event_adapter
	for pose in ["momonga_v1_signature_reaction", "momonga_v1_tail", "momonga_v1_cute_pose"]:
		var cmd := {"token": "detail:" + pose, "do": "clip", "actor_ids": ["momonga"],
			"visual": {"variant": pose}, "seconds": 1.0}
		var result: Array = adapter.submit([cmd], {"event_id": "detail"})
		var sprite: AnimatedSprite2D = adapter._sprite("momonga")
		_check(result[0].status == "started" and sprite != actor.sprite and sprite.animation == "clip_" + pose + "_S"
			and sprite.sprite_frames.get_frame_count(sprite.animation) == 8
			and sprite.sprite_frames.get_frame_texture(sprite.animation, 0).get_size() == Vector2(512, 512),
			"event uses the full-resolution " + pose)
		adapter.clear()
	_check(actor.sprite.visible, "return to the resident sprite after the close-up")
