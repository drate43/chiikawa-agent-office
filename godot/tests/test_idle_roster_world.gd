extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
const ALL_IDS := ["chiikawa", "hachiware", "usagi", "shisa", "kani", "rakko", "kurimanju", "momonga"]
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("IDLE ROSTER WORLD FAIL: " + message)


func _village(path: String) -> Node:
	var village := SCENE.instantiate()
	village.save_path = path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	return village


func _check_place_choices(village: Node) -> void:
	var expected: Array[String] = ["郎 · 라멘 가게"]
	for resident: Dictionary in village.content.residents:
		expected.append({"chiikawa": "치이카와의 집", "hachiware": "하치와레의 동굴"}.get(resident.id, String(resident.name) + "의 한때 · 게임 연출"))
	expected.append_array(["포셰트 잠옷 노점", "일감 표 · 풀 제출", "헌책방", "검정 공부 자리"])
	var choices: Array[String] = []
	for index in range(village.venue_selector.item_count):
		choices.append(village.venue_selector.get_item_text(index))
	_check(choices == expected, "place selector lists the current homes and every public place exactly once")
	_check(not choices.has("우사기 쉼터") and not village.roster_catalog.usagi.has("home_visual") and village._arrival_cue("home", "usagi") == "우나…",
		"Usagi returns to open grass and the bubble is a short call")
	village._open_venue_panel()
	for index in range(choices.size()):
		village.venue_selector.select(index)
		village.venue_selector.item_selected.emit(index)
		_check(village.venue_caption.text.begins_with(choices[index]), "place selection opens " + choices[index])
		if choices[index] in ["헌책방", "검정 공부 자리"]:
			_check(village.armor_status.text.contains("검정 합격") == (choices[index] == "검정 공부 자리"),
				"only the study area explains the exam")
	village.venue_selector.select(0)
	village.venue_panel.hide()


func _run() -> void:
	var path := "/private/tmp/idle-roster-world-%d.json" % OS.get_process_id()
	for suffix in ["", ".tmp", ".bak"]:
		DirAccess.remove_absolute(path + suffix)
	var village := _village(path)
	var seen := {}
	for actor in village.resident_nodes:
		seen[actor.character_id] = true
	for id in ALL_IDS:
		_check(seen.has(id), "default cast includes " + id)
	_check(village.resident_nodes.size() == 8 and village.content.residents.size() == 8
		and seen.size() == 8 and village.roster.available().is_empty(),
		"new village presents all eight distinct residents without admission")
	_check_place_choices(village)
	_check(village.path_graph.has_point(13), "candidate homes remain connected")
	village.game_seconds = 90.0
	village.tick_game(15.0)
	_check(not village.visitor_node.visible and village.resident_states.size() == 8,
		"resident Kurimanju is not duplicated as a visitor")
	village._save_game()
	village.queue_free()
	await process_frame
	var restored := _village(path)
	_check(restored.resident_nodes.size() == 8 and restored.resident_nodes[7].character_id == "momonga",
		"full cast persists after restart")
	restored.roster_button.pressed.emit()
	_check(restored.roster_panel.visible and restored.roster_actions.chiikawa.disabled,
		"resident management opens and protects core residents")
	restored.roster_actions.kani.pressed.emit()
	_check(restored.resident_nodes.size() == 7 and not restored.resident_nodes.any(
		func(actor: Node2D) -> bool: return actor.character_id == "kani"),
		"the roster control removes the selected optional resident")
	_check_place_choices(restored)
	restored.queue_free()
	await process_frame
	var reduced := _village(path)
	_check(reduced.resident_nodes.size() == 7 and reduced.roster.available().has("kani"),
		"a later restart honors the player's removal")
	_check_place_choices(reduced)
	reduced.queue_free()
	await process_frame
	for suffix in ["", ".tmp", ".bak"]:
		DirAccess.remove_absolute(path + suffix)
	var old_save := FileAccess.open(path, FileAccess.WRITE)
	old_save.store_string(JSON.stringify({"schema_version": 2, "materials": 7,
		"discovered_scenes": {"daily_work": 1}, "roster": {"residents": [
			{"character_id": "chiikawa", "home_id": "chiikawa"},
			{"character_id": "hachiware", "home_id": "hachiware"},
			{"character_id": "usagi", "home_id": "usagi"}]},
		"saved_at": int(Time.get_unix_time_from_system())}))
	old_save.close()
	var migrated := _village(path)
	_check(migrated.resident_nodes.size() == 8 and migrated.materials == 7
		and int(migrated.discovered_scenes.get("daily_work", 0)) == 1,
		"old three-resident save gains the cast without losing progress")
	migrated._save_game()
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	_check(int(saved.get("roster_cast_version", 0)) == 1 and saved.roster.residents.size() == 8,
		"migration is marked after an ordinary save")
	migrated.queue_free()
	await process_frame
	for suffix in ["", ".tmp", ".bak"]:
		DirAccess.remove_absolute(path + suffix)
	print("IDLE ROSTER WORLD: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
