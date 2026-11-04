extends Node2D

signal game_changed(snapshot: Dictionary)

# This scene runs as a village game even when no coding agent is connected.
const IdleResident := preload("res://scripts/idle_game/idle_resident.gd")
const IdleResidentRules := preload("res://scripts/rules/idle_resident_rules.gd")
const IdleRouteGraph := preload("res://scripts/idle_game/idle_route_graph.gd")
const IdleRestorationRules := preload("res://scripts/rules/idle_restoration_rules.gd")
const CONTENT_PATH := "res://data/idle_game/village.json"
const CUSHION_TEXTURE := preload("res://assets/candidates/village_rest_cushion_v1/cushion.png")
const REST_MAT_TEXTURE := preload("res://assets/candidates/village_rest_mat_20261030/mat_runtime_150x90.png")
const GROUND_TEXTURE := preload("res://assets/candidates/idle_village_ground_20261104/ground_symbol_free_1440x810.png")
const CHIIKAWA_HOME_TEXTURE := preload("res://assets/candidates/idle_chiikawa_home_20261104/chiikawa_home_174x138.png")
const HACHIWARE_HOME_TEXTURE := preload("res://assets/candidates/idle_hachiware_home_20261104/hachiware_home_180x138.png")
const NOODLE_TABLE_TEXTURE := preload("res://assets/candidates/idle_noodle_table_20261104/noodle_table_empty_144x65.png")
const WEED_TEXTURE := preload("res://assets/candidates/village_work_weed_20261030/work_weed.png")

@export var save_path := "user://idle_village.json"
@export var observing_enabled := true

var materials := 0
var restoration_stage := 0
var placed_props := {}
var discovered_scenes := {}
var resident_states: Array[Dictionary] = []
var activity_log: Array[Dictionary] = []
var game_seconds := 0.0
var save_clock := 0.0
var resident_nodes: Array[Node2D] = []
var material_label := Label.new()
var album_label := Label.new()
var album_button := Button.new()
var album_panel := PanelContainer.new()
var album_contents := Label.new()
var summary_label := Label.new()
var prop_buttons := {}
var restoration_button := Button.new()
var restoration_label := Label.new()
var last_visit_report := ""
var summary_expires_at := 0.0
var pair_action := ""
var pair_finished := 0
var cushion_owner := -1
var last_friend_time := -INF
var content: Dictionary = {}
var prop_definitions: Dictionary = {}
var path_graph: AStar2D
var shade_layers: Array[Texture2D] = []


func _load_content() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CONTENT_PATH))
	assert(parsed is Dictionary and parsed.has("residents") and parsed.has("activities") and parsed.has("props") and parsed.has("scenes") and parsed.has("settings") and parsed.has("paths") and parsed.has("restoration"), "Invalid idle village content")
	content = parsed
	path_graph = IdleRouteGraph.build(content.paths)
	for definition: Dictionary in content.props:
		prop_definitions[String(definition.id)] = definition
	for layer_path in content.restoration.stage_layers:
		var layer: Texture2D = load(String(layer_path))
		assert(layer != null, "Missing shared shade layer")
		shade_layers.append(layer)


func _point(value: Array) -> Vector2:
	return Vector2(float(value[0]), float(value[1]))


func _ready() -> void:
	_load_content()
	_load_game()
	_build_ui()
	for definition: Dictionary in content.residents:
		var actor := IdleResident.new()
		actor.position = _point(definition.home)
		add_child(actor)
		actor.configure(String(definition.id), String(definition.name), String(definition.walk))
		resident_nodes.append(actor)
		resident_states.append({"id": definition.id, "action": "home", "phase": "act", "remaining": 1.0,
			"position": actor.position, "goal": actor.position, "goal_id": int(definition.home_node), "visits": 0, "recent": [], "recent_goal_ids": [],
			"used_props": {}, "route": PackedVector2Array(), "route_index": 0,
			"pending_pair": "", "last_work_time": -INF})
		actor.play_action("home", Vector2.DOWN)
	_layout_resident_labels()
	queue_redraw()
	_refresh_ui()


func _process(delta: float) -> void:
	tick_game(delta)


