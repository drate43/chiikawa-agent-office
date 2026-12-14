extends "res://tests/test_idle_armor_requests_world.gd"

const Neighbor := preload("res://scripts/idle_game/idle_market_neighbor.gd")


class Requests extends "res://scripts/idle_game/idle_local_qwen.gd":
	var ids: Array[String] = []
	var prompts: Dictionary = {}
	var automatic := true

	func submit(id: String, context: Array, actions: Array[String], partner: String, prompt: String) -> void:
		ids.append(id)
		prompts[id] = prompt
		submitted += 1
		_inflight = {"id": id, "seq": submitted, "context": context, "actions": actions,
			"partner": partner, "sent": Time.get_ticks_msec()}
		_offers[id] = submitted
		if automatic:
			_receive({"seq": submitted, "index": actions.size() - 1})


func _run() -> void:
	OS.set_environment("CHIIKAWA_RESIDENT_QWEN", "0")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	var village := _spawn()
	var probe := Requests.new()
	probe.ready = true
	village.resident_qwen = probe
	village.settings.resident_qwen = true
	for mode in ["base", "east", "full"]:
		_check(village.set_map_mode(mode), "load " + mode)
		_check_gray(village, mode)
		for tick in 40:
			village.tick_game(0.25)
		_check_gray(village, mode + " after simulation")
	var start: Array = village.gray_passers.map(func(n): return n.position)
	for work_only in [true, false]:
		village.work_only_mode = work_only
		village._refresh_presentation_visibility()
		_check_gray(village, "work view " + str(work_only))
		for tick in 36:
			village.tick_game(0.25)
		for i in village.gray_passers.size():
			var distance: float = village.gray_passers[i].position.distance_to(start[i])
			_check(distance == 0.0 if work_only else distance > 24.0, "work view pauses and resumes footsteps")
	_check(not probe.ids.any(func(id: String): return id.begins_with("market/")), "no local AI requests for retired walkers")
	for i in Neighbor.SPAWNS.size():
		var id := "mob/%d" % (i + 1)
		_check(id in probe.ids and probe.prompts[id].contains("nearby") and probe.prompts[id].contains("Last stops:"),
			"actual village sends context for " + id)
	_check(probe.mob_accepted >= 3, "all three can take real decisions")
	probe.mob_accepted = 1
	probe.accepted = 3
	probe.creature_accepted = 2
	village.settings.resident_qwen = true
	village._toggle_settings()
	_check(village.settings_qwen.text == "Qwen · 주민 3 · 모브 1 · 생물 2" and not village.settings_qwen.tooltip_text.contains("이웃"),
		"resident, mob and creature choices are counted")
	_check_art()
	var path: String = village.save_path
	village.materials = 37
	village._save_game()
	village.free()
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	_check(not saved.has("market_neighbors") and not saved.has("market_accepted"), "saving omits market activity")
	# Even extra entries from a local development save must not revive discarded actors.
	saved.market_neighbors = ["bakery", "flower", "satchel"]
	saved.market_accepted = 5
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(saved))
	file.close()
	village = _spawn(path)
	_check(village.materials == 37 and village.map_mode == "full", "restore ordinary save progress")
	_check_gray(village, "restored game")
	village._save_game()
	saved = JSON.parse_string(FileAccess.get_file_as_string(path))
	_check(not saved.has("market_neighbors") and not saved.has("market_accepted"), "rewrite drops unknown market fields")
	_check_routes(village)
	_dispose(village)
	print("IDLE MARKET NEIGHBORS ", checks - failures, "/", checks)
	quit(1 if failures else 0)


