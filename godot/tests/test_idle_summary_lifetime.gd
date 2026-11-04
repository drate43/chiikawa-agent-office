extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE SUMMARY LIFETIME FAIL: " + message)


func _run() -> void:
	var save_path := "/private/tmp/idle-summary-%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(save_path)
	var village := SCENE.instantiate()
	village.save_path = save_path
	root.add_child(village)
	village.set_process(false)
	var appeared := false
	for second in range(300):
		village.tick_game(1.0)
		if village.last_visit_report.contains("새 생활 장면"):
			appeared = true
			break
	_check(appeared, "a watched new scene shows a short notice")
	_check(village.summary_label.visible and not village.summary_label.text.is_empty(),
		"new-scene notice is visible when discovered")
	village.tick_game(6.25)
	_check(not village.summary_label.visible or village.summary_label.text.is_empty(),
		"new-scene notice disappears after six seconds")
	village.tick_game(1.0)
	_check(not village.summary_label.visible or village.summary_label.text.is_empty(),
		"an expired notice does not reappear without a new discovery")
	village.queue_free()
	DirAccess.remove_absolute(save_path)
	print("IDLE SUMMARY LIFETIME: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
