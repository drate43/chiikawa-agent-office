extends "res://tests/test_idle_resident_habits_world.gd"

const Profile := preload("res://scripts/idle_game/resident_habits/profile.gd")
const Player := preload("res://scripts/idle_game/idle_resident_habits.gd")


func _run() -> void:
	var old_weather := OS.get_environment("CHIIKAWA_WEATHER")
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	var village := _habit_world()
	_check(Catalog.profiles.size() == Catalog.RESIDENTS.size(), "no invalid or duplicated profile was dropped")
	_test_shisa_desk(village)
	for id: String in Catalog.profiles:
		_test_profile(village, Catalog.profiles[id])
	_test_fallback_order()
	_test_invalid_profiles()
	_dispose(village)
	OS.set_environment("CHIIKAWA_WEATHER", old_weather)
	print("IDLE RESIDENT HABITS PROFILES: %s (%d/%d)" % ["PASS" if failures == 0 else "FAIL", checks - failures, checks])
	quit(1 if failures else 0)


func _test_profile(village: Node, profile: Profile) -> void:
	var index := _index(village, profile.id)
	_check(index >= 0 and profile.validation_error().is_empty(), profile.id + " has a valid resident profile")
	if index < 0:
		return
	var actor: Node2D = village.resident_nodes[index]
	var state: Dictionary = village.resident_states[index]
	var entries: Array = Catalog.by_resident[profile.id]
	_check(entries.size() == profile.motions.size() and entries.front() == Catalog.HABITS[profile.id],
		profile.id + " has one shared source for the world, album and original gesture")
	for i in profile.motions.size():
		var motion: Profile.Motion = profile.motions[i]
		var entry: Dictionary = entries[i]
		_check(entry.resident_id == actor.character_id and entry.key == motion.key
			and entry.cooldown == profile.cooldown, motion.key + " belongs to its own actor")
		if not entry.has("sheet") or ResourceLoader.exists(entry.sheet):
			_check(Player.frames_for(entry, actor.sprite.sprite_frames).size() == entry.beats.size(),
				motion.key + " resolves using only the owner's frames")
		for action in motion.actions:
			var place: Dictionary = village.content.activities.get(action, {})
			if place.get("approaches", []).is_empty():
				_check(false, motion.key + " needs a real stop at " + action)
				continue
			_place_for_habit(village, index, action)
			if action == "snack_basket":
				state.phase = "pair_act"
			state.remaining = 8.0
			_check(Rules.at_activity(state, actor.current_action, actor.position, village.content.activities,
				village.path_graph, village.EXPLORATION_AREAS) and Rules.choices(state, 0, 0, true).has(entry),
				motion.key + " has a valid position and pose for " + action)
			var correct_phase: String = state.phase
			for phase in ["act", "explore_pause", "pair_act", "travel", "live_act"]:
				if phase == correct_phase:
					continue
				state.phase = phase
				_check(Rules.choices(state, 0, 0, true).is_empty(), "%s cannot run at %s during %s" % [motion.key, action, phase])
	state.phase = "recover"


func _test_fallback_order() -> void:
	var state := {"id": "usagi", "action": "event_walk", "phase": "act", "remaining": 10.0}
	var alone := Rules.choices(state, 0, 0, false)
	_check(not alone.any(func(habit): return habit.key == "usagi_dance"), "no solitary dance on a stroll")
	var options := Rules.choices(state, 0, 0, true, "", "double_jump")
	_check(options.front().key == "usagi_dance", "the preferred stop still offers the dance first")
	var available := options.filter(func(item: Dictionary): return not item.has("sheet"))
	_check(available.front().key == "flower_lift", "a missing optional dance must not repeat the previous jump")
	state.action = "explore_walk"
	state.phase = "explore_pause"
	_check(Rules.choices(state, 0, 0, false, "", "double_jump").front().key == "double_jump",
		"a single available motion remains usable on its own")


func _test_shisa_desk(village: Node) -> void:
	var index := _index(village, "shisa")
	var actor: Node2D = village.resident_nodes[index]
	var study: Dictionary = Catalog.HABITS.shisa
	_check(study.actions == ["exam_study"], "Shisa studies only at the exam desk")
	for action in ["rest", "east_walk", "river_lookout", "meadow_rest"]:
		var state := {"id": "shisa", "phase": "act", "action": action, "remaining": 12.0}
		_check(not Rules.choices(state, 0, 0, true).has(study), "no study prop during " + action)
	village._schedule_next_action(index, "exam_study")
	_check(_arrive(village, index, "exam_study"), "Shisa can walk up to the exam desk")
	actor.show_cue("", 0.0)
	var habits: RefCounted = village.resident_habits
	habits.tick(village)
	village.game_seconds += Rules.MIN_IDLE_SECONDS + 0.01
	habits.tick(village)
	_check(habits._active.get("habit") == study, "Shisa reads her book on arrival at the actual desk")
	actor.play_action("walk", Vector2.RIGHT)
	habits.tick(village)
	_check(habits._active.is_empty() and actor.sprite.self_modulate.a == 1.0,
		"leaving the desk immediately clears Shisa's book")


func _test_invalid_profiles() -> void:
	# New instances keep bad fixtures out of the live catalogue.
	var kuri: Profile = Catalog.profiles.kurimanju.get_script().new()
	kuri.motions.back().actions.append("exam_study")
	_check(not kuri.validation_error().is_empty(), "a roadside snack is rejected at a study desk")
	_check(Catalog.profiles.kurimanju.validation_error().is_empty(), "a fixture cannot change the live resource")
	var shisa: Profile = Catalog.profiles.shisa.get_script().new()
	shisa.motions.front().actions.append("rest")
	_check(not shisa.validation_error().is_empty(), "Shisa cannot bring exam supplies to a rest stop")
	shisa = Catalog.profiles.shisa.get_script().new()
	shisa.id = "momonga"
	_check(not shisa.validation_error().is_empty(), "another resident cannot perform the ramen shift")
	var usagi: Profile = Catalog.profiles.usagi.get_script().new()
	usagi.motions.back().source = Catalog.profiles.hachiware.motions.back().source
	_check(not usagi.validation_error().is_empty(), "another resident's motion sheet is rejected")
	var kani: Profile = Catalog.profiles.kani.get_script().new()
	kani.motions.front().source = Catalog.profiles.rakko.motions.front().source
	_check(not kani.validation_error().is_empty(), "a character-specific clip must belong to its profile")
	var chiikawa: Profile = Catalog.profiles.chiikawa.get_script().new()
	chiikawa.motions.front().milliseconds[0] = 0
	_check(not chiikawa.validation_error().is_empty(), "zero-length beats are rejected")
	var momonga: Profile = Catalog.profiles.momonga.get_script().new()
	momonga.motions.append(momonga.motions.front())
	_check(not momonga.validation_error().is_empty(), "a duplicate gesture cannot skew rotation")
