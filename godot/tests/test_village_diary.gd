extends SceneTree

# Village picture diary: save/load, damage recovery, caps, away summary text, and the live wiring.
const Rules := preload("res://scripts/rules/diary_rules.gd")
const DIARY := preload("res://scripts/village_diary.gd")
var failures: Array[String] = []
var live_finished := false
var path := "/tmp/chiikawa-village-diary-%d.json" % OS.get_process_id()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_rules()
	_storage()
	await _live()
	_expect(live_finished, "live wiring check did not finish (script error above)")
	DirAccess.remove_absolute(path)
	if not failures.is_empty():
		for failure in failures:
			push_error("VILLAGE DIARY FAIL: " + failure)
		quit(1)
		return
	print("VILLAGE DIARY PASS: parse/damage recovery, 7-day and count caps, away summary lines, save/load, completed event log + registry + focus notice, idle-input notice, 10-minute recap, no repeats, scene kept on busy days, F2 list, Orca requires-action, restart summary once, headless stays in memory")
	quit(0)


func _rules() -> void:
	var now := 1_000_000.0
	_expect(Rules.parse("{broken") == [] and Rules.parse("{\"a\": 1}") == [] and Rules.parse("") == [], "damaged JSON did not recover to empty")
	var mixed := Rules.parse(JSON.stringify([{"at": 1.0, "kind": "event", "title": "t", "names": []}, {"at": "x", "kind": "event"}, {"at": 2.0, "kind": "nope"}, 7]))
	_expect(mixed.size() == 1, "invalid entries were not dropped individually")
	var many: Array = []
	for index in range(Rules.MAX_ENTRIES + 20):
		many.append({"at": now - index, "kind": "event", "title": "e%d" % index, "names": []})
	many.append({"at": now - Rules.MAX_AGE_SECONDS - 1.0, "kind": "event", "title": "old", "names": []})
	var pruned := Rules.prune(many, now)
	_expect(pruned.size() == Rules.MAX_ENTRIES and pruned[-1].title == "e0" and pruned[0].title == "e%d" % (Rules.MAX_ENTRIES - 1), "count cap did not keep the latest, oldest first")
	_expect(Rules.prune([{"at": now - Rules.MAX_AGE_SECONDS - 1.0, "kind": "event", "title": "old", "names": []}], now).is_empty(), "age cap kept an old entry")
	_expect(Rules.join_names(["치이카와", "하치와레"]) == "치이카와와 하치와레" and Rules.join_names(["시사", "쿠리만쥬", "우사기"]) == "시사와 쿠리만쥬와 우사기", "name join wrong")
	_expect(Rules.join_names(["모몽", "우사기"]) == "모몽과 우사기" and Rules.with_subject("모몽") == "모몽이" and Rules.with_subject("하치와레") == "하치와레가", "batchim particles wrong")
	_expect(Rules.duration_text(37 * 60.0) == "37분" and Rules.duration_text(120 * 60.0) == "2시간" and Rules.duration_text(125 * 60.0) == "2시간 5분", "duration text wrong")
	var since := now - 600.0
	var happened := [
		{"at": since + 10.0, "kind": "event", "title": "둘이 함께 멍하니 있기", "names": ["치이카와", "하치와레"]},
		{"at": since + 20.0, "kind": "done", "title": "", "names": ["우사기"]},
		{"at": since + 30.0, "kind": "event", "title": "모몽가의 주목끌기", "names": ["모몽가"]},
		{"at": since - 5.0, "kind": "attention", "title": "", "names": ["시사"]}]
	_expect(Rules.away_summary(happened, now - 60.0, now).is_empty(), "short absence produced a summary")
	_expect(Rules.away_summary([], since, now).is_empty(), "empty absence produced a summary")
	var summary := Rules.away_summary(happened, since, now)
	var lines := summary.split("\n")
	_expect(lines.size() == 3 and lines[0] == "자리 비운 10분 동안 마을에서 (3건)", "summary header wrong: " + summary)
	_expect(lines[1] == "· 우사기가 맡은 일을 끝냈대요" and lines[2].contains("모몽가의 주목끌기") and lines[2].ends_with("· 모몽가"), "summary priority/lines wrong: " + summary)
	_expect(not summary.contains("시사"), "entry before the absence leaked into the summary")
	var one := Rules.away_summary([happened[0]], since, now).split("\n")
	_expect(one.size() == 2 and one[1].contains("「둘이 함께 멍하니 있기」") and one[1].ends_with("치이카와와 하치와레"), "single event line wrong")
	var busy := [
		{"at": since + 10.0, "kind": "event", "title": "갑자기 뛰쳐나가는 우사기", "names": ["우사기"]},
		{"at": since + 20.0, "kind": "attention", "title": "", "names": ["치이카와"]},
		{"at": since + 30.0, "kind": "attention", "title": "", "names": ["하치와레"]},
		{"at": since + 40.0, "kind": "done", "title": "", "names": ["모몽가"]}]
	var busy_lines := Rules.away_summary(busy, since, now).split("\n")
	_expect(busy_lines.size() == 3 and busy_lines[1] == "· 하치와레가 확인을 기다리고 있어요" and busy_lines[2].contains("갑자기 뛰쳐나가는 우사기"), "busy summary dropped the village scene: %s" % [busy_lines])
	var work_only := Rules.away_summary(busy.slice(1), since, now).split("\n")
	_expect(work_only.size() == 3 and work_only[2].contains("확인을 기다리고"), "work-only summary should keep work lines")
	_expect(not Rules.away_summary(busy, since, now, since + 25.0).contains("치이카와"), "entries already summarized came back")
	_expect(Rules.away_summary(busy, since, now, since + 40.0).is_empty(), "nothing new still produced a summary")
	_expect(Rules.away_summary(busy, since, now, -INF, true).begins_with("그림일기 한 장 · 지난 10분 동안 마을에서"), "recap header wrong")


