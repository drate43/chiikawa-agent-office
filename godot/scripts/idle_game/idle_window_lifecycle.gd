extends Node

const FrameRateRules := preload("res://scripts/rules/frame_rate_rules.gd")
const DiaryRules := preload("res://scripts/rules/diary_rules.gd")
const BACKGROUND_FPS := 30

var village: Node
var focused := true
var seconds_since_input := 0.0
var away_seconds := 0.0
var away_log_count := 0
var away_materials := 0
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
		_apply_fps()


func on_focus_changed(is_focused: bool) -> String:
	if focused == is_focused:
		return ""
	focused = is_focused
	if not focused:
		away_seconds = 0.0
		var before: Dictionary = village.game_snapshot()
		# The runtime activity log is append-only, so this offset marks the start of the absence.
		away_log_count = before.activity_log.size()
		away_materials = int(before.materials)
		_apply_fps()
		return ""
	seconds_since_input = 0.0
	_apply_fps()
	if away_seconds < DiaryRules.AWAY_MIN_SECONDS:
		return ""
	var after: Dictionary = village.game_snapshot()
	var count := maxi(0, after.activity_log.size() - away_log_count)
	var change := int(after.materials) - away_materials
	if count == 0 and change == 0:
		return ""
	var lines := PackedStringArray(["자리를 비운 동안의 마을 관찰"])
	var activity := _latest_resident_activity(after.activity_log)
	if not activity.is_empty():
		lines.append(activity)
	var totals := PackedStringArray()
	if count > 0:
		totals.append("생활 기록 %d건" % count)
	if change != 0:
		totals.append("가상 재료 %+d (현재 %d)" % [change, int(after.materials)])
	lines.append(" · ".join(totals))
	return "\n".join(lines)


func _latest_resident_activity(log: Array) -> String:
	var content: Dictionary = village.content
	for index in range(log.size() - 1, away_log_count - 1, -1):
		var record: Dictionary = log[index]
		var action: String = record.action
		if action in ["home", "dwell"] or not content.activities.has(action):
			continue
		var definition: Dictionary = content.activities[action]
		var scene_id: String = record.scene_id
		# A paired scene is assigned only to the record that completes it.
		if scene_id.is_empty() and bool(definition.get("paired", false)):
			continue
		var title := String(content.scenes.get(scene_id, {}).get("title", definition.get("cue", "")))
		for resident: Dictionary in content.residents:
			if resident.id == record.resident and not title.is_empty():
				return "%s · %s" % [resident.name, title]
	return ""


func tick(delta: float) -> void:
	seconds_since_input += maxf(0.0, delta)
	if not focused:
		away_seconds += maxf(0.0, delta)
	_apply_fps()


func current_fps() -> int:
	return FrameRateRules.foreground_fps(seconds_since_input) if focused else BACKGROUND_FPS


func _apply_fps() -> void:
	if applies_fps:
		Engine.max_fps = current_fps()


func _exit_tree() -> void:
	if applies_fps:
		Engine.max_fps = previous_fps
