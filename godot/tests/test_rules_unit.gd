extends SceneTree

# Scene-free unit tests for scripts/rules/*. Run: godot --headless --path godot --script res://tests/test_rules_unit.gd
const OrcaRules := preload("res://scripts/rules/orca_rules.gd")
const ResidentRules := preload("res://scripts/rules/resident_rules.gd")
const MonitorRules := preload("res://scripts/rules/monitor_rules.gd")
const CameraMath := preload("res://scripts/rules/camera_math.gd")
const AssignmentRules := preload("res://scripts/rules/assignment_rules.gd")

var failures := 0


func _eq(label: String, got: Variant, want: Variant) -> void:
	if got != want:
		failures += 1
		push_error("RULES FAIL %s: got %s want %s" % [label, str(got), str(want)])


func _initialize() -> void:
	_orca()
	_resident()
	_monitor()
	_camera()
	_assignment()
	if failures > 0:
		quit(1)
		return
	print("RULES UNIT PASS")
	quit(0)


# Mirrors agent_slots.on_orca_snapshot: worker fields -> lifecycle + event.
func _classify(worker: Dictionary, first_seen: bool = true) -> Array:
	var categories: Array = worker.get("attentionCategories", [])
	var waiting := OrcaRules.is_waiting(String(worker.get("workerState", "unknown")), OrcaRules.needs_user(bool(worker.get("requiresAction", false)), categories))
	var lifecycle := OrcaRules.lifecycle(String(worker.get("outcome", "unknown")), String(worker.get("workerState", "unknown")), waiting)
	return [lifecycle, OrcaRules.event_name(lifecycle, first_seen)]


func _orca() -> void:
	var cases := [
		["succeeded", {"outcome": "succeeded", "workerState": "idle"}, ["completed", "worker_completed"]],
		["succeeded beats blocked", {"outcome": "succeeded", "workerState": "blocked"}, ["completed", "worker_completed"]],
		["outcome failed", {"outcome": "failed", "workerState": "running"}, ["failed", "worker_failed"]],
		["state failed", {"outcome": "unknown", "workerState": "failed"}, ["failed", "worker_failed"]],
		["outcome stopped", {"outcome": "stopped", "workerState": "running"}, ["interrupted", "worker_interrupted"]],
		["outcome abandoned", {"outcome": "abandoned"}, ["interrupted", "worker_interrupted"]],
		["outcome cancelled", {"outcome": "cancelled"}, ["interrupted", "worker_interrupted"]],
		["state stopped", {"workerState": "stopped"}, ["interrupted", "worker_interrupted"]],
		["state abandoned", {"workerState": "abandoned"}, ["interrupted", "worker_interrupted"]],
		["state cancelled", {"workerState": "cancelled"}, ["interrupted", "worker_interrupted"]],
		["blocked", {"workerState": "blocked"}, ["waiting", "worker_blocked"]],
		["question", {"workerState": "running", "requiresAction": true, "attentionCategories": ["question"]}, ["waiting", "worker_blocked"]],
		["approval", {"workerState": "running", "requiresAction": true, "attentionCategories": ["approval"]}, ["waiting", "worker_blocked"]],
		["input_required", {"workerState": "running", "requiresAction": true, "attentionCategories": ["input_required"]}, ["waiting", "worker_blocked"]],
		["unverifiable is not user action", {"workerState": "running", "requiresAction": true, "attentionCategories": ["unverifiable"]}, ["running", "worker_started"]],
		["category without requiresAction", {"workerState": "running", "requiresAction": false, "attentionCategories": ["question"]}, ["running", "worker_started"]],
		["running", {"workerState": "running"}, ["running", "worker_started"]],
		["empty worker", {}, ["running", "worker_started"]],
	]
	for item in cases:
		_eq("orca " + item[0], _classify(item[1]), item[2])
	_eq("running again is activity", _classify({"workerState": "running"}, false), ["running", "worker_activity"])
	_eq("waiting again stays blocked", _classify({"workerState": "blocked"}, false), ["waiting", "worker_blocked"])
	_eq("user_action_category order", OrcaRules.user_action_category(["input_required", "approval"]), "approval")
	_eq("user_action_category none", OrcaRules.user_action_category(["unverifiable"]), "")
	_eq("terminal completed", OrcaRules.is_terminal("completed"), true)
	_eq("terminal waiting", OrcaRules.is_terminal("waiting"), false)
	_eq("active connected running", OrcaRules.is_active({"connectionStatus": "connected", "lifecycle": "running"}), true)
	_eq("active disconnected", OrcaRules.is_active({"connectionStatus": "disconnected", "lifecycle": "running"}), false)
	_eq("active failed", OrcaRules.is_active({"connectionStatus": "connected", "lifecycle": "failed"}), false)