func _storage() -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("{not json")
	file.close()
	var diary = DIARY.new(null, path)
	_expect(diary.entries.is_empty(), "damaged file did not load as empty")
	diary.record("event", "C", "산책", ["치이카와", "", "mob", "치이카와"])
	_expect(diary.entries.size() == 1 and diary.entries[0].names == ["치이카와"], "names were not cleaned")
	var reloaded = DIARY.new(null, path)
	_expect(reloaded.entries.size() == 1 and reloaded.entries[0].title == "산책" and reloaded.entries[0].kind == "event", "saved diary did not reload")
	diary.free()
	reloaded.free()


func _live() -> void:
	root.size = Vector2i(900, 600)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world = main.get_node("World")
	world.live_bridge.set_process(false)
	for _frame in range(8):
		await process_frame
	var diary = world.debug_overlay.diary
	_expect(diary.save_path.is_empty(), "headless world diary must not touch user://")
	# Freeze the village so only the fixture writes the diary.
	world.set_process(false)
	world.mock_demo.scenario_remaining = -1.0
	diary.set_process(false)
	diary.poll_remaining = 1e9
	diary.entries.clear()
	var registry_before: Dictionary = world.registry.records.duplicate(true)
	world.debug_overlay.log_village_event("C", "둘이 함께 멍하니 있기", ["chiikawa", "hachiware"], "시작")
	diary._copy_new_log_entries(world.debug_overlay.village_events)
	_expect(diary.entries.is_empty(), "started event was recorded before completion")
	world.debug_overlay.log_village_event("C", "둘이 함께 멍하니 있기", ["chiikawa", "hachiware"], "중단", "activity_changed")
	diary._copy_new_log_entries(world.debug_overlay.village_events)
	_expect(diary.entries.is_empty(), "interrupted event was recorded")
	world.debug_overlay.log_village_event("venue", "가게에서 나옴", ["chiikawa"], "종료")
	world.debug_overlay.log_village_event("C", "둘이 함께 멍하니 있기", ["chiikawa", "hachiware"], "시작")
	world.debug_overlay.log_village_event("C", "둘이 함께 멍하니 있기", ["chiikawa", "hachiware"], "종료")
	diary._copy_new_log_entries(world.debug_overlay.village_events)
	diary._copy_new_log_entries(world.debug_overlay.village_events)
	_expect(diary.entries.size() == 1 and diary.entries[0].names == ["치이카와", "하치와레"], "completed event not recorded once or venue visit leaked: %s" % [diary.entries])
	_expect(world.registry.records == registry_before, "diary changed the registry")
	world.registry.records["diary:s1"] = {"provider": "claude", "lifecycle": "running", "currentActivity": "coding", "characterName": "우사기", "connectionStatus": "connected"}
	diary.observe_registry()
	_expect(diary.entries.size() == 1, "first-seen status was recorded")
	world.registry.records["diary:s1"]["lifecycle"] = "completed"
	diary.observe_registry()
	_expect(diary.entries.size() == 2 and diary.entries[-1].kind == "done" and diary.entries[-1].names == ["우사기"], "completion not recorded")
	world.registry.records["diary:s1"]["lifecycle"] = "running"
	diary._on_session_update({})
	world.registry.records["diary:s1"]["lifecycle"] = "completed"
	diary._on_session_update({})
	_expect(diary.entries.size() == 3 and diary.entries[-1].kind == "done" and diary.entries[-1].names == ["우사기"], "session_update hook did not observe registry immediately")
	diary.entries.pop_back()
	world.registry.records.erase("diary:s1")
	diary.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	diary.away_since -= 400.0
	diary.last_summary_at = diary.away_since
	for entry in diary.entries:
		entry.at = diary.away_since + 10.0
	diary.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	_expect(diary.notice != null and diary.notice.visible and diary.notice_label.text.contains("우사기가 맡은 일을 끝냈대요") and diary.notice_label.text.contains("둘이 함께 멍하니 있기"), "away notice not shown")
	_expect(diary.notice.get_parent() == main.get_node("CanvasLayer"), "notice not in the UI layer")
	diary.notice_remaining = 0.01
	diary._process(0.02)
	_expect(not diary.notice.visible, "notice did not hide by itself")
	diary.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	diary.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	_expect(not diary.notice.visible, "short absence showed a notice")
	# Watching without clicking: input after a quiet spell, then the 10-minute recap.
	var now: float = Time.get_unix_time_from_system()
	diary.last_summary_at = now - 300.0
	diary.last_input_at = now - 400.0
	diary.record("event", "V03", "갑자기 뛰쳐나가는 우사기", ["usagi"])
	diary.entries[-1].at = now - 100.0
	diary._input(InputEventMouseMotion.new())
	_expect(diary.notice.visible and diary.notice_label.text.contains("갑자기 뛰쳐나가는 우사기") and not diary.notice_label.text.contains("둘이 함께"), "input after idle did not show only the new scene: " + diary.notice_label.text)
	diary.notice.hide()
	diary.last_input_at = now - 400.0
	diary._input(InputEventMouseMotion.new())
	_expect(not diary.notice.visible, "same summary repeated on the next return")
	diary.last_input_at = now - 10.0
	diary._input(InputEventMouseMotion.new())
	_expect(not diary.notice.visible, "short idle showed a notice")
	diary.maybe_recap()
	_expect(not diary.notice.visible, "recap ignored the cooldown")
	# Everything so far was summarized 12 minutes ago; with nothing new the recap stays quiet.
	for entry in diary.entries:
		entry.at = now - 800.0
	diary.last_summary_at = now - 700.0
	diary.maybe_recap()
	_expect(not diary.notice.visible, "recap shown with nothing new")
	diary.record("done", "diary:s2", "", ["하치와레"])
	diary.maybe_recap()
	_expect(diary.notice.visible and diary.notice_label.text == "그림일기 한 장 · 지난 11분 동안 마을에서\n· 하치와레가 맡은 일을 끝냈대요", "10-minute recap not shown or repeated old entries: " + diary.notice_label.text)
	diary.notice.hide()
	diary.maybe_recap()
	_expect(not diary.notice.visible, "recap repeated right after showing")
	world.debug_overlay.toggle()
	var text: String = world.debug_overlay.body.get_parsed_text()
	_expect(text.contains("마을 그림일기") and text.contains("우사기가 맡은 일을 끝냈대요"), "F2 does not list the diary")
	world.debug_overlay.toggle()
	# Orca needs-action alert: one attention entry per change, never on first sight.
	diary.entries.clear()
	world.registry.records["diary:orca"] = {"provider": "orca", "lifecycle": "running", "currentActivity": "coding", "characterName": "하치와레", "connectionStatus": "connected", "orcaRequiresAction": false}
	diary.observe_registry()
	world.registry.records["diary:orca"]["orcaRequiresAction"] = true
	diary.observe_registry()
	diary.observe_registry()
	_expect(diary.entries.size() == 1 and diary.entries[0].kind == "attention" and diary.entries[0].names == ["하치와레"], "Orca requires-action not recorded once: %s" % [diary.entries])
	world.registry.records.erase("diary:orca")
	# Restart: saved diary 10 minutes old -> one summary of sessions replayed with a later last event.
	var stamp: float = Time.get_unix_time_from_system()
	var saved := FileAccess.open(path, FileAccess.WRITE)
	saved.store_string(JSON.stringify([{"at": stamp - 600.0, "kind": "event", "id": "C", "title": "산책", "names": ["치이카와"]}]))
	saved.close()
	diary.configure(path)
	_expect(is_equal_approx(diary.restart_since, stamp - 600.0), "restart gap not detected")
	world.registry.records["diary:late"] = {"provider": "claude", "lifecycle": "completed", "currentActivity": "idle", "characterName": "우사기", "connectionStatus": "connected", "lastEventAt": (stamp - 60.0) * 1000.0}
	world.registry.records["diary:old"] = {"provider": "claude", "lifecycle": "completed", "currentActivity": "idle", "characterName": "모몽가", "connectionStatus": "connected", "lastEventAt": (stamp - 900.0) * 1000.0}
	diary.notice.hide()
	diary.observe_registry()
	diary.show_restart_summary()
	_expect(diary.notice.visible and diary.notice_label.text.begins_with("자리 비운 10분 동안") and diary.notice_label.text.contains("우사기가 맡은 일을 끝냈대요") and not diary.notice_label.text.contains("모몽가"), "restart summary wrong: " + diary.notice_label.text)
	diary.notice.hide()
	diary.show_restart_summary()
	_expect(not diary.notice.visible and diary.restart_since == 0.0, "restart summary shown twice")
	saved = FileAccess.open(path, FileAccess.WRITE)
	saved.store_string(JSON.stringify([{"at": stamp - 60.0, "kind": "event", "id": "C", "title": "산책", "names": []}]))
	saved.close()
	diary.configure(path)
	_expect(diary.restart_since == 0.0, "short gap armed a restart summary")
	diary.configure("")
	_expect(diary.restart_since == 0.0, "first run armed a restart summary")
	world.registry.records.erase("diary:late")
	world.registry.records.erase("diary:old")
	main.queue_free()
	await process_frame
	live_finished = true


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
