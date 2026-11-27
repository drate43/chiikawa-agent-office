extends "res://tests/test_idle_exploration_world.gd"


func _run() -> void:
	var village := _spawn(2015)
	var start := float(village.game_seconds)
	village._physics_process(0.1)
	_check(is_equal_approx(village.game_seconds, start), "manual simulation stays paused")
	village.set_process(true)
	village._process(0.1)
	_check(is_equal_approx(village.game_seconds, start), "presentation does not advance resident decisions")
	village._physics_process(0.1)
	_check(is_equal_approx(village.game_seconds, start + 0.1), "physics advances resident simulation exactly once")
	village.set_process(false)
	village.tick_game(0.2)
	_check(is_equal_approx(village.game_seconds, start + 0.3), "explicit simulation remains deterministic")
	_dispose(village)
	var failed := checks.any(func(row): return not row.ok)
	print("IDLE SIMULATION CLOCK: ", "FAIL" if failed else "PASS", " (", checks.size(), " checks)")
	quit(1 if failed else 0)
