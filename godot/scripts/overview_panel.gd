extends Node

# Agent overview rows, attention notice buttons, monitor refresh and the selected-agent behavior text.
# The panels/labels themselves are built by control_panel.gd and stay on the world.
const AssignmentRules := preload("res://scripts/rules/assignment_rules.gd")
var world
var overview_signature := ""
var attention_signature := ""
var actor_label_layout := {}
var empty_badge_style := StyleBoxEmpty.new()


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
		if world.live_mode != 1 and record.get("provider") == "mock":
			continue
		var progress: Dictionary = record.get("taskProgress", {})
		var title_value = progress.get("taskTitle", record.get("taskTitle", ""))
		if title_value == null or String(title_value).is_empty():
			title_value = record.get("taskTitle", "")
		var title := "" if title_value == null else String(title_value)
		if title.is_empty():
			# No task title from the provider: the project name still says which session is working (no prompt text).
			var project := _project_name(record)
			title = "시뮬레이션" if record.get("provider") == "mock" else project if not project.is_empty() else "작업명 미관측"
		var activity := String(progress.get("currentActivity", record.get("currentActivity", "unknown")))
		var waiting_roam: bool = world.cast.waiting_roam.has(index)
		if world.registry.status(key) == "disconnected":
			activity = "연결 끊김"
		elif waiting_roam:
			activity = "마을 산책 중"
			title = "마을 산책"
		var blocked := "" if progress.get("blockedReason") == null else String(progress.get("blockedReason"))
		var icon := activity_icon(activity, world.registry.status(key), blocked, String(progress.get("lifecycle", "")))
		var provider := String(record.get("provider", ""))
		var child_role := " · 서브 에이전트" if record.get("worldRole") == "cast_child" else ""
		var row := "%s %s%s · %s\n%s · %s%s" % [icon, record.get("characterName", "Agent %d" % (index + 1)), child_role,
			provider.capitalize(), title, activity, " · 조치 필요" if not blocked.is_empty() else ""]
		rows.append(row)
		row_indices.append(index)
		var bubble := _session_bubble(record, activity, world.registry.status(key), blocked, title, waiting_roam) if world.bubble_mode == 1 else _village_bubble(record, index, waiting_roam, world.registry.status(key), activity, blocked)
		if world.agent_badges[index].text != bubble:
			world.agent_badges[index].text = bubble
	# Long-finished sessions hold no character; one folded line at the bottom keeps them countable.
	var stale := {}
	var now := Time.get_unix_time_from_system() * 1000.0
	for key in world.registry.records:
		var record: Dictionary = world.registry.records[key]
		if record.get("provider") in ["claude", "codex"] and not world.live_sessions.has(key) and AssignmentRules.stale_completed(record, now):
			var provider := String(record.provider).capitalize()
			stale[provider] = int(stale.get(provider, 0)) + 1
	if not stale.is_empty():
		var counts := PackedStringArray()
		var total := 0
		for provider in stale:
			counts.append("%s %d" % [provider, stale[provider]])
			total += stale[provider]
		rows.append("✓ 끝난 지 %d시간 넘은 세션 %d개 · 마을 밖\n%s · 실제 세션 목록에서 확인" % [int(AssignmentRules.STALE_COMPLETED_MS / 3600000.0), total, ", ".join(counts)])
		row_indices.append(-1)
	layout_actor_labels()
	if rows.is_empty():
		world.overview_panel.hide()
	elif world.control_panel.panels_before_hide.is_empty() and world.get_viewport().get_visible_rect().size.x >= 1100.0:
		var handle = world.control_panel.floating_handles.get(world.overview_panel)
		if handle == null or not handle.collapsed:
			world.overview_panel.show()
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
		if row_indices[index] < 0:
			button.disabled = true
		else:
			button.pressed.connect(world.input_router.select_agent.bind(row_indices[index]))
		world.overview_rows.add_child(button)


static func _project_name(record: Dictionary) -> String:
	var progress = record.get("taskProgress", {})
	for value in [progress.get("projectName") if progress is Dictionary else null, record.get("projectName")]:
		if typeof(value) == TYPE_STRING and not String(value).is_empty():
			return String(value)
	return ""


