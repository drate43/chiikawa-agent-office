extends "res://tests/test_idle_armor_requests_world.gd"

const Memories := preload("res://scripts/idle_game/idle_memories.gd")


func _run() -> void:
	var village := _spawn()
	var book = village.guide.book
	var story: Memories = village.memories
	var cast := ["chiikawa", "hachiware"]
	var other := ["hachiware", "usagi"]
	var seen := {"snack_share": 1, "shared_shade": 1, "cushion_nap": 1}
	var catalog: Dictionary = village.roster_catalog
	var present: Array = village.roster.snapshot().residents
	var old := [
		{"scene_id": "cushion_nap", "resident_ids": ["usagi"], "status": "cancelled", "observed": true},
		{"scene_id": "snack_share", "resident_ids": cast, "status": "completed", "observed": true},
		{"scene_id": "shared_shade", "resident_ids": cast, "status": "completed", "observed": false},
	]
	story.restore(null, old, seen, catalog, present)
	_check(story.pending == cast and story.firsts.size() == 1, "legacy names require surviving completed observations")
	story.observe("shared_shade", other)
	_check(story.pending == cast and story.reunited.is_empty(), "unrelated shade visitors still earn a scene")
	story.observe("snack_share", other)
	_check(story.firsts.snack_share == cast and story.pending == cast, "the first cast is sticky")
	story.departure("hachiware")
	story.restore(story.snapshot(), old, seen, catalog, present)
	_check(story.pending.is_empty() and story.firsts.snack_share == cast, "departure clears the invitation only")
	story.observe("snack_share", other)
	story.observe("shared_shade", ["usagi", "hachiware"])
	_check(story.reunited == other and story.pending.is_empty(), "either participant can lead")
	var saved := story.snapshot()
	saved.pairs = [["chiikawa", "chiikawa"], [], "bad"]
	saved.reunited = ["usagi", "unknown"]
	saved.firsts.cushion_nap = "usagi"
	story.restore(saved, old, seen, catalog, present)
	_check(story.pending.is_empty() and story.reunited.is_empty() and not story.firsts.has("cushion_nap"), "invalid participants rejected")

	story.restore(null, [], {}, catalog, present)
	story.observe("snack_share", cast)
	story.observe("snack_share", other)
	story.restore(story.snapshot(), [], seen, catalog, present)
	_check(story.available_pair({"hachiware": 1, "usagi": 2}) == other, "a busy friend does not prevent another reunion")
	story.observe("shared_shade", other)
	_check(story.reunited == other and story.firsts.snack_share == cast, "later snack friends can also reunite without rewriting history")
	story.restore(null, [], {}, catalog, present)
	village._toggle_album()
	var stock: int = village.materials
	var visited := {}
	for i in Memories.CHAPTERS.size():
		for j in Memories.CHAPTERS[i][1].size():
			book._pick(j)
			visited[book.scene] = true
			_check(not book._go.text.is_empty() and not book._clue.text.is_empty(), "each page has a clue")
		book._turn(1)
	_check(visited.size() == village.content.scenes.size() and stock == village.materials and story.firsts.is_empty(), "browsing creates nothing")
	village.materials = 2
	book._pick(1)
	village.save_read_only = true
	book.refresh()
	_check(book._go.disabled, "read-only villages cannot spend")
	village.save_read_only = false
	book.refresh()
	book._go.pressed.emit()
	_check(village.placed_props.has("cushion") and village.materials == 0 and not village.album_panel.visible, "explicit place costs once")

	village.restoration_stage = village.content.restoration.stage_costs.size()
	village.discovered_scenes = seen
	story.observe("snack_share", cast)
	for i in 3:
		var state: Dictionary = village.resident_states[i]
		state.phase = "act"
		state.action = "rest"
		state.remaining = 2.5
		village.resident_nodes[i].visible = true
		state.last_rest_at = village.game_seconds
		state.last_meal_at = village.game_seconds
	village.live_requests[1] = {}
	village._try_reunion()
	_check(village.pair_session.is_empty(), "live sessions prevent invitation")
	_check(village._request_pair(0, "shared_shade") and village.pair_session.indices == [0, 2], "unrelated partner immediately eligible")
	village._cancel_pair()
	village.live_requests.clear()
	village.pair_cooldowns.shared_shade = 38.0
	village._try_reunion()
	_check(village.pair_session.is_empty(), "cooldown retained")
	village.pair_cooldowns.clear()
	village._try_reunion()
	_check(village.pair_session.get("indices", []) == [0, 1] and not village.pair_session.ready.values().has(true), "a reunion never skips a routine")
	village._cancel_pair()
	_check(story.reunited.is_empty(), "cancellation does not award a stamp")
	village._save_game()
	var path: String = village.save_path
	village.free()
	var reloaded := _spawn(path)
	_check(reloaded.memories.pending == cast and reloaded.memories.reunited.is_empty(), "a pending pair survives a restart")
	reloaded.memories.observe("shared_shade", ["hachiware", "chiikawa"])
	reloaded._save_game()
	reloaded.free()
	var last := _spawn(path)
	_check(last.memories.reunited == cast and last.memories.pending.is_empty(), "the stamp survives a restart")
	_dispose(last)
	print("IDLE MEMORIES: ", checks, " checks, ", failures, " failed")
	quit(1 if failures else 0)
