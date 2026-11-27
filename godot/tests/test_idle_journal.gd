extends SceneTree

const Journal := preload("res://scripts/idle_game/idle_journal.gd")
const NOW := 1794528000.0
var failures := 0
var checks := 0


func _initialize() -> void:
	_run()


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error("IDLE JOURNAL FAIL: " + message)


func _event(id: String, at: float = NOW) -> Dictionary:
	return {"event_id": id, "source": "virtual_life", "status": "completed", "observed": true,
		"action": "work", "scene_id": "daily_work", "resident_ids": ["chiikawa"],
		"at": at, "utc_offset_minutes": 540}


func _run() -> void:
	var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/village.json"))
	var journal := Journal.new()
	journal.configure(content)
	_check(journal.snapshot().entries.is_empty(), "no observed completion input means no diary entry")
	_check(journal.record(_event("life:1"), NOW), "observed virtual completion is accepted")
	_check(not journal.record(_event("life:1"), NOW), "duplicate completion is ignored")
	_check(journal.snapshot().entries.size() == 1, "duplicate does not change diary")
	var entry: Dictionary = journal.recent_entries()[0]
	_check(entry.title == content.scenes.daily_work.title and entry.names == ["치이카와"], "display text comes from local content")
	_check(entry.date == Time.get_date_string_from_unix_time(int(NOW) + 540 * 60), "day uses the observation's local timezone")
	for change in [{"source": "codex"}, {"status": "interrupted"}, {"observed": false},
			{"status": "snapshot"}, {"provider": "claude"}, {"sessionId": "real-session"},
			{"action": "live_work"}, {"resident_ids": ["unknown"]}, {"scene_id": "friends_greet"},
			{"at": INF}, {"at": NAN}, {"at": NOW + 1}, {"at": "today"},
			{"event_id": "private/task/prompt"}, {"resident_ids": ["chiikawa", "chiikawa"]},
			{"utc_offset_minutes": INF}, {"utc_offset_minutes": 9999}]:
		var invalid := _event("rejected")
		invalid.merge(change, true)
		_check(not journal.record(invalid, NOW), "reject non-life, unobserved or damaged entry: " + str(change))
	_check(journal.snapshot().entries.size() == 1, "rejected inputs never become discoveries")
	var pair := _event("life:pair")
	pair.action = "friend"
	pair.scene_id = "friends_greet"
	_check(not journal.record(pair, NOW), "partial pair completion is rejected")
	pair.resident_ids = ["chiikawa", "hachiware"]
	_check(journal.record(pair, NOW), "completed observed pair is one journal event")
	var plain := _event("life:extra", NOW - 86400)
	plain["prompt"] = "DO NOT PERSIST RAW PROMPTS"
	plain["title"] = "made up success"
	_check(journal.record(plain, NOW), "unrelated input cannot override local display fields")
	_check(not JSON.stringify(journal.snapshot()).contains("DO NOT PERSIST") and not JSON.stringify(journal.snapshot()).contains("made up success"), "serialization whitelists local diary fields")
	_check(journal.dates().size() == 2 and journal.entries_for_date(journal.dates()[0]).size() == 2, "date browser groups recent local days")
	_check(journal.recent_entries(0).is_empty() and journal.recent_entries(-1).is_empty(), "nonpositive query limits are empty")
	var external: Dictionary = journal.snapshot()
	external.entries[0].resident_ids.clear()
	_check(not journal.snapshot().entries[0].resident_ids.is_empty(), "snapshot does not expose mutable state")
	var recent := journal.recent_entries()
	recent[0].resident_ids.clear()
	_check(not journal.recent_entries()[0].resident_ids.is_empty(), "recent queries do not expose mutable state")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(journal.snapshot()))
	var restored := Journal.new()
	restored.configure(content)
	restored.load_snapshot(saved, NOW)
	_check(restored.snapshot() == journal.snapshot(), "JSON round trip preserves diary and duplicate IDs")
	_check(not restored.record(_event("life:1"), NOW), "loaded duplicate is ignored")
	for damaged in [null, {}, [], "broken", {"schema_version": 2, "entries": saved.entries},
			{"schema_version": 1, "entries": "broken"}]:
		restored.load_snapshot(damaged, NOW)
		_check(restored.snapshot().entries.is_empty(), "missing old-save journal and damaged shape recover empty")
	var bad_entry := _event("bad")
	bad_entry.at = "broken"
	var mixed: Array = saved.entries.duplicate(true)
	mixed.append(bad_entry)
	mixed.append(null)
	mixed.append(saved.entries[0])
	var provider_event := _event("actual-session")
	provider_event.provider = "orca"
	mixed.append(provider_event)
	restored.load_snapshot({"schema_version": 1, "entries": mixed}, NOW)
	_check(restored.snapshot().entries.size() == saved.entries.size(), "load preserves good rows and drops damage, actual events and duplicates")
	restored.load_snapshot(saved, NOW + Journal.MAX_AGE_SECONDS + 1)
	_check(restored.snapshot().entries.is_empty(), "restart expires old observations without generating offline entries")
	journal.configure(content)
	for index in range(Journal.MAX_ENTRIES + 20):
		journal.record(_event("bounded:%d" % index, NOW - 1000 + index), NOW)
	_check(journal.snapshot().entries.size() == Journal.MAX_ENTRIES, "count limit bounds memory and saves")
	_check(journal.snapshot().entries[0].event_id == "bounded:20" and journal.recent_entries(1)[0].event_id == "bounded:319", "retention keeps latest completions in predictable order")
	saved = journal.snapshot()
	restored.load_snapshot(saved, NOW)
	_check(restored.snapshot().entries.size() == Journal.MAX_ENTRIES, "load honors the same count limit")
	_check(not restored.record(_event("too-old", NOW - Journal.MAX_AGE_SECONDS - 1), NOW), "new stale input is rejected")
	journal.record(_event("new-day", NOW + Journal.MAX_AGE_SECONDS + 1), NOW + Journal.MAX_AGE_SECONDS + 1)
	_check(journal.snapshot().entries.size() == 1, "new observation prunes expired existing rows")
	journal.configure(content)
	for index in range(Journal.MAX_ENTRIES + 20):
		journal.record(_event("same-second:%d" % index), NOW)
	journal.record(_event("same-second:older", NOW - 1), NOW)
	var latest_ids: Array = journal.recent_entries(3).map(func(row: Dictionary) -> String: return row.event_id)
	_check(latest_ids == ["same-second:319", "same-second:318", "same-second:317"], "recent ties follow observation order")
	_check(journal.snapshot().entries[0].event_id == "same-second:20", "retention drops the oldest observed tie first")
	restored.load_snapshot(journal.snapshot(), NOW)
	_check(restored.snapshot() == journal.snapshot(), "loading preserves observation order across equal timestamps")
	print("IDLE JOURNAL: %s (%d checks)" % ["PASS" if failures == 0 else "FAIL", checks])
	print("AGENT_RESULT=" + JSON.stringify({"status": "PASS" if failures == 0 else "FAIL", "checks": checks, "failures": failures}))
	quit(0 if failures == 0 else 1)
