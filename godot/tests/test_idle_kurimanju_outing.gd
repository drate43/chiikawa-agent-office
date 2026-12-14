extends "res://tests/test_idle_resident_habits_world.gd"

const Outing := preload("res://scripts/idle_game/idle_kurimanju_outing.gd")


func _run() -> void:
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	var world := _habit_world()
	world.set_map_mode("full")
	var i := _index(world, "kurimanju")
	var actor: Node2D = world.resident_nodes[i]
	var state: Dictionary = world.resident_states[i]
	var player: RefCounted = world.resident_habits
	var last_meal: float = state.last_meal_at
	world._schedule_next_action(i, "meadow_rest")
	_tick(world, i)
	player.tick(world)
	_check(is_instance_valid(player._carry) and player._carry.get_parent() == actor.sprite,
		"the walking hand carries a closed can")
	_check(player._active.is_empty() and not player.ready_at.has(state.id), "walking never starts a bite or a cooldown")
	world.live_requests[i] = {}
	player.tick(world)
	_check(not is_instance_valid(player._carry), "session assignment takes the can away before the next action")
	world.live_requests.erase(i)
	for stop in ["meadow_rest", "river_lookout"]:
		if stop == "river_lookout":
			world._schedule_next_action(i, stop)
		_check(_arrive(world, i, stop), stop + " uses the normal route")
		actor.show_cue("", 0)
		player.tick(world)
		_check(is_instance_valid(player._carry) and player._carry.get_parent() == actor, "can sits by the feet before the bite")
		world.game_seconds += Rules.MIN_IDLE_SECONDS + 0.01
		player.tick(world)
		var playing: Dictionary = player._active
		var key := "shiitake" if stop == "meadow_rest" else "nibble"
		_check(playing.get("habit", {}).get("key") == key and playing.has("can"), "meal starts " + key)
		if not playing.has("can"):
			break
		_check(not is_instance_valid(player._carry) and playing.can.visible, "one can at the stop")
		var elapsed := 0.0
		for beat in 16:
			world.game_seconds = playing.started + elapsed + 0.001
			player.tick(world)
			_check(playing.beat == beat and playing.can.visible == (beat < 8), "the can moves from the ground into the sip")
			_check(playing.cue.visible == (beat in [13, 14]), "only the two exhale frames get the cue")
			elapsed += playing.habit.beats[beat][2]
		var can: Node2D = playing.can
		world.game_seconds += 1.0
		player.tick(world)
		_check(player._active.is_empty() and not can.is_inside_tree() and actor.sprite.self_modulate.a == 1.0,
			"the sip releases its prop and restores the resident")
		_check(state.last_meal_at == last_meal, "snacking never completes a scheduled meal")
		world.game_seconds = player.ready_at.kurimanju + 0.1
	_place_for_habit(world, i, "river_lookout")
	actor.show_cue("", 0)
	player.tick(world)
	world.game_seconds += Rules.MIN_IDLE_SECONDS + 0.01
	player.tick(world)
	_check(player._active.get("habit", {}).get("key") == "clam_soup" and not player._active.has("can")
		and not is_instance_valid(player._carry), "clam soup is a separate visit without a can")
	player.cancel("kurimanju")
	world.game_seconds = player.ready_at.kurimanju + 0.1
	world._schedule_next_action(i, "southeast_rest")
	_tick(world, i)
	player.tick(world)
	_check(is_instance_valid(player._carry) and player._carry.silver, "the stump outing has a silver can")
	_check(_arrive(world, i, "southeast_rest"), "the stump is reached by the normal path")
	actor.show_cue("", 0)
	player.tick(world)
	world.game_seconds += Rules.MIN_IDLE_SECONDS + 0.01
	player.tick(world)
	var seat: Dictionary = player._active
	_check(seat.get("habit", {}).get("key") == "stump_snack" and not is_instance_valid(player._carry),
		"the wrapped snack and silver can are in one seated pose")
	if not seat.is_empty():
		var contact: PackedInt32Array
		for beat in 12:
			world.game_seconds = seat.started + _beat_time(seat.habit, beat)
			player.tick(world)
			_check(seat.beat == beat and seat.cue.visible == (beat in [8, 9]), "stump sip timing")
			var feet := _seated_feet(seat.pose.texture.get_image())
			if beat == 0:
				contact = feet
			_check(feet.size() == 4 and feet[1] - feet[0] >= 8 and feet[3] - feet[2] >= 8,
				"both feet extend over the front of the stump")
			_check(feet == contact, "feet stay on the stump when the head tilts")
		player.cancel("kurimanju")
	for key in Outing.BITES:
		var bite: Dictionary = Catalog.by_resident.kurimanju.filter(func(row): return row.key == key).front()
		_check(Outing.with_sip(bite, Rules.duration(bite) + 0.5).is_empty() and bite.beats.size() == 8,
			"no truncated sip or change to the album clip")
	_dispose(world)
	print("KURIMANJU OUTING %d/%d" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)


# At the front edge of the stump there must be two separate cream silhouettes.
# Checking the rendered pose catches a foot hidden behind the torso or bark.
func _seated_feet(frame: Image) -> PackedInt32Array:
	var edges := PackedInt32Array()
	var inside := false
	var y := roundi(frame.get_height() * 0.74)
	for x in frame.get_width():
		var pixel := frame.get_pixel(x, y)
		var foot := pixel.a > 0.8 and pixel.r > 0.9 and pixel.g > 0.84 and pixel.b > 0.68
		if inside != foot:
			edges.append(x)
			inside = foot
	return edges