func _resident() -> void:
	var resident := {"provider": "orca", "worldRole": "resident", "connectionStatus": "connected"}
	_eq("resource researching", ResidentRules.confirmed_resource("running", "researching", {"worldRole": "resident", "connectionStatus": "connected"}), true)
	_eq("resource coding orca", ResidentRules.confirmed_resource("running", "coding", resident), true)
	_eq("resource coding non-orca", ResidentRules.confirmed_resource("running", "coding", {"provider": "claude", "worldRole": "resident", "connectionStatus": "connected"}), false)
	_eq("resource waiting lifecycle", ResidentRules.confirmed_resource("waiting", "coding", resident), false)
	_eq("resource requires action", ResidentRules.confirmed_resource("running", "coding", {"provider": "orca", "worldRole": "resident", "connectionStatus": "connected", "orcaRequiresAction": true}), false)
	_eq("resource worker role", ResidentRules.confirmed_resource("running", "coding", {"provider": "orca", "worldRole": "worker", "connectionStatus": "connected"}), false)
	_eq("resource disconnected", ResidentRules.confirmed_resource("running", "coding", {"provider": "orca", "worldRole": "resident", "connectionStatus": "disconnected"}), false)
	for item in [["coding", "meadow", "주민 · 잡초 뽑기 (게임)"], ["testing", "exam", "주민 · 시험 필기 (게임)"], ["debugging", "battle", "주민 · 토벌 (게임)"], ["planning", "study", "주민 · 독서 (게임)"], ["researching", "forest_marron", "주민 · 마롱글라세 채취 (게임)"]]:
		_eq("zone " + item[0], ResidentRules.resource_zone(item[0]), item[1])
		_eq("label " + item[0], ResidentRules.resource_label(item[0]), item[2])
	var zones := {"coding": "meadow", "reading": "library", "waiting_approval": "central"}
	for item in [["waiting", "coding", "hamlet"], ["running", "unknown", "hamlet"], ["running", "idle", "hamlet"], ["running", "waiting_approval", "central"], ["waiting", "waiting_approval", "central"], ["running", "coding", "meadow"], ["running", "reading", "library"]]:
		_eq("target %s/%s" % [item[0], item[1]], ResidentRules.target_zone(item[0], item[1], zones), item[2])
	_eq("status waiting", ResidentRules.status_text("waiting", "coding", "코딩"), "임시 주민 · 조치 필요")
	_eq("status unknown", ResidentRules.status_text("running", "unknown", ""), "임시 주민 · 상태 미확인")
	_eq("status activity", ResidentRules.status_text("running", "coding", "코딩"), "임시 주민 · 코딩")
	_eq("neutral idle", ResidentRules.is_neutral("running", "idle"), true)
	_eq("neutral unknown", ResidentRules.is_neutral("running", "unknown"), true)
	_eq("neutral waiting", ResidentRules.is_neutral("waiting", "idle"), false)
	_eq("neutral coding", ResidentRules.is_neutral("running", "coding"), false)
	_eq("indoor yes", ResidentRules.indoor_return(true, "idle", 0, true, false, false), true)
	_eq("indoor not neutral", ResidentRules.indoor_return(false, "idle", 0, true, false, false), false)
	_eq("indoor unknown activity", ResidentRules.indoor_return(true, "unknown", 0, true, false, false), false)
	_eq("indoor other home", ResidentRules.indoor_return(true, "idle", 1, true, false, false), false)
	_eq("indoor not expanded", ResidentRules.indoor_return(true, "idle", 0, false, false, false), false)
	_eq("indoor pending map", ResidentRules.indoor_return(true, "idle", 0, true, true, false), false)
	_eq("indoor requires action", ResidentRules.indoor_return(true, "idle", 0, true, false, true), false)


