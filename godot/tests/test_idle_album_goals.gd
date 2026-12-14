extends "res://tests/test_idle_armor_requests_world.gd"

const Goals := preload("res://scripts/rules/idle_album_goals.gd")


func _run() -> void:
	var village := _spawn()
	var book = village.guide.book
	var garden: Dictionary = village.content.garden
	var pair := ["chiikawa", "hachiware"]
	village.materials = 40
	village.discovered_scenes.daily_work = 1
	village._toggle_album()
	_check(book.scene == "snack_share" and book._intent.action == "snack_basket",
		"the snack page takes priority without a cushion")
	book._turn(-1)
	book._pick(1)
	_check(book.scene == "cushion_nap" and book._intent.action == "cushion",
		"the optional nap remains selectable")
	book._goal_link.pressed.emit()
	book._go.pressed.emit()
	village.discovered_scenes.snack_share = 1
	village.memories.observe("snack_share", pair)
	village._toggle_album()
	_check(book.scene == "shared_shade" and book._intent.kind == "restore",
		"the shade is next when the snack was shared")

	village.restoration_stage = village.content.restoration.stage_costs.size()
	village.discovered_scenes.shared_shade = 1
	village.memories.observe("shared_shade", pair)
	village.relationships.complete(pair[0], pair[1])
	village.relationships.complete(pair[1], pair[0])
	book.choose_next()
	_check(book.scene == "garden_flower" and "0/2종" in book._progress.text
		and "1/3쌍" in book._progress.text and "재회 도장" in book._progress.text,
		"reversed repeat visits count once and the existing stamp counts immediately")
	book._pick(1)
	_check(book._intent.action == "garden_berry" and not book._goal_link.visible,
		"choosing berries first does not suggest a second planting")
	book._pick(0)
	book._go.pressed.emit()
	village.garden_state.elapsed_game_seconds = garden.stage_seconds.back()
	book.choose_next()
	_check(book._intent.kind == "frame" and "0/2종" in book._progress.text,
		"maturity without a visit does not complete a crop")
	village.garden_state.observed_scene = true
	village.discovered_scenes.garden_flower = 2
	var stock: int = village.materials
	village.save_read_only = true
	book.choose_next()
	book._go.pressed.emit()
	_check(book._go.disabled and village.materials == stock and not village.garden_state.meal_prepared,
		"the album cannot buy a meal from a read-only save")
	village.save_read_only = false
	book.refresh()
	_check(book._intent.kind == "meal" and "1/2종" in book._progress.text, "one crop offers a meal")
	book._go.pressed.emit()
	book._go.pressed.emit()
	_check(village.garden_state.meal_prepared and village.materials == stock - int(garden.shared_meal_cost),
		"the album charges for the shared table exactly once")
	var path: String = village.save_path
	village.free()
	village = _spawn(path)
	book = village.guide.book
	village._toggle_album()
	_check(book._intent.action == "shared_meal" and book._intent.kind == "frame"
		and "1/2종" in book._progress.text and "공동 식탁" in village._next_return_choice(),
		"a prepared table survives restart without another charge")

	# Exercise the two completion callbacks without simulating the walk to the table.
	village.pair_session = {"indices": [0, 1]}
	village.pair_action = "shared_meal"
	for i in 2:
		village.resident_states[i].action = "shared_meal"
		village._finish_action(i)
	village.pair_session.clear()
	book.choose_next()
	_check(book.scene == "garden_berry" and book._intent.kind == "garden"
		and "식사 완료" in book._progress.text and "열매" in village._next_return_choice(),
		"the other variety follows the meal")
	village.discovered_scenes.garden_berry = 1
	village.relationships.complete("chiikawa", "usagi")
	book.choose_next()
	_check(book.scene == "friends_greet" and "2/3쌍" in book._progress.text
		and "치이카와" in book._progress.text, "the missing pair has a page with actual partners")
	village.relationships.complete("hachiware", "usagi")
	stock = village.materials
	village._save_game()
	village.free()
	village = _spawn(path)
	village._toggle_album()
	book = village.guide.book
	_check("모두 모았어요" in book._progress.text and not book._goal_link.visible
		and village.materials == stock and Goals.return_hint(village.garden_state, garden,
			stock, village.discovered_scenes, 3, true).is_empty(),
		"the saved milestones grant nothing and do not recommend an already seen crop")
	_check(village.plant_garden("berry") and "모두 모았어요" in book._progress.text,
		"replanting resets only the current table, not the permanent goals")
	_dispose(village)
	print("IDLE ALBUM GOALS: ", checks, " checks, ", failures, " failed")
	quit(1 if failures else 0)
