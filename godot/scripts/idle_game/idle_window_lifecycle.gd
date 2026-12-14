extends Node

const FrameRateRules := preload("res://scripts/rules/frame_rate_rules.gd")
const DiaryRules := preload("res://scripts/rules/diary_rules.gd")
const BACKGROUND_FPS := 30
const QUIET_SECONDS := 45.0
const BACKGROUND_QUIET_SECONDS := 8.0

var village: Node
var focused := true
var automatic_observation := false
var seconds_since_input := 0.0
var away_seconds := 0.0
var away_log_count := 0
var away_materials := 0
# Kept for this run only. Unobserved activity is not a diary entry or a session event.
var last_away_report := ""
var previous_fps := 0
var applies_fps := false


func configure(source: Node) -> void:
	village = source
	set_process(false)
	previous_fps = Engine.max_fps
	applies_fps = DisplayServer.get_name() != "headless"
	_apply_fps()


func on_input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventMouse or event is InputEventGesture or event is InputEventScreenTouch or event is InputEventScreenDrag:
		seconds_since_input = 0.0
		# Do not move a button under an incoming click, or consume the H shortcut.
		if focused and (event is InputEventMouseMotion or (event is InputEventKey and event.pressed and event.keycode != KEY_H)):
			restore_controls()
		_apply_fps()


func on_focus_changed(is_focused: bool) -> String:
	if focused == is_focused:
		return ""
	focused = is_focused
	if not focused:
		away_seconds = 0.0
		# The runtime activity log is append-only, so this offset marks the start of the absence.
		away_log_count = village.activity_log.size()
		away_materials = village.materials
		_apply_fps()
		return ""
	seconds_since_input = 0.0
	restore_controls()
	_apply_fps()
	if away_seconds < DiaryRules.AWAY_MIN_SECONDS:
		return ""
	var count := maxi(0, village.activity_log.size() - away_log_count)
	var change := int(village.materials) - away_materials
	if count == 0 and change == 0:
		return ""
	var lines := PackedStringArray(["자리를 비운 동안의 마을 관찰"])
	var highlights := _away_highlights(village.activity_log)
	if not highlights.is_empty():
		lines.append(highlights[0])
	var totals := PackedStringArray()
	if count > 0:
		totals.append("생활 기록 %d건" % count)
	if change != 0:
		totals.append("가상 재료 %+d (현재 %d)" % [change, int(village.materials)])
	var total := " · ".join(totals)
	lines.append(total)
	var digest := PackedStringArray(["자리를 비운 동안 · %d분" % int(away_seconds / 60.0), total])
	digest.append_array(highlights)
	last_away_report = "\n".join(digest)
	return "\n".join(lines)


func _away_highlights(log: Array) -> PackedStringArray:
	var content: Dictionary = village.content
	var seen := {}
	var highlights := PackedStringArray()
	for index in range(log.size() - 1, away_log_count - 1, -1):
		var record: Dictionary = log[index]
		var action: String = record.action
		if seen.has(record.resident) or action in ["home", "dwell"] or not content.activities.has(action):
			continue
		var definition: Dictionary = content.activities[action]
		var scene_id: String = record.scene_id
		# A paired scene is assigned only to the record that completes it.
		if scene_id.is_empty() and bool(definition.get("paired", false)):
			continue
		var title := String(content.scenes.get(scene_id, {}).get("title", definition.get("cue", "")))
		for resident: Dictionary in content.residents:
			if resident.id == record.resident and not title.is_empty():
				highlights.append("%s · %s" % [resident.name, title])
				seen[record.resident] = true
				break
		if highlights.size() == 3:
			break
	return highlights


func tick(delta: float) -> void:
	seconds_since_input += maxf(0.0, delta)
	if not focused:
		away_seconds += maxf(0.0, delta)
	var quiet := seconds_since_input >= QUIET_SECONDS if focused else away_seconds >= BACKGROUND_QUIET_SECONDS
	if quiet and not village.observation_mode and village.settings.automatic_observation and village.can_fold_controls():
		automatic_observation = true
		village.set_observation_mode(true)
	_apply_fps()


func restore_controls() -> void:
	if automatic_observation:
		automatic_observation = false
		village.set_observation_mode(false)


func current_fps() -> int:
	return FrameRateRules.foreground_fps(seconds_since_input) if focused else BACKGROUND_FPS


func _apply_fps() -> void:
	if applies_fps:
		Engine.max_fps = current_fps()


func _exit_tree() -> void:
	if applies_fps:
		Engine.max_fps = previous_fps
