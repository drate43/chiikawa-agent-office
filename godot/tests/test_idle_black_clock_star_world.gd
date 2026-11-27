extends "res://tests/test_idle_armor_requests_world.gd"


func _run() -> void:
	var village := _spawn()
	var star: Node2D = village.black_clock_star
	village.venue_panel.show()
	village.venue_selector.select(1)
	var material_count: int = village.materials
	village.environment_elapsed_offset = 200.0
	village.game_seconds = 0.0
	village.tick_game(0.25)
	_check(not star.visible, "daytime inspection does not trigger the black star")
	village.environment_elapsed_offset = 560.0
	village.venue_selector.select(2)
	village.tick_game(0.25)
	_check(not star.visible, "other homes do not trigger the black star")
	village.venue_selector.select(1)
	village.tick_game(0.25)
	_check(star.visible and star.remaining > 0.0, "night at Chiikawa's clock reveals the black star")
	village.venue_panel.hide()
	village.tick_game(0.25)
	_check(not star.visible and star.remaining == 0.0, "closing the house clears the encounter")
	village.venue_panel.show()
	village.tick_game(0.25)
	_check(star.remaining == 0.0, "opening the house again that night does not repeat the encounter")
	_check(village.materials == material_count and is_equal_approx(village.game_seconds, 1.25),
		"black star does not rewind time or grant resources")
	var dream: Node2D = village.elephant_dream
	village.environment_elapsed_offset = 650.0
	village.tick_game(0.25)
	_check(dream.texture != null and not dream.visible, "empty house does not display the dream")
	var resident: Dictionary = village.resident_states[0]
	_check(resident.id == "chiikawa", "fixture uses Chiikawa")
	resident.action = "home"
	resident.phase = "act"
	resident.remaining = 30.0
	village.venue_visits.cancel("chiikawa")
	_check(village.venue_visits.reserve("chiikawa", "home", "home_chiikawa", 1) >= 0
		and village.venue_visits.arrive("chiikawa"), "fixture puts Chiikawa inside")
	village.tick_game(0.25)
	_check(dream.visible and dream.remaining > 0.0, "late-night visit reveals the elephant dream")
	village.venue_panel.hide()
	village.tick_game(0.25)
	_check(not dream.visible, "closing the house clears the dream")
	village.venue_panel.show()
	village.tick_game(0.25)
	_check(not dream.visible and village.materials == material_count, "dream does not repeat or grant resources")
	_dispose(village)
	print("IDLE BLACK CLOCK STAR WORLD %s (%d checks)" % ["PASS" if failures == 0 else "FAIL", checks])
	quit(0 if failures == 0 else 1)