func tick_game(delta: float) -> void:
	var remaining := maxf(0.0, delta)
	while remaining > 0.0:
		var step := minf(remaining, 0.25)
		remaining -= step
		game_seconds += step
		for index in range(resident_states.size()):
			_tick_resident(index, step)
		_try_start_pair()
		save_clock += step
		if save_clock >= 15.0:
			save_clock = 0.0
			_save_game()
	_layout_resident_labels()
	_refresh_ui()


func _layout_resident_labels() -> void:
	for actor: Node2D in resident_nodes:
		actor.place_safe_labels(0)
	for index in range(resident_nodes.size()):
		var actor: Node2D = resident_nodes[index]
		var bounds: Rect2 = actor.label_bounds()
		if _label_position_clear(index, bounds):
			continue
		var preferred_side := -1
		for other_index in range(resident_nodes.size()):
			if other_index != index and bounds.intersects(resident_nodes[other_index].sprite_bounds()):
				preferred_side = -1 if resident_nodes[other_index].position.x >= actor.position.x else 1
				break
		var placed := false
		for distance in [40, 80, 120, 155]:
			for side in [preferred_side, -preferred_side]:
				actor.place_safe_labels(side * distance)
				if _label_position_clear(index, actor.label_bounds()):
					placed = true
					break
			if placed:
				break


func _label_position_clear(index: int, bounds: Rect2) -> bool:
	if not Rect2(0, 0, 1440, 810).encloses(bounds):
		return false
	for other_index in range(resident_nodes.size()):
		if other_index == index:
			continue
		if bounds.intersects(resident_nodes[other_index].sprite_bounds()):
			return false
		if other_index < index and bounds.intersects(resident_nodes[other_index].label_bounds()):
			return false
	return true


func place_prop(prop_id: String) -> bool:
	if not prop_definitions.has(prop_id) or placed_props.has(prop_id) or materials < int(prop_definitions[prop_id].cost):
		return false
	materials -= int(prop_definitions[prop_id].cost)
	placed_props[prop_id] = true
	activity_log.append({"resident": "player", "action": "place", "prop_id": prop_id, "scene_id": "", "time": game_seconds})
	queue_redraw()
	_refresh_ui()
	_save_game()
	game_changed.emit(game_snapshot())
	return true


func restore_shared_shade() -> bool:
	var definition: Dictionary = content.restoration
	if not IdleRestorationRules.can_restore(restoration_stage, materials, placed_props,
			discovered_scenes, definition):
		return false
	materials -= IdleRestorationRules.next_cost(restoration_stage, definition)
	restoration_stage += 1
	activity_log.append({"resident": "player", "action": "restore", "prop_id": String(definition.id),
		"scene_id": "", "time": game_seconds, "stage": restoration_stage})
	queue_redraw()
	_refresh_ui()
	_save_game()
	game_changed.emit(game_snapshot())
	return true


func game_snapshot() -> Dictionary:
	return {"materials": materials, "placed_props": placed_props.duplicate(true),
		"restoration_stage": restoration_stage,
		"restoration_unlocked": IdleRestorationRules.unlocked(placed_props, discovered_scenes, content.restoration),
		"discovered_scenes": discovered_scenes.duplicate(true), "resident_states": resident_states.duplicate(true),
		"activity_log": activity_log.duplicate(true)}


func _tick_resident(index: int, delta: float) -> void:
	var state: Dictionary = resident_states[index]
	var actor: Node2D = resident_nodes[index]
	if state.phase == "travel":
		var route: PackedVector2Array = state.route
		var target: Vector2 = route[int(state.route_index)]
		var speed := float(content.residents[index].speed)
		actor.position = actor.position.move_toward(target, speed * delta)
		state.position = actor.position
		if actor.position.distance_to(target) <= 1.0:
			state.route_index = int(state.route_index) + 1
			if int(state.route_index) >= route.size():
				var action: String = state.action
				state.phase = "wait_partner" if content.activities[action].get("paired", false) else "act"
				state.remaining = _duration(action)
				var facing := _action_facing(actor.position, action)
				actor.play_action("rest" if state.phase == "wait_partner" else _actor_action(action), facing)
				actor.show_cue(_arrival_cue(action), 1.8)
			else:
				actor.play_action("walk", route[int(state.route_index)] - actor.position)
	elif state.phase == "act":
		state.remaining = float(state.remaining) - delta
		if state.remaining <= 0.0:
			_finish_action(index)
			state = resident_states[index]
			var next_action := _choose_next_action(index)
			state.action = next_action
			state.phase = "travel"
			state.goal_id = _choose_goal_id(index, next_action)
			state.goal = path_graph.get_point_position(int(state.goal_id))
			state.route = IdleRouteGraph.route(path_graph, actor.position, int(state.goal_id), -1)
			state.route_index = 0
			actor.play_action("walk", state.route[0] - actor.position)
	resident_states[index] = state