func _village_bubble(record: Dictionary, index: int, waiting_roam: bool, status: String, activity: String, blocked: String) -> String:
	var state_label := "마을 산책 중" if waiting_roam else worker_state_label(record, status, activity, blocked)
	return "서브 에이전트 · " + state_label if record.get("worldRole") == "cast_child" else state_label


func _session_bubble(record: Dictionary, activity: String, status: String, blocked: String, title: String, waiting_roam: bool) -> String:
	if record.get("provider") == "mock":
		return "Mock · 시뮬레이션\n가상 작업"
	var state := ""
	if waiting_roam and status != "disconnected":
		state = "마을 산책 중"
		title = "마을 산책"
	elif status == "disconnected":
		state = "연결 끊김"
	elif status == "failed":
		state = "작업 실패"
	elif status == "interrupted":
		state = "작업 중단"
	elif not blocked.is_empty() or activity == "waiting_approval":
		state = "사용자 승인 대기"
	else:
		match activity:
			"coding": state = "코드 작성 중"
			"researching": state = "조사 중"
			"planning": state = "계획 중"
			"testing": state = "테스트 중"
			"debugging": state = "디버깅 중"
			"reviewing": state = "코드 검토 중"
			"completed": state = "세션 완료"
			"idle", "unknown": state = "응답 대기 중" if record.get("lifecycle") == "waiting" else "작업 확인 중"
			_: state = "작업 확인 중"
	if record.get("worldRole") == "cast_child":
		state = "서브 · " + state
	var task_title := title.strip_edges()
	if task_title.is_empty() or task_title == "작업명 미관측":
		task_title = "제목 미관측"
	elif task_title.length() > 16:
		task_title = task_title.substr(0, 16) + "…"
	return "AI %s\n%s" % [state, task_title]