func _monitor() -> void:
	var orca := {"provider": "orca", "dispatchId": "Disp-ABC", "orcaTaskId": "task-1", "runId": "run-9", "connectionStatus": "connected", "lifecycle": "running", "orcaWorkerState": "running"}
	_eq("search empty", MonitorRules.matches_live_search(orca, ""), true)
	_eq("search dispatch ci", MonitorRules.matches_live_search(orca, "disp-a"), true)
	_eq("search run", MonitorRules.matches_live_search(orca, "run-9"), true)
	_eq("search miss", MonitorRules.matches_live_search(orca, "zzz"), false)
	_eq("search orca task id", MonitorRules.matches_live_search(orca, "task-1"), true)
	var live := {"provider": "claude", "key": "claude:s1", "taskProgress": {"taskId": "T-77"}}
	_eq("search live task", MonitorRules.matches_live_search(live, "t-77"), true)
	_eq("search fallback key ignored", MonitorRules.matches_live_search({"provider": "claude", "key": "k1", "taskProgress": {"taskId": "k1"}}, "k1"), false)
	_eq("search null fields", MonitorRules.matches_live_search({"provider": "claude"}, "x"), false)
	_eq("running orca", MonitorRules.is_running(orca), true)
	_eq("running orca unknown state", MonitorRules.is_running({"provider": "orca", "connectionStatus": "connected", "lifecycle": "running", "orcaWorkerState": "unknown"}), false)
	_eq("running mock", MonitorRules.is_running({"provider": "mock", "connectionStatus": "connected", "lifecycle": "running"}), false)
	_eq("running claude", MonitorRules.is_running({"provider": "claude", "connectionStatus": "connected", "lifecycle": "running"}), true)
	_eq("running claude waiting", MonitorRules.is_running({"provider": "claude", "connectionStatus": "connected", "lifecycle": "waiting"}), false)
	_eq("running terminal", MonitorRules.is_running({"provider": "claude", "connectionStatus": "connected", "lifecycle": "completed"}), false)
	_eq("running disconnected", MonitorRules.is_running({"provider": "claude", "connectionStatus": "disconnected", "lifecycle": "running"}), false)
	var base := {"provider": "orca", "connectionStatus": "connected", "lifecycle": "waiting", "orcaRequiresAction": true}
	var with_cats := func(cats: Array) -> Dictionary:
		var record := base.duplicate()
		record["orcaAttentionCategories"] = cats
		return record
	_eq("attention question", MonitorRules.confirmed_attention(with_cats.call(["question"])), "question")
	_eq("attention approval", MonitorRules.confirmed_attention(with_cats.call(["approval"])), "approval")
	_eq("attention input_required", MonitorRules.confirmed_attention(with_cats.call(["input_required"])), "input_required")
	_eq("attention unverifiable", MonitorRules.confirmed_attention(with_cats.call(["unverifiable"])), "")
	_eq("attention terminal", MonitorRules.confirmed_attention({"provider": "orca", "connectionStatus": "connected", "lifecycle": "failed", "orcaRequiresAction": true, "orcaAttentionCategories": ["question"]}), "")
	_eq("attention disconnected", MonitorRules.confirmed_attention({"provider": "orca", "connectionStatus": "disconnected", "lifecycle": "waiting", "orcaRequiresAction": true, "orcaAttentionCategories": ["question"]}), "")
	_eq("attention claude approval", MonitorRules.confirmed_attention({"provider": "claude", "connectionStatus": "connected", "lifecycle": "waiting", "currentActivity": "waiting_approval", "lastEvent": "approval"}), "approval")
	_eq("attention codex other event", MonitorRules.confirmed_attention({"provider": "codex", "connectionStatus": "connected", "lifecycle": "waiting", "currentActivity": "waiting_approval", "lastEvent": "tool"}), "")
	_eq("action input", MonitorRules.orca_action_label(true, ["question"]), "입력 필요")
	_eq("action recommend", MonitorRules.orca_action_label(true, ["unverifiable"]), "상태 확인 권장")
	_eq("action none", MonitorRules.orca_action_label(false, ["question"]), "없음")
	_eq("value null", MonitorRules.value_or_unknown(null), "정보 없음")
	_eq("value empty", MonitorRules.value_or_unknown(""), "정보 없음")
	_eq("value text", MonitorRules.value_or_unknown("x"), "x")
	_eq("time zero", MonitorRules.format_time(0.0), "정보 없음")
	_eq("time format", MonitorRules.format_time(3723000.0), "01:02:03")
	_eq("orca time null", MonitorRules.orca_activity_time(null), "정보 없음")
	_eq("orca time number", MonitorRules.orca_activity_time(3723000), "01:02:03")
	_eq("orca time text", MonitorRules.orca_activity_time("방금"), "방금")
	var row := {"provider": "claude", "runId": "r1", "characterName": "치이카와", "taskProgress": {"taskTitle": "빌드"}}
	_eq("filter pass", MonitorRules.passes_live_filters(row, "working", "", "all", "all", ""), true)
	_eq("filter run miss", MonitorRules.passes_live_filters(row, "working", "r2", "all", "all", ""), false)
	_eq("filter provider miss", MonitorRules.passes_live_filters(row, "working", "r1", "codex", "all", ""), false)
	_eq("filter status miss", MonitorRules.passes_live_filters(row, "working", "", "claude", "failed", ""), false)
	_eq("filter search miss", MonitorRules.passes_live_filters(row, "working", "", "all", "all", "zzz"), false)
	_eq("row label task", MonitorRules.live_row_label(row, "working"), "치이카와 · claude · 빌드")
	_eq("row label status", MonitorRules.live_row_label({"provider": "claude"}, "working"), "? · claude · working")
	var running := {"provider": "claude", "connectionStatus": "connected", "lifecycle": "running"}
	var idle := {"provider": "claude", "connectionStatus": "connected", "lifecycle": "waiting"}
	var seen := MonitorRules.observe_record(idle)
	_eq("highlight first sight", MonitorRules.should_highlight({}, seen), false)
	_eq("highlight started", MonitorRules.should_highlight(seen, MonitorRules.observe_record(running)), true)
	_eq("highlight unchanged", MonitorRules.should_highlight(seen, seen), false)
	_eq("highlight completed", MonitorRules.should_highlight(seen, MonitorRules.observe_record({"provider": "claude", "connectionStatus": "connected", "lifecycle": "completed"})), true)
	_eq("highlight disconnected", MonitorRules.should_highlight(seen, MonitorRules.observe_record({"provider": "claude", "connectionStatus": "disconnected", "lifecycle": "failed"})), false)
	_eq("highlight orca completed needs success", MonitorRules.should_highlight(MonitorRules.observe_record({"provider": "orca", "lifecycle": "running"}), MonitorRules.observe_record({"provider": "orca", "lifecycle": "completed", "orcaOutcome": "failed"})), false)
	_eq("info claude", MonitorRules.selected_info_text({"provider": "claude", "runId": "r1", "taskProgress": {"taskId": "t1"}, "currentActivity": "coding"}, "working", "k"),
		"Provider: claude\nTask: t1\nRun: r1\nStatus: working\nActivity: coding\nSource: LIVE")
	_eq("info fallback task id dropped", MonitorRules.selected_info_text({"provider": "mock", "taskProgress": {"taskId": "k"}}, "working", "k"),
		"Provider: mock\nStatus: working\nActivity: unknown\nSource: FIXTURE")
	_eq("info orca state", MonitorRules.selected_info_text({"provider": "orca", "dispatchId": "d1", "orcaWorkerState": "busy"}, "working", "k"),
		"Provider: orca\nWorker: d1\nStatus: busy\nActivity: unknown\nSource: LIVE")
	var event := {"entityType": "worker", "dispatchId": "d1", "runId": "r1", "eventType": "started", "receivedAt": "2026-10-25T01:02:03.000Z"}
	_eq("history no filter", MonitorRules.history_matches(event, "", ""), true)
	_eq("history run miss", MonitorRules.history_matches(event, "r2", ""), false)
	_eq("history worker hit", MonitorRules.history_matches(event, "r1", "d1"), true)
	_eq("history worker needs worker type", MonitorRules.history_matches({"entityType": "task", "dispatchId": "d1"}, "", "d1"), false)
	_eq("history row", MonitorRules.history_row_text(event), "01:02:03 · worker d1 · started")
	_eq("history same", MonitorRules.same_history_event(event, event.duplicate()), true)
	_eq("history differs", MonitorRules.same_history_event(event, {"entityType": "worker"}), false)
	_eq("history gap none", MonitorRules.history_gap_text([]), "")
	_eq("history gap open", MonitorRules.history_gap_text([{"startedAt": "a"}]), "Orca 조회 공백 1건 · 최근 a ~ 현재 (이 구간의 상태 변화는 확인할 수 없습니다.)")
	_eq("history detail lines", MonitorRules.history_detail_text(event).split("\n").size(), 13)