func _check_art() -> void:
	var fronts := {}
	var backs := {}
	for index in Neighbor.SPAWNS.size():
		var actor := Neighbor.new()
		actor.configure(index)
		var id: String = ["round", "point", "long"][index]
		var art := Neighbor.FOLDER + id
		var idle := actor._idle_sheet.get_image()
		var walk := actor._walk_sheet.get_image()
		var visible := idle.get_region(Rect2i(0, 0, Neighbor.CELL, Neighbor.CELL)).get_used_rect()
		_check(idle.get_size() == Vector2i(256, 2048) and walk.get_size() == Vector2i(2048, 2048),
			id + " has independent idle and walk sheets")
		_check(actor.sprite.offset == -Vector2(128, 228) and not actor.sprite.centered,
			id + " stays on its foot pivot")
		for row in 8:
			actor._distance = 0.0
			var direction := Vector2.DOWN.rotated(-row * PI / 4.0)
			var keys := {}
			for column in 8:
				actor._walk(direction, actor.stride / (16.0 if column == 0 else 8.0))
				var tile := Rect2i(column * 256, row * 256, 256, 256)
				_check(actor.sprite.texture.resource_path == art + ".png" and Rect2i(actor.sprite.region_rect) == tile,
					"%s %s step %d" % [id, actor.facing, column])
				var pixels := walk.get_region(tile)
				visible = visible.merge(pixels.get_used_rect())
				keys[hash(pixels.get_data())] = true
				_check(_grounded(pixels), "%s %s grounded step %d" % [id, actor.facing, column])
			_check(keys.size() == 8, id + " alternates feet " + actor.facing)
			actor._stand()
			var cell := Rect2i(0, row * 256, 256, 256)
			var still := idle.get_region(cell)
			visible = visible.merge(still.get_used_rect())
			_check(actor.sprite.texture.resource_path == art + "_idle.png" and
				Rect2i(actor.sprite.region_rect) == cell and _grounded(still),
				id + " rests on both feet in " + actor.facing)
			if row == 0:
				var height := Neighbor.Geometry.body_height(still) * actor.sprite.scale.y
				_check(is_equal_approx(height, Neighbor.Geometry.TARGET_BODY_HEIGHT),
					id + " matches the resident body height without counting ears")
				_check(is_equal_approx(actor.stride, float(actor.model.stride) * actor.sprite.scale.x),
					id + " scales the distance of a full walk cycle with its feet")
				fronts[hash(still.get_data())] = true
			if row == 4:
				backs[hash(still.get_data())] = true
		var occupied := Rect2(actor.position + (Vector2(visible.position) - Neighbor.PIVOT) * actor.sprite.scale,
			Vector2(visible.size) * actor.sprite.scale)
		_check(actor.bounds().grow(0.01).encloses(occupied), id + " label bounds cover every pose")
		actor.free()
	_check(fronts.size() == 3 and backs.size() == 3, "all three models differ from front and back")


func _grounded(image: Image) -> bool:
	var body := image.get_used_rect()
	return body.position.x > 0 and body.end.x < 256 and body.size.y in range(160, 207) and body.end.y == 228


func _check_gray(village: Node, context: String) -> void:
	var actors := village.find_children("*", "Node2D", true, false)
	var passers := actors.filter(func(n): return n is Neighbor)
	_check(passers.size() == 3 and passers.all(func(n):
		return (village.gray_passers.has(n)
			and n.role in ["mob/1", "mob/2", "mob/3"] and n.visible != village.work_only_mode
			and n.sprite.texture.resource_path in [Neighbor.FOLDER + n.model.id + ".png",
				Neighbor.FOLDER + n.model.id + "_idle.png"]
			and n.sprite.self_modulate == Color.WHITE and n.get_child_count() == 1 and n.sprite.get_child_count() == 0)),
		context + " uses only three unadorned gray walkers with work-view visibility")
	_check(village.background_mobs.is_empty() and village.neighborhood_passers.is_empty(),
		context + " does not restore older anonymous actors")
	var names: Array = village.resident_nodes.map(func(n): return n.character_id)
	_check(names.size() == 8 and village.roster_catalog.keys().all(func(id): return names.count(id) == 1),
		context + " retains all named residents")


