extends Node

# Agent overview rows, attention notice buttons, monitor refresh and the selected-agent behavior text.
# The panels/labels themselves are built by control_panel.gd and stay on the world.
var world
var overview_signature := ""
var attention_signature := ""


func refresh_overview() -> void:
	if world.overview_rows == null:
		return
	refresh_attention_notice()
	var rows := PackedStringArray()
	var row_indices: Array[int] = []
	for index in range(world.actor_keys.size()):
		var key: String = world.actor_keys[index]
		var record: Dictionary = world.registry.records.get(key, {})
		if record.is_empty():
			continue
		var progress: Dictionary = record.get("taskProgress", {})
		var title := "" if progress.get("taskTitle") == null else String(progress.get("taskTitle"))
		if title.is_empty():
			title = "시뮬레이션" if record.get("provider") == "mock" else "작업명 미관측"
		var activity := String(progress.get("currentActivity", record.get("currentActivity", "unknown")))
		var blocked := "" if progress.get("blockedReason") == null else String(progress.get("blockedReason"))
		var icon := activity_icon(activity, world.registry.status(key), blocked, String(progress.get("lifecycle", "")))
		var provider := String(record.get("provider", ""))
		var row := "%s %s · %s\n%s · %s%s" % [icon, record.get("characterName", "Agent %d" % (index + 1)),
			provider.capitalize(), title, activity, " · 조치 필요" if not blocked.is_empty() else ""]
		rows.append(row)
		row_indices.append(index)
		var state_label := worker_state_label(record, world.registry.status(key), activity, blocked)
		var bubble := state_label
		if provider == "orca" and not String(progress.get("taskTitle", "")).is_empty():
			var short_title: String = String(progress.taskTitle)
			bubble += "\n" + (short_title.substr(0, 11) + "…" if short_title.length() > 11 else short_title)
		if world.agent_badges[index].text != bubble:
			world.agent_badges[index].text = bubble
	var signature := "|".join(rows)
	if signature == overview_signature:
		return
	overview_signature = signature
	for child in world.overview_rows.get_children():
		child.queue_free()
	for index in range(rows.size()):
		var button := Button.new()
		button.name = "AgentRow%d" % index
		button.text = rows[index]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size.y = 52.0
		button.pressed.connect(world.input_router.select_agent.bind(row_indices[index]))
		world.overview_rows.add_child(button)


func refresh_attention_notice() -> void:
	var notices := PackedStringArray()
	var keys: Array[String] = []
	var record_keys: Array = world.registry.records.keys()
	record_keys.sort()
	for key in record_keys:
		var record: Dictionary = world.registry.records[key]
		if record.get("connectionStatus", "connected") != "connected" or record.get("lifecycle", "running") in ["completed", "failed", "interrupted"]:
			continue
		var provider := String(record.get("provider", ""))
		var reason := ""
		if provider == "orca" and bool(record.get("orcaRequiresAction", false)):
			var categories: Array = record.get("orcaAttentionCategories", [])
			if categories.has("question"):
				reason = "질문"
			elif categories.has("approval"):
				reason = "승인"
			elif categories.has("input_required"):
				reason = "입력"
		elif provider in ["claude", "codex"] and record.get("currentActivity") == "waiting_approval":
			if record.get("lastEvent") == "approval":
				reason = "승인"
			elif record.get("lastEvent") == "input_required":
				reason = "입력"
		if reason.is_empty():
			continue
		keys.append(key)
		var identity := "Worker " + String(record.get("dispatchId", record.get("sessionId", key))) if provider == "orca" else provider.capitalize() + " " + String(record.get("sessionId", key))
		notices.append("조치 필요 · %s\n%s" % [reason, identity])
	var signature := "|".join(keys) + "|" + "|".join(notices)
	if signature == attention_signature:
		return
	attention_signature = signature
	for child in world.attention_rows.get_children():
		world.attention_rows.remove_child(child)
		child.queue_free()
	world.attention_panel.visible = not keys.is_empty()
	world.attention_panel.size.y = minf(148.0, 12.0 + keys.size() * 52.0)
	world.overview_panel.position.y = 96.0 + world.attention_panel.size.y if world.attention_panel.visible else 88.0
	for index in range(keys.size()):
		var button := Button.new()
		button.name = "Attention%d" % index
		button.text = notices[index]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size.y = 48.0
		button.pressed.connect(open_attention.bind(keys[index]))
		world.attention_rows.add_child(button)