func _camera() -> void:
	var bounds := CameraMath.group_bounds([Vector2(100, 200), Vector2(300, 260)])
	_eq("bounds", bounds, Rect2(36, 80, 328, 220))
	_eq("bounds single", CameraMath.group_bounds([Vector2(10, 10)]), Rect2(-54, -110, 128, 160))
	var screen := Rect2(16, 88, 800, 600)
	var wide := CameraMath.group_target(Rect2(0, 0, 400, 300), screen, Vector2(832, 704), 3, false)
	_eq("fit zoom capped at 1.55", wide["zoom"], Vector2.ONE * 1.55)
	_eq("fits", wide["fits"], true)
	_eq("pair cap 1.4", CameraMath.group_target(Rect2(0, 0, 400, 300), screen, Vector2(832, 704), 2, false)["zoom"], Vector2.ONE * 1.4)
	_eq("pair with social cap 1.55", CameraMath.group_target(Rect2(0, 0, 400, 300), screen, Vector2(832, 704), 2, true)["zoom"], Vector2.ONE * 1.55)
	var huge := CameraMath.group_target(Rect2(0, 0, 4000, 3000), screen, Vector2(832, 704), 3, false)
	_eq("min zoom floor", huge["zoom"], Vector2.ONE * 0.8)
	_eq("does not fit", huge["fits"], false)
	# Centered target: screen centre lands where the viewport centre is, so position == bounds centre when they coincide.
	var centered := CameraMath.group_target(Rect2(0, 0, 400, 300), Rect2(0, 0, 800, 600), Vector2(800, 600), 3, false)
	_eq("centered position", centered["position"], Vector2(200, 150))


