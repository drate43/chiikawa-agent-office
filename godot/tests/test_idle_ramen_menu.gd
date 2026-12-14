extends "res://tests/test_idle_ramen_room.gd"

const DINNERS := {
	"chiikawa": "ramen_dining", "hachiware": "ramen_dining", "usagi": "ramen_dining",
	"momonga": "momonga_v1_ramen", "shisa": "shisa_v1_noodles", "rakko": "rakko_v1_ramen",
	"kani": "kani_v1_ramen", "kurimanju": "kurimanju_v1_ramen",
}


class Choices extends "res://scripts/idle_game/idle_local_qwen.gd":
	var prompts := {}

	func submit(id: String, context: Array, actions: Array[String], partner: String, prompt: String) -> void:
		submitted += 1
		prompts[id] = prompt
		_offers[id] = submitted
		_inflight = {"id": id, "seq": submitted, "context": context, "actions": actions,
			"partner": partner, "sent": Time.get_ticks_msec()}


func _run() -> void:
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	OS.set_environment("CHIIKAWA_RESIDENT_QWEN", "0")
	var world := _spawn()
	world.environment_elapsed_offset = 200.0 - world.game_seconds
	var ai := Choices.new()
	world.resident_qwen = ai
	ai.ready = true
	for index in world.resident_nodes.size():
		var actor: Node2D = world.resident_nodes[index]
		var id: String = actor.character_id
		var anim := StringName("clip_%s_S" % DINNERS[id])
		_start_on_approach(world, index, 36)
		_check(world.request_armor_visit(index, "ramen"), id + " can request a meal")
		world._schedule_next_action(index)
		_check(_arrive(world, index, "eat"), id + " enters as a customer")
		_check(actor.sprite.animation == anim, id + " has noodles on arrival")
		var base: SpriteFrames = actor.sprite.sprite_frames
		_check(actor.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, id + " consistent filtering")
		for name in [&"walk_E", &"idle_S", anim]:
			_check(base.get_frame_texture(name, 0).get_image().has_mipmaps(), id + " filtered " + String(name))
		world.venue_selector.select(0)
		world._open_venue_panel()
		world._update_venue_staff()
		var diners: Array = world.venue_actors.filter(func(v): return v.has_meta("ramen_diner"))
		_check(diners.size() == 1 and diners[0].animation == anim, id + " room uses the same meal")
		if diners.is_empty():
			break
		var diner: AnimatedSprite2D = diners[0]
		var detail := diner.sprite_frames
		_check(detail != base and detail.get_frame_count(anim) == 8 and
			detail.get_frame_texture(anim, 3).get_width() == 512, id + " detailed 8-frame sheet")
		_check(ai._inflight.get("id") == "ramen/" + id and ai._inflight.actions.size() == 3,
			id + " model receives only valid meal movements")
		if ai._inflight.is_empty():
			break
		var choice: int = index % 3
		var style: String = ai._inflight.actions[choice]
		var test_frame: int = {"cool": 2, "slurp": 3, "pause": 7}[style]
		var duration := base.get_frame_duration(anim, test_frame)
		diner.set_frame_and_progress(3, 0.5)
		ai._receive({"seq": ai.submitted, "index": choice})
		world._update_venue_staff()
		_check(diner.get_meta("ramen_style", "") == style and diner.frame == 3 and
			is_equal_approx(diner.frame_progress, 0.5), id + " late choice preserves current pose")
		_check(detail.get_frame_duration(anim, test_frame) != duration and base.get_frame_duration(anim, test_frame) == duration,
			id + " only this visit is retimed")
		world._refresh_venue_panel()
		_check(ai.submitted == index + 1 and world.venue_actors.any(func(v): return v.get_meta("ramen_style", "") == style),
			id + " no reroll when opening the panel")
		var args := OS.get_cmdline_user_args()
		if id in ["kani", "kurimanju", "rakko"] and not args.is_empty() and DisplayServer.get_name() != "headless":
			for v in world.venue_actors:
				if v.has_meta("ramen_diner"):
					v.pause()
					v.frame = 3
			for frame in 3: await process_frame
			RenderingServer.force_draw()
			_check(root.get_texture().get_image().save_png(args[0].path_join(id + "-meal.png")) == OK, "save actual room")
		world._finish_action(index)
		# This harness only ticks the incoming resident. Clear the previous guest from the doorway.
		_start_on_approach(world, index, int(world.content.residents[index].home_node))
		world.resident_states[index].phase = "recover"
		world._update_venue_staff()
		world.venue_panel.hide()
		_check(world.ramen_meal.guest.is_empty(), id + " clears the meal on departure")
	_check(ai.accepted == 8, "all eight residents")
	_dispose(world)
	_cancelled()
	print("RAMEN MENU ", checks - failures, "/", checks)
	quit(1 if failures else 0)


func _cancelled() -> void:
	var meal := Room.new()
	var ai := Choices.new()
	ai.ready = true
	var visits := {"kani": {"resident_id": "kani", "place_id": "ramen_main", "phase": "approaching"}}
	meal.sync(visits, ai)
	_check(ai.submitted == 0, "no meal on the way")
	visits.kani.phase = "staying"
	meal.sync(visits, ai)
	meal.sync({}, ai)
	ai._receive({"seq": 1, "index": 2})
	meal.sync(visits, ai)
	_check(meal.style.is_empty() and ai.submitted == 2, "an abandoned reply cannot cross visits")
	ai._receive({"seq": 2, "index": 99})
	_check(not meal.sync(visits, ai) and meal.style.is_empty(), "invalid reply keeps authored timings")
	meal.sync({}, ai)
	visits.kani.place_id = "ramen_helper"
	meal.sync(visits, ai)
	_check(ai.submitted == 2, "helper has no meal")
