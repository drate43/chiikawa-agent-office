extends Node

# Village picture diary: keeps village life events and session completed/waiting moments in a small
# JSON file and shows a short "while you were away" when the window regains focus or input returns after
# AWAY_MIN_SECONDS, or every RECAP_SECONDS for a viewer who only watches. Each summary covers only new entries.
# Reads the shared event log, world_event_started (when village_world_events.gd has it) and registry status.
# Never writes the registry. Rules live in rules/diary_rules.gd.
const Rules := preload("res://scripts/rules/diary_rules.gd")
const SHOW_SECONDS := 12.0
const REGISTRY_POLL_SECONDS := 2.0

var world
var save_path := ""
var entries: Array = []
var away_since := 0.0
var notice: PanelContainer
var notice_label: Label
var notice_remaining := 0.0
var last_logged = null # last debug_overlay.village_events entry already copied
var uses_event_signal := false
var known_status := {} # registry key -> last seen status
var poll_remaining := 0.0
var last_input_at := 0.0
var last_summary_at := 0.0 # entries up to here were already summarized


# Headless runs (tests) stay in memory unless a path is injected, so the user's diary is never touched.
func _init(owner_world = null, path = null) -> void:
	name = "VillageDiary"
	world = owner_world
	last_input_at = _now()
	last_summary_at = last_input_at
	if path == null:
		path = "" if DisplayServer.get_name() == "headless" or owner_world == null else "user://village_diary_%s.json" % owner_world._user_scope
	configure(path)


func configure(path: String) -> void:
	save_path = path
	entries = []
	if not path.is_empty() and FileAccess.file_exists(path):
		entries = Rules.prune(Rules.parse(FileAccess.get_file_as_string(path)), _now())


func _ready() -> void:
	call_deferred("_connect_events")


func _connect_events() -> void:
	# world_events is created after the debug overlay; its signal may not exist yet in this build.
	if world != null and world.get("world_events") != null and world.world_events.has_signal("world_event_started"):
		world.world_events.world_event_started.connect(_on_world_event_started)
		uses_event_signal = true
	if world != null and world.get("live_bridge") != null and world.live_bridge.has_signal("session_update"):
		world.live_bridge.session_update.connect(_on_session_update)


func _on_session_update(_session: Dictionary) -> void:
	if world != null and world.get("registry") != null:
		observe_registry()


func _on_world_event_started(event_id, participants, text) -> void:
	var names: Array = []
	for participant in participants:
		var id = participant
		if participant is Dictionary:
			id = participant.get("character_id", participant.get("character", ""))
		names.append(id)
	record("event", String(event_id), String(text), names)


func record(kind: String, id: String, title: String, characters: Array) -> void:
	var names: Array = []
	for character in characters:
		var display := _display_name(String(character))
		if not display.is_empty() and not names.has(display):
			names.append(display)
	entries.append({"at": _now(), "kind": kind, "id": id, "title": title, "names": names})
	entries = Rules.prune(entries, _now())
	_save()


func _save() -> void:
	if save_path.is_empty():
		return
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		push_warning("마을 그림일기를 저장하지 못했습니다.")
		return
	file.store_string(JSON.stringify(entries))


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and away_since <= 0.0:
		away_since = _now()
	elif what == NOTIFICATION_WM_WINDOW_FOCUS_IN and away_since > 0.0:
		var summary := Rules.away_summary(entries, away_since, _now(), last_summary_at)
		away_since = 0.0
		if not summary.is_empty():
			show_notice(summary)


# Mouse or key after a quiet spell counts as coming back, even if the window never lost focus.
func _input(event: InputEvent) -> void:
	if not (event is InputEventMouseMotion or event is InputEventMouseButton or event is InputEventKey):
		return
	var now := _now()
	if now - last_input_at >= Rules.AWAY_MIN_SECONDS:
		var summary := Rules.away_summary(entries, last_input_at, now, last_summary_at)
		if not summary.is_empty():
			show_notice(summary)
	last_input_at = now


func maybe_recap() -> void:
	var now := _now()
	if now - last_summary_at >= Rules.RECAP_SECONDS:
		var summary := Rules.away_summary(entries, last_summary_at, now, last_summary_at, true)
		if not summary.is_empty():
			show_notice(summary)


func show_notice(text: String) -> void:
	if notice == null:
		_build_notice()
	notice_label.text = text
	notice.reset_size()
	var viewport_size: Vector2 = notice.get_viewport_rect().size
	notice.position = Vector2(maxf(12.0, (viewport_size.x - notice.size.x) * 0.5), 12.0)
	notice.show()
	notice_remaining = SHOW_SECONDS
	last_summary_at = _now()


func _build_notice() -> void:
	notice = PanelContainer.new()
	notice.name = "AwayDiaryNotice"
	# Same look as the attention notice (control_panel.gd), so it reads as the village talking.
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#fff9e6", 0.96)
	style.border_color = Color("#c9934d")
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(10)
	notice.add_theme_stylebox_override("panel", style)
	notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice_label = Label.new()
	notice_label.add_theme_color_override("font_color", Color("#304e35"))
	notice.add_child(notice_label)
	var host: Node = world.get_node("../CanvasLayer") if world != null and world.has_node("../CanvasLayer") else self
	host.add_child(notice)
	notice.hide()


func _process(delta: float) -> void:
	if notice != null and notice.visible:
		notice_remaining -= delta
		if notice_remaining <= 0.0:
			notice.hide()
	if world == null:
		return
	if not uses_event_signal and world.get("debug_overlay") != null:
		_copy_new_log_entries(world.debug_overlay.village_events)
	poll_remaining -= delta
	if poll_remaining <= 0.0:
		poll_remaining = REGISTRY_POLL_SECONDS
		if world.get("registry") != null:
			observe_registry()
		maybe_recap()


# The shared log keeps only its last 20; walk back to the last entry already copied.
func _copy_new_log_entries(shared_log: Array) -> void:
	var fresh: Array = []
	for index in range(shared_log.size() - 1, -1, -1):
		if is_same(shared_log[index], last_logged):
			break
		fresh.push_front(shared_log[index])
	if not shared_log.is_empty():
		last_logged = shared_log[-1]
	for entry in fresh:
		if entry.get("status") == "시작":
			record("event", String(entry.event_id), String(entry.title), entry.characters)


# Only transitions seen while running count: the first status of a key (reconnect/history replay) never does.
func observe_registry() -> void:
	for key in world.registry.records.keys():
		var status: String = world.registry.status(key)
		var before = known_status.get(key)
		known_status[key] = status
		if before == null or before == status:
			continue
		var character := String(world.registry.records[key].get("characterName", ""))
		if status == "completed":
			record("done", key, "", [character])
		elif status == "waiting_approval":
			record("attention", key, "", [character])


# Latest diary lines for the F2 panel, newest first.
func recent_lines(limit: int) -> PackedStringArray:
	var lines := PackedStringArray()
	for index in range(entries.size() - 1, maxi(-1, entries.size() - 1 - limit), -1):
		var parts := Time.get_datetime_dict_from_unix_time(int(entries[index].at))
		lines.append("%02d/%02d %02d:%02d %s" % [parts.month, parts.day, parts.hour, parts.minute, Rules.line(entries[index])])
	return lines


func _display_name(character: String) -> String:
	if character.is_empty() or character == "mob":
		return ""
	if world != null and world.get("agents") != null:
		for actor in world.agents:
			if actor.behavior_profile.character_id == character:
				return String(actor.behavior_profile.display_name)
	return character


func _now() -> float:
	return Time.get_unix_time_from_system()