func _choose_next_action(index: int) -> String:
	var state: Dictionary = resident_states[index]
	if not String(state.pending_pair).is_empty():
		var pending: String = state.pending_pair
		state.pending_pair = ""
		resident_states[index] = state
		return pending
	var waiting_partner: int = IdleResidentRules.partner_index(resident_states, index, "", true)
	if waiting_partner >= 0:
		return String(resident_states[waiting_partner].action)
	var priority: String = IdleResidentRules.priority_action(state, content.props, placed_props, cushion_owner,
		index, game_seconds, last_friend_time, pair_action, content.settings)
	if not priority.is_empty():
		if priority == "cushion":
			cushion_owner = index
		elif content.activities[priority].get("paired", false):
			_invite_partner(index, priority)
		return priority
	if restoration_stage >= content.restoration.stage_costs.size() and not state.used_props.has("shared_shade") \
			and pair_action.is_empty():
		_invite_partner(index, "shared_shade")
		return "shared_shade"
	var candidates: Array[String] = ["work", "rest", "eat", "home"]
	if game_seconds - last_friend_time >= float(content.settings.friend_cooldown):
		candidates.append("friend")
	for prop_id in prop_definitions:
		if placed_props.has(prop_id) and (prop_id != "cushion" or cushion_owner < 0 or cushion_owner == index):
			candidates.append(prop_id)
	if restoration_stage >= content.restoration.stage_costs.size():
		candidates.append("shared_shade")
	var best: String = IdleResidentRules.choose_action(state, content.residents[index], candidates,
		materials, game_seconds, float(content.settings.work_cooldown))
	if content.activities[best].get("paired", false):
		_invite_partner(index, best)
	elif best == "cushion":
		cushion_owner = index
	return best


func _invite_partner(index: int, action: String) -> void:
	var partner_index: int = IdleResidentRules.partner_index(resident_states, index)
	if partner_index < 0:
		return
	var partner: Dictionary = resident_states[partner_index]
	if IdleResidentRules.can_invite_partner(partner, action):
		partner.pending_pair = action
		resident_states[partner_index] = partner


func _choose_goal_id(index: int, action: String) -> int:
	if action == "home":
		return int(content.residents[index].home_node)
	var slots: Array = content.activities[action].approaches
	if content.activities[action].get("paired", false):
		return int(slots[index % slots.size()])
	var state: Dictionary = resident_states[index]
	var recent: Array = state.recent_goal_ids
	var start: int = (int(state.visits) + index) % slots.size()
	for prefer_fresh in [true, false]:
		for offset in range(slots.size()):
			var slot_id: int = int(slots[(start + offset) % slots.size()])
			if prefer_fresh and recent.has(slot_id):
				continue
			var occupied := false
			for other_index in range(resident_states.size()):
				if other_index != index and int(resident_states[other_index].get("goal_id", -1)) == slot_id:
					occupied = true
					break
			if not occupied:
				return slot_id
	return int(slots[start])


func _action_facing(position: Vector2, action: String) -> Vector2:
	if action in ["home", "rest", "cushion"]:
		return Vector2.DOWN
	if action == "shared_shade":
		return Vector2.RIGHT if position.x < 790.0 else Vector2.LEFT
	return _point(content.activities[action].goal) - position


func _try_start_pair() -> void:
	if resident_states.size() < 2 or not pair_action.is_empty():
		return
	for first_index in range(resident_states.size()):
		var first: Dictionary = resident_states[first_index]
		if first.phase != "wait_partner":
			continue
		if first.action == "shared_shade" and restoration_stage < content.restoration.stage_costs.size():
			continue
		for second_index in range(first_index + 1, resident_states.size()):
			var second: Dictionary = resident_states[second_index]
			var distance: float = resident_nodes[first_index].position.distance_to(resident_nodes[second_index].position)
			if IdleResidentRules.can_start_pair(first, second, distance):
				_start_pair(first_index, second_index)
				return