func _check_routes(village: Node) -> void:
	var sky: Dictionary = village._environment_state()
	var actors: Array = village.gray_passers
	for mode in ["base", "east", "full"]:
		_check(village.set_map_mode(mode), "load gray route geometry " + mode)
		var blockers: Array = village._exploration_blockers()
		for actor: Neighbor in actors:
			var margin := actor.bounds().size.x * 0.5 - float(village.EXPLORE_RADIUS)
			var footprints := blockers.map(func(rect: Rect2): return rect.grow_individual(margin, 0.0, margin, 0.0))
			var options := actor._choices(village, actors, sky)
			_check(options.size() in range(2, 6), "several destinations in " + mode + " for " + actor.role)
			var destinations := {}
			for option in options:
				var start := actor.position
				var valid := not destinations.has(option.id)
				for point: Vector2 in option.path:
					valid = valid and village._field_segment_clear(start, point, footprints)
					start = point
				destinations[option.id] = true
				_check(valid and start == village.path_graph.get_point_position(option.id),
					"distinct destinations on connected, clear roads")
	var stock: int = village.materials
	var residents: Array = village.resident_states.duplicate(true)
	var smooth := true
	village.settings.resident_qwen = false
	var seen := {}
	for frame in 600:
		for actor: Neighbor in actors:
			var before := actor.position
			actor.tick(0.1, actors, village._allows_temporary_detour, sky, village)
			smooth = smooth and actor.position.distance_to(before) <= Neighbor.YIELD_SPEED * 0.1 + 0.001
			if not seen.has(actor.role):
				seen[actor.role] = {}
			if not actor.recent.is_empty():
				seen[actor.role][actor.recent.back()] = true
			for other: Neighbor in actors:
				smooth = smooth and (other == actor or actor.position.distance_to(other.position) >= Neighbor.BODY_CLEARANCE)
	_check(smooth, "bounded steps avoid other passers")
	_check(actors.all(func(n): return n.visits >= 3 and seen[n.role].size() >= 3), "rules also reach different locations")
	_check(village.resident_states == residents and village.materials == stock, "no work or reward state changed")
	for actor: Neighbor in actors:
		actor.visible = false
	_check_choice(village, sky)
	village.settings.resident_qwen = false
	_blocked_route(village, sky)
	_turn_at_stall(village, sky, 82.0)
	_turn_at_stall(village, sky, 117.6)
	_occupied_verge(village, sky)


func _check_choice(village: Node, sky: Dictionary) -> void:
	var probe := Requests.new()
	probe.ready = true
	probe.automatic = false
	village.resident_qwen = probe
	village.settings.resident_qwen = true
	# Keep the exact same start, weather and history to isolate ordering.
	var first_choices := {}
	for index in Neighbor.SPAWNS.size():
		var walker := Neighbor.new()
		walker.configure(index)
		walker.position = Neighbor.SPAWNS[0]
		walker.recent.assign([5212, 20, 56])
		walker.tick(0.1, [], village._allows_temporary_detour, sky, village)
		var initial: Array = probe._inflight.actions
		var prompt: String = probe.prompts[walker.role]
		_check(prompt.contains("south field lane, east bend, ramen shop approach") and prompt.contains(sky.period)
			and prompt.contains("A. " + Neighbor.PLACES[int(initial[0])]), "prompt and offered IDs agree")
		first_choices[initial[0]] = true
		walker.cancel_choice(probe)
		probe._receive({"seq": probe.submitted, "index": 0})
		walker.visits += 1
		walker.tick(0.1, [], village._allows_temporary_detour, sky, village)
		_check(probe._inflight.actions[0] == initial[1], "order rotates with visits")
		walker.cancel_choice(probe)
		probe._receive({"seq": probe.submitted, "index": 0})
		walker.free()
	_check(first_choices.size() == Neighbor.SPAWNS.size(), "same candidate pool gets different presentation orders")
	var selected := []
	for scenario in ["rule", "alternative", "rain", "late", "occupied", "work"]:
		var actor := Neighbor.new()
		actor.configure(0)
		var others := []
		actor.tick(0.1, others, village._allows_temporary_detour, sky, village)
		var offer := probe._inflight
		_check(offer.get("id") == "mob/1" and offer.actions.size() in range(2, 6), "asks before departure")
		if offer.is_empty():
			actor.free()
			continue
		var choice: int = offer.actions.size() - 1 if scenario == "rule" else 0
		var expected := int(offer.actions[choice])
		var accepted := probe.mob_accepted
		var weather := sky.duplicate()
		if scenario == "rain":
			weather.raining = not sky.raining
		if scenario == "occupied":
			var blocker := Node2D.new()
			blocker.position = village.path_graph.get_point_position(expected)
			others.append(blocker)
		if scenario == "work":
			village.gray_passers.append(actor)
			village.work_only_mode = true
			village._refresh_presentation_visibility()
		probe._receive({"seq": offer.seq, "index": choice})
		if scenario == "work":
			_check(not probe.has_reply(actor.role) and not actor.visible, "work-only mode drops pending request")
			village.work_only_mode = false
			village._refresh_presentation_visibility()
			village.gray_passers.erase(actor)
		else:
			actor.tick(2.0 if scenario == "late" else 0.1, others, village._allows_temporary_detour, weather, village)
			if scenario in ["rule", "alternative"]:
				_check(probe.mob_accepted == accepted + 1 and actor.destination == expected,
					"accept exactly the selected destination")
				for step in 500:
					actor.tick(0.1, others, village._allows_temporary_detour, weather, village)
					if actor.visits > 0:
						break
				_check(actor.position == village.path_graph.get_point_position(expected), "walk the selected path")
				selected.append(actor.position)
			else:
				_check(probe.mob_accepted == accepted and actor.destination != expected and actor.destination >= 0,
					"discard " + scenario + " and take a safe route")
		for other in others:
			other.free()
		actor.free()
	_check(selected.size() == 2 and selected[0] != selected[1], "different replies change the actual trip from one start")


