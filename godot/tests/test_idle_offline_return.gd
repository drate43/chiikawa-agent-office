extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE OFFLINE RETURN FAIL: " + message)


func _run() -> void:
	var save_path := "/private/tmp/idle-offline-return-%d.json" % OS.get_process_id()
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	_check(file != null, "fixture save file can be created")
	if file == null:
		quit(1)
		return
	file.store_string(JSON.stringify({"materials": 1, "placed_props": {"cushion": true},
		"discovered_scenes": {"daily_work": 2},
		"saved_at": int(Time.get_unix_time_from_system()) - 86400}))
	file.close()
	var village := SCENE.instantiate()
	village.save_path = save_path
	root.add_child(village)
	village.set_process(false)
	var snapshot: Dictionary = village.game_snapshot()
	_check(snapshot.materials == 4, "offline material gain is capped at three after a day")
	_check(snapshot.placed_props.has("cushion"), "placed village props survive an offline return")
	_check(snapshot.discovered_scenes.size() == 1 and int(snapshot.discovered_scenes.get("daily_work", 0)) == 2,
		"unwatched offline time does not invent album scenes")
	_check(village.album_button.text == "앨범 보기", "offline material gain does not invent unread scenes")
	_check(village.last_visit_report.contains("3개"), "return summary states the earned amount")
	_check(not village.last_visit_report.contains("수풀") and not village.last_visit_report.contains("꽃"),
		"a village without a planted garden keeps the material-only summary")
	_check(village.summary_label.visible, "return summary is visible on entry")
	village.tick_game(8.25)
	_check(not village.summary_label.visible or village.summary_label.text.is_empty(),
		"return summary disappears after eight seconds")
	village.queue_free()
	await process_frame
	DirAccess.remove_absolute(save_path)
	print("IDLE OFFLINE RETURN: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