func _start_pair(first_index: int, second_index: int) -> void:
	var first: Dictionary = resident_states[first_index]
	var second: Dictionary = resident_states[second_index]
	first.phase = "act"
	second.phase = "act"
	first.remaining = _duration(String(first.action))
	second.remaining = first.remaining
	resident_states[first_index] = first
	resident_states[second_index] = second
	pair_action = String(first.action)
	pair_finished = 0
	queue_redraw()
	var pair_indices := [first_index, second_index]
	for side_index in range(pair_indices.size()):
		var actor: Node2D = resident_nodes[pair_indices[side_index]]
		var actor_action := "shade" if pair_action == "shared_shade" else "share" if pair_action == "snack_basket" else "tidy" if pair_action == "tidy_basket" and side_index == 0 else "friend"
		actor.play_action(actor_action, Vector2.RIGHT if side_index == 0 else Vector2.LEFT)
		actor.place_pair_labels(-1 if side_index == 0 else 1)
		var line: String = ["바람이 시원해", "응, 같이 쉬자"][side_index] if pair_action == "shared_shade" else ["친구야!", "응!"][side_index] if pair_action == "friend" else ["나눠 먹자", "고마워!"][side_index] if pair_action == "snack_basket" else ["같이 정리하자", "좋아!"][side_index]
		actor.show_cue(line, 2.5)


func _finish_action(index: int) -> void:
	var state: Dictionary = resident_states[index]
	var action: String = state.action
	state.visits = int(state.visits) + 1
	var recent: Array = state.recent
	recent.append(action)
	if recent.size() > 2:
		recent.pop_front()
	state.recent = recent
	var recent_goal_ids: Array = state.recent_goal_ids
	recent_goal_ids.append(int(state.goal_id))
	if recent_goal_ids.size() > 2:
		recent_goal_ids.pop_front()
	state.recent_goal_ids = recent_goal_ids
	var definition: Dictionary = content.activities[action]
	var paired: bool = definition.get("paired", false)
	var scene_id: String = "" if paired else String(definition.get("scene_id", ""))
	var prop_id := action if prop_definitions.has(action) else ""
	materials += int(definition.get("material_reward", 0))
	if int(definition.get("material_reward", 0)) > 0:
		state.last_work_time = game_seconds
	if action == pair_action:
		pair_finished += 1
		if pair_finished >= 2:
			scene_id = String(definition.get("scene_id", ""))
			if action == "friend":
				last_friend_time = game_seconds
			pair_action = ""
			pair_finished = 0
			queue_redraw()
	if action == "cushion":
		cushion_owner = -1
	if not prop_id.is_empty():
		var used: Dictionary = state.used_props
		used[prop_id] = true
		state.used_props = used
	if action == "shared_shade":
		var used: Dictionary = state.used_props
		used["shared_shade"] = true
		state.used_props = used
	activity_log.append({"resident": state.id, "action": action, "prop_id": prop_id, "scene_id": scene_id, "time": game_seconds})
	if not scene_id.is_empty() and observing_enabled:
		var first_time := not discovered_scenes.has(scene_id)
		discovered_scenes[scene_id] = int(discovered_scenes.get(scene_id, 0)) + 1
		if first_time:
			resident_nodes[index].show_cue("새 장면 발견!", 2.3)
			last_visit_report = "%s의 새 생활 장면을 보았습니다." % content.residents[index].name
			summary_expires_at = game_seconds + 6.0
	resident_states[index] = state
	game_changed.emit(game_snapshot())


func _duration(action: String) -> float:
	return float(content.activities[action].duration)


func _actor_action(action: String) -> String:
	return String(content.activities[action].actor_action)


func _arrival_cue(action: String) -> String:
	return String(content.activities[action].cue)