func layout_actor_labels() -> void:
	# refresh_monitor runs every 0.2 s, including when the overview rows have not changed.
	# Change content/placement only: guest encounters and actor_visibility own visibility.
	var entries: Array[Dictionary] = []
	var bodies: Array[Rect2] = []
	for index in range(world.agents.size()):
		var actor = world.agents[index]
		var label: Label = world.agent_labels[index]
		var badge: Label = world.agent_badges[index]
		if not actor.is_visible_in_tree():
			continue
		# Reserve the body and head, including Usagi's ears, rather than only the collision disc.
		var height := 120.0 if actor.behavior_profile.character_id == "usagi" else 96.0
		bodies.append(actor.get_global_transform_with_canvas() * Rect2(-42, -height, 84, height))
		var cue: Label = world.social_effects[index]
		cue.self_modulate.a = 0.0 if cue.text.is_empty() else 1.0
		var event_cue: bool = not cue.text.is_empty() and cue.get_meta("event_cue", "") == cue.text
		var base_name: Vector2 = actor_label_layout[index].name_position if actor_label_layout.has(index) else label.position
		var base_badge: Vector2 = actor_label_layout[index].badge_position if actor_label_layout.has(index) else badge.position
		cue.position = base_name + Vector2(2, -35) if event_cue else base_badge + Vector2(0, -33)
		if cue.visible and not cue.text.is_empty():
			bodies.append(cue.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, cue.size))
		if not label.visible or not badge.visible:
			continue
		if not actor_label_layout.has(index):
			actor_label_layout[index] = {"name": label.text, "shown_name": label.text,
				"badge": badge.text, "shown_badge": badge.text, "name_position": label.position,
				"badge_position": badge.position, "name_size": label.size, "badge_size": badge.size,
				"style": badge.get_theme_stylebox("normal")}
		var saved: Dictionary = actor_label_layout[index]
		if label.text != saved.shown_name:
			saved.name = label.text
		if badge.text != saved.shown_badge:
			saved.badge = badge.text
		label.text = saved.name
		badge.text = saved.badge
		label.position = saved.name_position
		badge.position = saved.badge_position
		label.size = saved.name_size
		badge.add_theme_stylebox_override("normal", saved.style)
		badge.size = saved.badge_size.max(badge.get_combined_minimum_size())
		badge.self_modulate.a = 0.0 if badge.text.is_empty() else 1.0
		if event_cue:
			badge.text = ""
			badge.add_theme_stylebox_override("normal", empty_badge_style)
			badge.size = Vector2.ZERO
			badge.self_modulate.a = 0.0
		var key: String = world.actor_keys[index]
		var record: Dictionary = world.registry.records.get(key, {})
		var progress: Dictionary = record.get("taskProgress", {})
		var blocked = progress.get("blockedReason", "")
		var critical: bool = world.registry.status(key) in ["waiting_approval", "disconnected", "failed", "interrupted", "completed"]
		critical = critical or (blocked != null and not String(blocked).is_empty()) or bool(record.get("orcaRequiresAction", false))
		critical = critical or not record.get("orcaAttentionCategories", []).is_empty() or record.get("lastEvent") in ["approval", "input_required"]
		var bounds := Rect2()
		if label.is_visible_in_tree():
			bounds = label.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, label.size)
		if badge.is_visible_in_tree() and not badge.text.is_empty():
			var badge_bounds := badge.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, badge.size)
			bounds = bounds.merge(badge_bounds) if bounds.has_area() else badge_bounds
		entries.append({"index": index, "bounds": bounds, "priority": 2 if index == world.selected_agent else 1 if critical else 0})
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.priority > b.priority if a.priority != b.priority else a.index < b.index)
	var occupied: Array[Rect2] = bodies.duplicate()
	var viewport: Rect2 = world.get_viewport_rect().grow(-6.0)
	for entry in entries:
		var index: int = entry.index
		var label: Label = world.agent_labels[index]
		var badge: Label = world.agent_badges[index]
		var crowded := false
		for other in entries:
			if other.index != index and entry.bounds.intersects(other.bounds):
				crowded = true
		for body in bodies:
			if entry.bounds.intersects(body):
				crowded = true
		if crowded and entry.priority == 0:
			# Repeated routine work bubbles add no information in a crowd. Keep the actual
			# Label visible for other modules, but remove its text/background and footprint.
			badge.text = ""
			badge.add_theme_stylebox_override("normal", empty_badge_style)
			badge.size = Vector2.ZERO
			badge.self_modulate.a = 0.0
			var project := _project_name(world.registry.records.get(world.actor_keys[index], {}))
			# A long-resting (waiting) session keeps its "쉬는 중" name tag; only the bubble folds.
			if not world.agent_slots.long_resting.has(world.actor_keys[index]):
				label.text = String(world.agents[index].behavior_profile.display_name) + ("" if project.is_empty() else " · " + project)
			label.size = label.get_combined_minimum_size()
			label.size.x = label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x + 4.0
			label.position.x = -label.size.x * 0.5
		var bounds := Rect2()
		for item in [label, badge]:
			if item.is_visible_in_tree() and not item.text.is_empty():
				var rect: Rect2 = item.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, item.size)
				bounds = bounds.merge(rect) if bounds.has_area() else rect
		if bounds.has_area():
			var best_offset := Vector2.ZERO
			var best_score := INF
			# A bounded local search prefers nearby side/below gaps to a tower above the cast.
			for y in [0, 48, 96, 144, 192, -48]:
				for x in [0, -72, 72, -144, 144]:
					var offset: Vector2 = label.get_global_transform_with_canvas().basis_xform(Vector2(x, y))
					var candidate := Rect2(bounds.position + offset, bounds.size)
					var score := offset.length_squared()
					if not viewport.encloses(candidate):
						score += 10000000.0
					for obstacle in occupied:
						var overlap := candidate.grow(3.0).intersection(obstacle)
						score += overlap.get_area() * 10000.0
					if score < best_score:
						best_score = score
						best_offset = offset
			for item in [label, badge]:
				item.position += item.get_global_transform_with_canvas().basis_xform_inv(best_offset)
			occupied.append(Rect2(bounds.position + best_offset, bounds.size))
		actor_label_layout[index].shown_name = label.text
		actor_label_layout[index].shown_badge = badge.text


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
	world.attention_panel.size.y = minf(174.0, 38.0 + keys.size() * 52.0)
	if not world.control_panel.is_panel_moved(world.overview_panel):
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
		"reviewing": return "⭐"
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
		"planning": return "공부 중"
		"reviewing": return "스티커 작업 중"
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