func _blocked_route(village: Node, sky: Dictionary) -> void:
	var walker := Neighbor.new()
	walker.configure(0)
	walker.tick(0.1, [], village._allows_temporary_detour, sky, village)
	var blocker := Node2D.new()
	blocker.position = walker.path[-1]
	var clear := true
	for i in 150:
		walker.tick(0.1, [blocker], village._allows_temporary_detour, sky, village)
		clear = clear and walker.position.distance_to(blocker.position) >= Neighbor.CLEARANCE
	_check(clear and walker.visits > 0, "redirect to a different road if the selected stop fills")
	walker.free()
	blocker.free()


# A resident turns east beside the stall as the shopper's pause ends.
# The stall blocks the south verge and a plain sidestep would cross their feet.
func _turn_at_stall(village: Node, sky: Dictionary, speed: float) -> void:
	var shopper := Neighbor.new()
	shopper.configure(1)
	shopper.position = Vector2(795.89, 376.74)
	shopper.path = PackedVector2Array([Vector2(717, 367)])
	var resident := Node2D.new()
	resident.position = Vector2(740, 382)
	var min_gap := INF
	var walkable := true
	var max_step := 0.0
	var max_speed := Vector2(Neighbor.YIELD_SPEED, Neighbor.MAX_LEAD_SPEED).length()
	for corner: Vector2 in [Vector2(800, 360), Vector2(910, 408)]:
		while resident.position != corner:
			var start := resident.position
			resident.position = start.move_toward(corner, speed * 0.1)
			var before := shopper.position
			shopper.give_way(resident.position, (resident.position - start) / 0.1, [resident],
				village._allows_temporary_detour)
			shopper.tick(0.1, [resident], village._allows_temporary_detour, sky, village)
			walkable = walkable and village._allows_temporary_detour(before, shopper.position)
			max_step = maxf(max_step, before.distance_to(shopper.position))
			min_gap = minf(min_gap, shopper.position.distance_to(resident.position))
	_check(min_gap >= Neighbor.CLEARANCE, "shopper keeps clear of a turning resident")
	_check(walkable and max_step <= max_speed * 0.1 + 0.001,
		"yielding stays on walkable land and never jumps")
	# The faster resident can push the passer past the starting corner.
	# Require arrival at the original waypoint, not displacement at one frame.
	for i in 90:
		shopper.tick(0.1, [resident], village._allows_temporary_detour, sky, village)
		if shopper.visits > 0:
			break
	_check(shopper.visits == 1 and shopper.position == Vector2(717, 367), "rejoin the selected trip after yielding")
	shopper.free()
	resident.free()


func _occupied_verge(village: Node, sky: Dictionary) -> void:
	var shopper := Neighbor.new()
	shopper.configure(1)
	shopper.position = Vector2(690, 340)
	shopper.path = PackedVector2Array([Vector2(762, 316)])
	shopper._detour = Vector2(742, 340)
	var resident := Node2D.new()
	resident.position = shopper._detour
	var start := shopper.position
	shopper.give_way(resident.position, Vector2(-82, 0), [resident], village._allows_temporary_detour)
	shopper.tick(0.1, [resident], village._allows_temporary_detour, sky, village)
	_check(shopper.position != start and shopper.position.distance_to(resident.position) > start.distance_to(resident.position),
		"when a resident enters the chosen verge, step away without waiting for contact")
	shopper.free()
	resident.free()