func open_attention(key: String) -> void:
	if not world.registry.records.has(key):
		return
	var focus_owner := get_viewport().gui_get_focus_owner()
	if focus_owner != null and world.attention_rows.is_ancestor_of(focus_owner):
		focus_owner.release_focus()
	if world.village_view_mode:
		world.village_view_mode = false
		world.control_panel.update_village_panels()
	world.control_panel.controls_host.hide()
	world.monitor_panel.show_agent(key)
	world.monitor_panel.agent_selected.emit(key)
	if not world.control_panel.panels_before_hide.is_empty():
		world.control_panel.panels_before_hide.controls = false
		world.control_panel.panels_before_hide.monitor = true
		world.monitor_panel.hide()
	refresh_monitor()


func activity_icon(activity: String, status: String, blocked: String, lifecycle: String) -> String:
	if not blocked.is_empty():
		return "❗"
	if lifecycle == "completed":
		return "✓"
	if status == "waiting_approval" or status == "disconnected":
		return "❗"
	match activity:
		"coding": return "🌱"
		"researching": return "🔍"
		"planning": return "📖"
		"testing": return "📝"
		"debugging": return "⚔️"
		"reviewing": return "📖"
	return "·"


func worker_state_label(record: Dictionary, status: String, activity: String, blocked: String) -> String:
	if record.get("provider") == "mock" and activity == "completed":
		return "Mock 완료"
	if status == "disconnected":
		return "연결 끊김"
	if status == "failed":
		return "오류 발생"
	if status == "interrupted":
		return "작업 중단"
	if status == "completed":
		return "완료"
	if status == "waiting_approval" or record.get("orcaAttentionCategories", []).has("approval"):
		return "승인 필요"
	if not blocked.is_empty():
		return "조치 필요"
	if record.get("lifecycle") == "waiting":
		return "대기 중"
	if record.get("provider") == "orca":
		return "작업 중"
	match activity:
		"planning", "reviewing": return "공부 중"
		"testing": return "시험 중"
		"debugging": return "토벌 중"
		"idle", "unknown": return "대기 중"
	return "작업 중"


func refresh_monitor() -> void:
	if world.monitor_panel == null:
		return
	refresh_overview()
	if not world.monitor_panel.visible:
		return
	var selected_key: String = world.monitor_panel.selected_key
	var index: int = world.actor_keys.find(selected_key)
	if index >= 0:
		world.monitor_panel.social_reaction = String(world.social_director.social_scene.get("phase", "")) if world.social_director.social_scene.get("indices", []).has(index) else ""
		world.monitor_panel.refresh(world.controllers[index].behavior_state, world.controllers[index].zone_name)
	else:
		world.monitor_panel.social_reaction = ""
		world.monitor_panel.refresh()


func refresh_behavior_detail() -> void:
	if world.behavior_detail == null or world.controllers.is_empty() or world.selected_agent >= world.controllers.size():
		return
	var controller = world.controllers[world.selected_agent]
	var point: String = "없음" if controller.action_point == null else controller.action_point.interaction_id
	var action_name: String = "exam (게임 검정시험 연출)" if controller.current_action_type == "exam" else controller.current_action_type
	var social := "없음"
	if world.social_director.social_scene.get("indices", []).has(world.selected_agent):
		social = "%s (게임 연출)" % world.social_director.social_scene.get("phase", "")
	world.behavior_detail.text = "행동: %s | 장소: %s\n작업: %s | 지점: %s | 재생: %s\n소셜 반응: %s" % [controller.behavior_state, controller.zone_name, action_name, point, controller.current_animation, social]
	world.transition_log.text = "\n".join(controller.event_log)