func _assignment() -> void:
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/character_role_preferences.json"))
	var preference_cases := [
		["Explore", ["kani", "hachiware"]], ["Plan", ["shisa"]], ["code-reviewer", ["kurimanju"]],
		["test-runner", ["rakko"]], ["debugger", ["rakko"]], ["general-purpose", ["usagi", "momonga"]],
		["statusline-setup", []], ["", []]]
	for item in preference_cases:
		_eq("preference " + item[0], AssignmentRules.preferred_characters(item[0], table), item[1])
	var cast := ["chiikawa", "hachiware", "usagi"]
	var pick_cases := [
		["main takes cast order", [true, true, true], [], 0],
		["main skips held", [false, true, true], [], 1],
		["Explore skips furuhonya (not cast) to hachiware", [true, true, true], ["furuhonya", "hachiware"], 1],
		["held preference falls back to cast order", [true, false, true], ["furuhonya", "hachiware"], 0],
		["general prefers usagi", [true, true, true], ["usagi", "momonga"], 2],
		["no walk art or full", [false, false, false], ["usagi"], -1]]
	for item in pick_cases:
		_eq("pick " + item[0], AssignmentRules.pick_index(cast, item[1], item[2]), item[3])
	var yield_cases := [
		["only mains", ["main", "main", "main"], -1],
		["last sub yields", ["sub", "main", "sub"], 2],
		["plain sub before preferred", ["main", "sub", "sub_preferred"], 1],
		["preferred sub when no other", ["sub_preferred", "main", "main"], 0]]
	for item in yield_cases:
		_eq("yield " + item[0], AssignmentRules.yield_index(item[1]), item[2])
	var label_cases := [
		["free villager", {}, "치이카와 · 자유 주민"],
		["mock record", {"provider": "mock"}, "치이카와 · 자유 주민"],
		["live project + task", {"provider": "claude", "projectName": "office", "taskProgress": {"taskTitle": "배정"}}, "치이카와 · office · 배정"],
		["orca task", {"provider": "orca", "projectName": "Orca", "taskTitle": "리뷰"}, "치이카와 · Orca · 리뷰"],
		["null title stays unknown", {"provider": "claude", "taskProgress": {"projectName": null, "taskTitle": null}}, "치이카와"]]
	for item in label_cases:
		_eq("label " + item[0], AssignmentRules.label("치이카와", item[1]), item[2])
