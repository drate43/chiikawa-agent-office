extends Node

# F2 overlay for the selected agent: what the Bridge reported (real) versus what the game staged.
# Modules report their own performances through log_staged(); real events are the registry records.
# Shows no prompts, commands or paths: only enums, ids and event names the registry already holds.
const ActionClips := preload("res://scripts/action_clips.gd")
const MAX_ENTRIES := 20
const REAL_COLOR := Color("#7fd18b")
const STAGED_COLOR := Color("#e8b66a")

var world
var panel: PanelContainer
var body: RichTextLabel
var staged := {} # key -> [{at, text}]
var refresh_remaining := 0.0


func _ready() -> void:
	name = "DebugOverlay"
	panel = PanelContainer.new()
	panel.name = "DebugPanel"
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#1f2f27", 0.92)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", style)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	body = RichTextLabel.new()
	body.name = "DebugText"
	body.bbcode_enabled = true
	body.fit_content = true
	body.scroll_active = false
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_theme_font_size_override("normal_font_size", 13)
	panel.add_child(body)
	world.get_node("../CanvasLayer").add_child(panel)
	panel.hide()
	get_viewport().size_changed.connect(_place)


# The one shared entry for game-made performances (social, guests, riverside, staff gestures, reactions).
func log_staged(key: String, text: String) -> void:
	if key.is_empty():
		return
	var entries: Array = staged.get(key, [])
	entries.append({"at": Time.get_unix_time_from_system() * 1000.0, "text": text})
	if entries.size() > MAX_ENTRIES:
		entries.pop_front()
	staged[key] = entries


# Last MAX_ENTRIES events of the key, oldest first: registry records are real (Mock ones are simulated, so staged).
func timeline(key: String) -> Array:
	var rows: Array = []
	for event in world.registry.recent(key, MAX_ENTRIES):
		rows.append({"at": float(event.at), "staged": bool(event.simulated),
			"text": "%s · %s%s" % [event.kind, event.activity, " (Mock)" if event.simulated else ""]})
	for entry in staged.get(key, []):
		rows.append({"at": float(entry.at), "staged": true, "text": entry.text})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at < b.at)
	return rows.slice(maxi(0, rows.size() - MAX_ENTRIES))


func toggle() -> void:
	panel.visible = not panel.visible
	if panel.visible:
		_place()
		refresh()


# F2 follows the T/G rule: not while another control has focus or the help is open.
func handle_unhandled_input(event: InputEvent) -> bool:
	if not (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F2):
		return false
	var focus_owner := get_viewport().gui_get_focus_owner()
	if world.control_panel.controls_help.visible or (focus_owner != null and focus_owner != world.monitor_panel.agent_list):
		return true
	toggle()
	get_viewport().set_input_as_handled()
	return true


func _process(delta: float) -> void:
	if not panel.visible:
		return
	refresh_remaining -= delta
	if refresh_remaining <= 0.0:
		refresh_remaining = 0.25
		refresh()


func _place() -> void:
	var viewport_size: Vector2 = world.get_viewport_rect().size
	var left := 296.0 if viewport_size.x >= 1100.0 else 12.0
	panel.position = Vector2(left, 88.0)
	panel.size = Vector2(clampf(viewport_size.x - left - 418.0, 280.0, 460.0), 0.0)


func refresh() -> void:
	var key: String = world.monitor_panel.selected_key
	var record: Dictionary = world.registry.records.get(key, {})
	if record.is_empty():
		body.text = "[b]디버그 · F2로 닫기[/b]\n선택한 에이전트가 없습니다."
		return
	var lines := PackedStringArray(["[b]디버그 · F2로 닫기[/b]"])
	lines.append("%s · key %s · %s" % [_safe(record.get("characterName", "")), _safe(key), _safe(record.get("provider", ""))])
	var source: Dictionary = record.get("activitySource", {})
	var confidence := String(source.get("confidence", ""))
	if confidence.is_empty():
		confidence = "해당 없음 (Mock)" if record.get("provider") == "mock" else "정보 없음"
	lines.append("활동 %s · confidence %s" % [_safe(record.get("currentActivity", "unknown")), _safe(confidence)])
	var index: int = world.actor_keys.find(key)
	if index >= 0:
		var controller = world.controllers[index]
		var point: String = "없음" if controller.action_point == null else controller.action_point.interaction_id
		lines.append("행동 %s · 구역 %s · 지점 %s" % [controller.behavior_state, controller.zone_name, _safe(point)])
		var clip: Dictionary = world.agents[index].clip_status()
		lines.append("클립 %s · 출처 %s" % [_safe(clip.id), "계약 클립 (action_clips.gd)" if clip.contract else "플레이스홀더 모션"])
		var behavior: String = ActionClips.ACTION_TYPE_BEHAVIOR.get(controller.current_action_type, controller.current_action_type)
		lines.append("canon_status %s (%s)" % [ActionClips.BEHAVIOR_CANON.get(behavior, "정보 없음"), _safe(behavior)])
	else:
		lines.append("임시 주민 액터: 행동 판정·계약 클립 없음")
	lines.append("[color=#%s]● 실제 이벤트 (Bridge·Orca)[/color]  [color=#%s]● 연출 (게임이 만든 것)[/color]" % [REAL_COLOR.to_html(false), STAGED_COLOR.to_html(false)])
	var rows := timeline(key)
	for row in rows:
		var parts := Time.get_datetime_dict_from_unix_time(int(row.at / 1000.0))
		lines.append("[color=#%s]%s %02d:%02d:%02d %s[/color]" % [(STAGED_COLOR if row.staged else REAL_COLOR).to_html(false),
			"연출" if row.staged else "실제", parts.hour, parts.minute, parts.second, _safe(row.text)])
	if rows.is_empty():
		lines.append("이벤트 없음")
	body.text = "\n".join(lines)


# Escape '[' so event text can never inject BBCode.
func _safe(value: Variant) -> String:
	return String(value).replace("[", "[lb]")
