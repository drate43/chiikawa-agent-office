extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE ALBUM UNREAD FAIL: " + message)


func _run() -> void:
	var save_path := "/private/tmp/idle-album-unread-%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(save_path)
	var village := SCENE.instantiate()
	village.save_path = save_path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	_check(village.album_button.text == "앨범 보기", "new village has no unread badge")
	for second in range(300):
		village.tick_game(1.0)
		if not village.discovered_scenes.is_empty():
			break
	var discovered_count: int = village.discovered_scenes.size()
	_check(discovered_count > 0 and village.album_button.text == "앨범 보기 · 새 장면 %d" % discovered_count,
		"first discoveries add unread scene count")
	var scene_ids: Array = village.content.scenes.keys()
	village.album_button.pressed.emit()
	_check(village.album_panel.visible and village.album_seen_count == discovered_count and village.album_button.text == "앨범 보기",
		"opening the album marks current scenes as read")
	var before: Dictionary = village.world_events.snapshot()
	var stock: int = village.materials
	for page in [1, 2, 3, 0]:
		village.guide.select(page)
		_check(village.album_contents.visible == (page == 0) and village.guide.ticket.visible == (page == 2),
			"only the creature guide can request a hunt")
		if page != 0:
			_check(village.guide._entries.get_child_count() >= 8, "guide chapter lists the village cast")
	_check(village.world_event_creatures.portrait("X27") != null and village.world_event_creatures.portrait("missing") == null,
		"the field guide uses only existing pictures")
	_check(before.get("id") == village.world_events.snapshot().get("id") and stock == village.materials, "reading does not create an event or a reward")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	_check(int(saved.get("album_seen_count", -1)) == discovered_count, "read count is saved immediately")
	village.queue_free()
	await process_frame

	var returned := SCENE.instantiate()
	returned.save_path = save_path
	returned.live_bridge_enabled = false
	root.add_child(returned)
	returned.set_process(false)
	_check(returned.album_button.text == "앨범 보기" and returned.album_seen_count == discovered_count,
		"read state survives restart")
	for second in range(600):
		returned.tick_game(1.0)
		if returned.discovered_scenes.size() > discovered_count:
			break
	var new_scene_count: int = returned.discovered_scenes.size() - discovered_count
	_check(new_scene_count > 0 and returned.album_button.text == "앨범 보기 · 새 장면 %d" % new_scene_count,
		"a later distinct discovery restores the unread badge")
	returned.queue_free()
	await process_frame

	var all_seen := {}
	for scene_id in scene_ids:
		all_seen[scene_id] = 1
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"materials": 0, "discovered_scenes": all_seen,
		"album_seen_count": all_seen.size(), "saved_at": int(Time.get_unix_time_from_system())}))
	file.close()
	var repeated := SCENE.instantiate()
	repeated.save_path = save_path
	repeated.live_bridge_enabled = false
	root.add_child(repeated)
	repeated.set_process(false)
	for second in range(300):
		repeated.tick_game(1.0)
	_check(repeated.discovered_scenes.size() == all_seen.size() and repeated.album_button.text == "앨범 보기",
		"repeat views do not increase unread count")
	repeated.queue_free()
	await process_frame

	file = FileAccess.open(save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"discovered_scenes": {"daily_work": 2},
		"saved_at": int(Time.get_unix_time_from_system())}))
	file.close()
	var legacy := SCENE.instantiate()
	legacy.save_path = save_path
	legacy.live_bridge_enabled = false
	root.add_child(legacy)
	legacy.set_process(false)
	_check(legacy.album_button.text == "앨범 보기" and legacy.album_seen_count == 1,
		"older saves do not invent unread scenes")
	legacy.queue_free()
	await process_frame
	DirAccess.remove_absolute(save_path)
	print("IDLE ALBUM UNREAD: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