func _build_ui() -> void:
	var ui: CanvasLayer = $UI
	material_label.position = Vector2(30, 20)
	material_label.size = Vector2(500, 36)
	material_label.add_theme_font_size_override("font_size", 24)
	material_label.add_theme_color_override("font_color", Color("#624c57"))
	ui.add_child(material_label)
	album_label.position = Vector2(30, 58)
	album_label.size = Vector2(520, 26)
	album_label.add_theme_font_size_override("font_size", 17)
	album_label.add_theme_color_override("font_color", Color("#736579"))
	ui.add_child(album_label)
	album_button.text = "앨범 보기"
	album_button.position = Vector2(270, 56)
	album_button.size = Vector2(100, 32)
	album_button.pressed.connect(func() -> void:
		album_panel.visible = not album_panel.visible
		_refresh_album())
	ui.add_child(album_button)
	album_panel.position = Vector2(30, 100)
	album_panel.custom_minimum_size = Vector2(410, 0)
	var album_style := StyleBoxFlat.new()
	album_style.bg_color = Color("#fffaf0")
	album_style.border_color = Color("#b99e88")
	album_style.set_border_width_all(2)
	album_style.set_corner_radius_all(10)
	album_style.set_content_margin_all(18)
	album_panel.add_theme_stylebox_override("panel", album_style)
	album_panel.visible = false
	ui.add_child(album_panel)
	album_contents.add_theme_color_override("font_color", Color("#45343d"))
	album_contents.add_theme_font_size_override("font_size", 16)
	album_panel.add_child(album_contents)
	for index in range(content.props.size()):
		var prop_id: String = content.props[index].id
		var button := Button.new()
		button.position = Vector2(30 + index * 185, 740)
		button.size = Vector2(175, 46)
		button.pressed.connect(func() -> void: place_prop(prop_id))
		ui.add_child(button)
		prop_buttons[prop_id] = button
	restoration_label.position = Vector2(620, 700)
	restoration_label.size = Vector2(620, 34)
	restoration_label.add_theme_font_size_override("font_size", 17)
	restoration_label.add_theme_color_override("font_color", Color("#624c57"))
	ui.add_child(restoration_label)
	restoration_button.position = Vector2(620, 740)
	restoration_button.size = Vector2(235, 46)
	restoration_button.add_theme_color_override("font_disabled_color", Color("#5c4c52"))
	restoration_button.pressed.connect(func() -> void: restore_shared_shade())
	ui.add_child(restoration_button)
	summary_label.position = Vector2(620, 25)
	summary_label.size = Vector2(780, 58)
	summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	summary_label.add_theme_font_size_override("font_size", 16)
	summary_label.add_theme_color_override("font_color", Color("#736579"))
	ui.add_child(summary_label)


func _refresh_ui() -> void:
	material_label.text = "마을 재료  %d" % materials
	album_label.text = "발견한 장면  %d" % discovered_scenes.size()
	if album_panel.visible:
		_refresh_album()
	summary_label.text = last_visit_report if game_seconds < summary_expires_at else ""
	summary_label.visible = not summary_label.text.is_empty()
	for prop_id in prop_buttons:
		var button: Button = prop_buttons[prop_id]
		var definition: Dictionary = prop_definitions[prop_id]
		button.text = "%s  %d" % [definition.title, definition.cost] if not placed_props.has(prop_id) else "%s 놓았어요" % definition.title
		button.disabled = placed_props.has(prop_id) or materials < int(definition.cost)
	var costs: Array = content.restoration.stage_costs
	var unlocked: bool = IdleRestorationRules.unlocked(placed_props, discovered_scenes, content.restoration)
	if restoration_stage >= costs.size():
		restoration_label.text = "공동 그늘막 · 완성"
		restoration_button.text = "함께 쉴 수 있어요"
		restoration_button.disabled = true
	else:
		var cost: int = IdleRestorationRules.next_cost(restoration_stage, content.restoration)
		if unlocked:
			restoration_label.text = "공동 그늘막 · %d/%d단계" % [restoration_stage, costs.size()]
			restoration_button.text = "재료 %d개로 한 단계 복원" % cost
		else:
			restoration_label.position = Vector2(620, 630)
			restoration_label.size = Vector2(620, 96)
			var prop_titles: Array[String] = []
			for prop_id in content.restoration.required_props:
				prop_titles.append(String(prop_definitions[String(prop_id)].title))
			var scene_titles: Array[String] = []
			for scene_id in content.restoration.required_scenes:
				scene_titles.append(String(content.scenes[String(scene_id)].title))
			restoration_label.text = "공동 그늘막 · 잠김\n%s를 놓고,\n%s를 보세요." % ["·".join(prop_titles), "·".join(scene_titles)]
			restoration_button.text = "복원 조건을 채워요"
		if unlocked:
			restoration_label.position = Vector2(620, 700)
			restoration_label.size = Vector2(620, 34)
		restoration_button.disabled = not unlocked or materials < cost


