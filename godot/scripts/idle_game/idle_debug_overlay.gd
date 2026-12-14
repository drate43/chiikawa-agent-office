extends Control

const LiveRules := preload("res://scripts/rules/idle_live_session_rules.gd")
const ACTIVITIES := ["coding", "researching", "planning", "reviewing", "testing", "debugging", "waiting_approval"]
const EVENTS := ["session_started", "session_end", "session_idle", "turn_completed", "turn_failed", "turn_interrupted", "approval", "input_required"]

var village: Node
var help_panel := PanelContainer.new()
var debug_panel := PanelContainer.new()
var help_text := Label.new()
var debug_text := Label.new()


func configure(source: Node) -> void:
	village = source
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	help_panel.position = Vector2(20, 110)
	help_panel.custom_minimum_size = Vector2(510, 0)
	help_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(help_panel)
	help_text.text = "조작 안내 · F1으로 닫기\n\nH  관람 모드 / 생활 선택 복원\n주민 클릭  주민과 실제 세션 상세\nAI 세션 버튼  연결 개수와 세션 목록\n휠 / + −  확대·축소\n방향키 / 왼쪽 또는 가운데 버튼 드래그  화면 이동\n0  전체 보기 · 미니맵 클릭  해당 위치 보기\nF  선택 주민 따라가기 / 해제\nT / G  실제 방문 중인 주민 순회 / 함께 보기\n[ / ]  세션 목록에서 이전 / 다음 선택\n생활 선택 버튼  소품 배치·복원·심기·식탁\n집·가게·공부 자리 클릭  장소와 방문 안내\n동쪽 토벌장 표지 클릭  조건이 맞으면 관찰·따라가기\nF2  실제 수신 상태와 게임 연출 확인"
	help_panel.add_child(help_text)
	help_panel.hide()
	debug_panel.position = Vector2(20, 110)
	debug_panel.custom_minimum_size = Vector2(580, 500)
	debug_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(debug_panel)
	var scroll := ScrollContainer.new()
	debug_panel.add_child(scroll)
	debug_text.custom_minimum_size.x = 540
	debug_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scroll.add_child(debug_text)
	debug_panel.hide()


func toggle_help() -> void:
	help_panel.visible = not help_panel.visible
	if help_panel.visible:
		debug_panel.hide()


func toggle_debug() -> void:
	debug_panel.visible = not debug_panel.visible
	if debug_panel.visible:
		help_panel.hide()
		refresh()


func refresh() -> void:
	var lines := PackedStringArray(["디버그 · F2로 닫기", "", "[실제 Provider 수신]"])
	var live: Dictionary = village.live_sessions.snapshot()
	lines.append("연결: %s · 초기 상태 수신 대기: %s" % ["연결됨" if live.connected else "연결 안 됨", "예" if live.awaiting_snapshot else "아니요"])
	if live.records.is_empty():
		lines.append("수신된 세션이 없습니다.")
	for key in live.records:
		var record: Dictionary = live.records[key]
		var state := LiveRules.classify(record)
		var provider := String(record.get("provider", ""))
		if provider not in ["claude", "codex", "orca"]:
			provider = "unknown"
		lines.append("%s · %s · 활동 %s" % [provider, state.text, _safe_value(record.get("currentActivity", ""), ACTIVITIES)])
		var history: Array = village.live_sessions.history_for(String(key))
		for entry: Dictionary in history.slice(maxi(0, history.size() - 5)):
			lines.append("  수신: %s · 활동 %s · 시각 %d" % [_safe_value(entry.get("lastEvent", ""), EVENTS), _safe_value(entry.get("currentActivity", ""), ACTIVITIES), int(entry.get("lastEventAt", 0))])
	lines.append_array(["", "[가상 게임 연출]"])
	var game: Dictionary = village.game_snapshot()
	lines.append("가상 재료: %d" % int(game.materials))
	for index in village.resident_nodes.size():
		var actor = village.resident_nodes[index]
		var state: Dictionary = game.resident_states[index]
		var waiting := float(state.get("traffic_wait_seconds", 0))
		var delay := " · 통행 대기 %.1f초" % waiting if waiting > 0.1 else ""
		lines.append("%s · 행동 %s · %s · 클립 %s%s" % [actor.character_id, String(state.get("action", "")),
			String(state.get("phase", "")), String(actor.sprite.animation), delay])
	lines.append("최근 생활 기록:")
	var entries: Array = game.activity_log
	for entry: Dictionary in entries.slice(maxi(0, entries.size() - 5)):
		lines.append("  %s · %s · 게임 시간 %.0f" % [String(entry.get("resident", "")), String(entry.get("action", "")), float(entry.get("time", 0.0))])
	debug_text.text = "\n".join(lines)


func _safe_value(value: Variant, allowed: Array) -> String:
	var text := String(value)
	return text if text in allowed else "unknown"
