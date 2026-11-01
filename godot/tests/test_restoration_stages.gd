extends SceneTree

# Multi-stage shared-shelter restoration: stage transitions, Claude/Codex session credit and dedup,
# JSON save/reload, corrupt-file recovery, legacy v1 migration, default-map site and celebration.
# Run: godot --headless --path godot --fixed-fps 60 --script res://tests/test_restoration_stages.gd
const RESTORATION := preload("res://scripts/community_restoration.gd")
var base := "user://restoration_stages_test_%d" % OS.get_process_id()
var failures := 0


func _check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error("RESTORATION STAGES FAIL: " + message)


func _session(key: String, lifecycle: String, extra: Dictionary = {}) -> Dictionary:
	var record := {"key": key, "provider": "codex" if key.begins_with("codex") else "claude", "lifecycle": lifecycle, "connectionStatus": "connected", "parentAgentId": ""}
	record.merge(extra, true)
	return record


func _complete(r, key: String) -> void:
	r.observe_session(_session(key, "running"))
	r.observe_session(_session(key, "completed"))


func _clean(path: String) -> void:
	for suffix in [".fixture.json", ".fixture.json.corrupt", ".fixture.json.tmp", ".fixture.cfg", ".live.json", ".live.cfg"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_clean(base)
	var r = RESTORATION.new()
	r.configure(base, true)
	_check(r.stages.size() >= 5 and r.stages.size() <= 8 and int(r.stages[0].at) == 0, "data defines 5-8 stages starting at 0")
	for i in range(1, r.stages.size()):
		_check(int(r.stages[i].at) > int(r.stages[i - 1].at) and not String(r.stages[i].get("toast", "")).is_empty(), "stage %d strictly increasing with a toast line" % i)
	var advanced: Array = []
	r.stage_advanced.connect(func(stage: Dictionary) -> void: advanced.append(stage.id))
	# Claude and Codex both count, unweighted.
	_complete(r, "claude:a")
	_check(r.credited == ["session:claude:a"] and r.stage_index() == 1 and advanced == [r.stages[1].id], "first confirmed Claude completion advances to stage 1")
	_complete(r, "codex:b")
	_check(r.credited.size() == 2 and r.is_open() and advanced.size() == 2, "Codex completion counts the same and opens the rest spot")
	# Dedup: same session's later turns, repeated snapshots, first-seen completed, children, mock, failures.
	_complete(r, "claude:a")
	r.observe_session(_session("codex:b", "completed"))
	r.observe_session(_session("claude:replay", "completed"))
	r.observe_session(_session("claude:child", "running", {"parentAgentId": "p"}))
	r.observe_session(_session("claude:child", "completed", {"parentAgentId": "p"}))
	r.observe_session({"key": "mock:0", "provider": "mock", "lifecycle": "running"})
	r.observe_session({"key": "mock:0", "provider": "mock", "lifecycle": "completed"})
	r.observe_session({"key": "orca:x", "provider": "orca", "lifecycle": "running"})
	r.observe_session({"key": "orca:x", "provider": "orca", "lifecycle": "completed"})
	r.observe_session(_session("claude:fail", "running"))
	r.observe_session(_session("claude:fail", "failed"))
	r.observe_session(_session("claude:fail", "completed"))
	r.observe_session(_session("claude:gap", "running"))
	r.observe_session(_session("claude:gap", "running", {"connectionStatus": "disconnected"}))
	r.observe_session(_session("claude:gap", "completed"))
	_check(r.credited.size() == 2 and advanced.size() == 2, "repeat turns, replays, children, mock/orca records, failures and gaps never credit")
	# Orca and session credits share one count.
	r.observe({"dispatchId": "orca-1", "outcome": "in_progress", "workerState": "running"})
	r.observe({"dispatchId": "orca-1", "outcome": "succeeded"})
	_check(r.credited.size() == 3 and r.stage_index() == 2, "Orca success adds to the same count without skipping")
	_complete(r, "claude:c")
	_check(r.stage_index() == 3 and advanced.back() == r.stages[3].id, "fourth completion raises the roof stage")
	# Saved and reloaded in a fresh object; the old session key still cannot credit again.
	var reloaded = RESTORATION.new()
	reloaded.configure(base, true)
	_check(reloaded.credited == r.credited and reloaded.stage_index() == 3, "JSON ledger reloads exact progress")
	_complete(reloaded, "claude:a")
	_check(reloaded.credited.size() == 4, "reloaded ledger keeps per-session dedup")
	_check(not FileAccess.file_exists(base + ".live.json"), "fixture never writes Live ledger")
	# Goal cap: no credit past the final stage.
	var key := 0
	while reloaded.credited.size() < reloaded.goal():
		_complete(reloaded, "codex:fill-%d" % key)
		key += 1
	_complete(reloaded, "codex:over")
	_check(reloaded.credited.size() == reloaded.goal() and reloaded.stage_index() == reloaded.stages.size() - 1, "final stage caps the ledger")
	# Corrupt JSON: moved aside, start from legacy v1 if present, never crash.
	var damaged := base + "_damaged"
	_clean(damaged)
	var legacy := ConfigFile.new()
	legacy.set_value("restoration", "dispatch_ids", ["legacy-a", "legacy-b"])
	legacy.save(damaged + ".fixture.cfg")
	var file := FileAccess.open(damaged + ".fixture.json", FileAccess.WRITE)
	file.store_string("{not json")
	file.close()
	var recovered = RESTORATION.new()
	recovered.configure(damaged, true)
	_check(recovered.credited == ["legacy-a", "legacy-b"] and recovered.is_open(), "corrupt JSON falls back to the v1 ledger")
	_check(FileAccess.file_exists(damaged + ".fixture.json.corrupt"), "corrupt file kept for inspection")
	_complete(recovered, "claude:after")
	var migrated = RESTORATION.new()
	migrated.configure(damaged, true)
	_check(migrated.credited == ["legacy-a", "legacy-b", "session:claude:after"], "next credit writes a valid JSON ledger")
	var empty := base + "_empty"
	_clean(empty)
	file = FileAccess.open(empty + ".fixture.json", FileAccess.WRITE)
	file.store_string("[1, 2]")
	file.close()
	var fresh = RESTORATION.new()
	fresh.configure(empty, true)
	_check(fresh.credited.is_empty() and fresh.stage_index() == 0 and not fresh.is_open(), "wrong-shape JSON without legacy starts at stage 0")
	# World: default map shows the site and a stage-up shows the toast and village log line.
	var main: Node = load("res://scenes/main.tscn").instantiate()
	var world = main.get_node("World")
	world.restoration_fixture_mode = true
	world.restoration_save_path = base + "_world"
	world.map_settings_path = "user://restoration_stages_map_%d.cfg" % OS.get_process_id()
	root.add_child(main)
	world.live_bridge.set_process(false)
	for frame in range(6): await physics_frame
	_check(not world.expanded_map and world.restoration_site.visible, "site visible on default map")
	_complete(world.restoration, "claude:world")
	_check(world.status_label.text.contains(world.restoration.stages[1].name) and world.restoration_site.celebrate_left > 0.0, "stage-up shows celebration toast")
	_check(world.debug_overlay.village_events.back().event_id == "restoration_" + world.restoration.stages[1].id, "stage-up logged as a village event")
	# Real bridge updates never enter the fixture ledger.
	world.live_bridge.session_update.emit(_session("claude:bridge", "running"))
	world.live_bridge.session_update.emit(_session("claude:bridge", "completed"))
	_check(world.restoration.credited.size() == 1, "bridge input cannot credit a fixture ledger")
	world.map_switcher.set_map_comparison(true)
	for frame in range(2): await process_frame
	_check(not world.restoration_site.visible, "expanded map uses the existing site instead")
	world.map_switcher.set_map_comparison(false)
	for frame in range(2): await process_frame
	_check(world.restoration_site.visible, "site returns on default map")
	for path in [base, damaged, empty, base + "_world"]:
		_clean(path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(world.map_settings_path))
	if failures > 0:
		print("RESTORATION STAGES FAIL: %d" % failures)
		quit(1)
		return
	print("RESTORATION STAGES PASS")
	quit(0)