func _refresh_album() -> void:
	var lines: Array[String] = ["마을 앨범 · 가상 생활 기록", ""]
	if discovered_scenes.is_empty():
		lines.append("아직 발견한 장면이 없어요.")
	else:
		for scene_id in content.scenes:
			if not discovered_scenes.has(scene_id):
				continue
			var scene: Dictionary = content.scenes[scene_id]
			lines.append("%s  ·  %d회" % [scene.title, int(discovered_scenes[scene_id])])
			lines.append(String(scene.description))
			lines.append("")
	album_contents.text = "\n".join(lines)


func _draw() -> void:
	draw_texture_rect(GROUND_TEXTURE, Rect2(0, 0, 1440, 810), false)
	for stage_index in range(mini(restoration_stage, shade_layers.size())):
		draw_texture(shade_layers[stage_index], Vector2(675, 190))
	# House fronts remain behind their separated approach points, not under the actors.
	for resident: Dictionary in content.residents:
		var home := _point(resident.home)
		if resident.id == "chiikawa":
			draw_texture(CHIIKAWA_HOME_TEXTURE, home - Vector2(87, 136))
			continue
		if resident.id == "hachiware":
			draw_texture(HACHIWARE_HOME_TEXTURE, home - Vector2(90, 134))
	for visual_slot in content.activities.work.visual_slots:
		draw_texture_rect(WEED_TEXTURE, Rect2(_point(visual_slot) - Vector2(45, 42), Vector2(90, 83)), false)
	for slot_id in content.activities.rest.approaches:
		var spot: Vector2 = path_graph.get_point_position(int(slot_id))
		draw_texture_rect(REST_MAT_TEXTURE, Rect2(spot + Vector2(-75, -35), Vector2(150, 90)), false)
	var eat_goal := _point(content.activities.eat.goal)
	draw_texture(NOODLE_TABLE_TEXTURE, eat_goal - Vector2(72, 70))
	if placed_props.has("cushion"):
		draw_texture_rect(CUSHION_TEXTURE, Rect2(_point(content.activities.cushion.goal) + Vector2(-55, -32), Vector2(110, 70)), false)
	if placed_props.has("snack_basket"):
		var snack_goal := _point(content.activities.snack_basket.goal)
		draw_circle(snack_goal, 24.0, Color("#bc8e63"))
		draw_circle(snack_goal + Vector2(-9, -7), 8.0, Color("#e7ba6b"))
		draw_circle(snack_goal + Vector2(10, -6), 8.0, Color("#df9f75"))
	if placed_props.has("tidy_basket"):
		var tidy_goal := _point(content.activities.tidy_basket.goal)
		draw_rect(Rect2(tidy_goal + Vector2(-28, -20), Vector2(56, 39)), Color("#b98b64"))
		draw_line(tidy_goal + Vector2(-20, -20), tidy_goal + Vector2(20, -20), Color("#8b6b4d"), 4.0)


func _load_game() -> void:
	if not FileAccess.file_exists(save_path):
		return
	var file := FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		return
	materials = maxi(0, int(parsed.get("materials", 0)))
	placed_props = parsed.get("placed_props", {}) if parsed.get("placed_props", {}) is Dictionary else {}
	discovered_scenes = parsed.get("discovered_scenes", {}) if parsed.get("discovered_scenes", {}) is Dictionary else {}
	restoration_stage = clampi(int(parsed.get("restoration_stage", 0)), 0, content.restoration.stage_costs.size())
	var offline_seconds := maxi(0, int(Time.get_unix_time_from_system()) - int(parsed.get("saved_at", 0)))
	var gained := mini(int(content.settings.offline_material_cap), offline_seconds / int(content.settings.offline_seconds_per_material))
	if gained > 0:
		materials += gained
		last_visit_report = "돌아오는 동안 마을 재료 %d개가 모였어요." % gained
		summary_expires_at = game_seconds + 8.0


func _save_game() -> void:
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify({"materials": materials, "placed_props": placed_props,
		"discovered_scenes": discovered_scenes, "restoration_stage": restoration_stage,
		"saved_at": int(Time.get_unix_time_from_system())}))


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save_game()
