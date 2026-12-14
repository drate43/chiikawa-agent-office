extends VBoxContainer

const Memories := preload("res://scripts/idle_game/idle_memories.gd")
const Shade := preload("res://scripts/rules/idle_restoration_rules.gd")
const Garden := preload("res://scripts/rules/idle_garden_rules.gd")
const Goals := preload("res://scripts/rules/idle_album_goals.gd")
const ACTIONS := {"daily_work": "work", "daily_rest": "rest", "daily_meal": "eat",
	"cushion_nap": "cushion", "snack_share": "snack_basket", "shared_shade": "shared_shade",
	"tidy_help": "tidy_basket", "friends_greet": "friend", "east_visit": "east_walk"}
const SHORT := {"shared_shade": "그늘막에서 쉼", "anoko_recall": "아노코와 조우",
	"pochette_visit": "포셰트 가게", "garden_flower": "수풀 꽃", "garden_berry": "수풀 열매"}

var chapter := 0
var scene := "daily_work"
var _world: Node
var _heading := Label.new()
var _caption := Label.new()
var _clue := Label.new()
var _stamp := Label.new()
var _progress := Label.new()
var _illustration := preload("res://scripts/idle_game/idle_memory_art.gd").new()
var _tabs := GridContainer.new()
var _go: Button
var _goal_link: Button
var _intent := {}


func _button(parent: Control, title: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size = Vector2(42, 33)
	button.add_theme_font_size_override("font_size", 15)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func _label(parent: Control, label: Label, size_px: int, ink: Color) -> void:
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", ink)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)


func setup(world: Node) -> void:
	_world = world
	add_theme_constant_override("separation", 7)
	var row := HBoxContainer.new()
	add_child(row)
	_button(row, "‹", _turn.bind(-1)).tooltip_text = "이전 이야기"
	_label(row, _heading, 18, Color("#584042"))
	_button(row, "›", _turn.bind(1)).tooltip_text = "다음 이야기"
	var frame := PanelContainer.new()
	var mat := StyleBoxFlat.new()
	mat.bg_color = Color("#fffef9")
	mat.border_color = Color("#ddc8a6")
	mat.set_border_width_all(1)
	mat.set_corner_radius_all(7)
	mat.set_content_margin_all(6)
	frame.add_theme_stylebox_override("panel", mat)
	add_child(frame)
	var paper := VBoxContainer.new()
	frame.add_child(paper)
	_illustration.custom_minimum_size.y = 134
	paper.add_child(_illustration)
	_label(paper, _caption, 16, Color("#704539"))
	_label(paper, _stamp, 15, Color("#ac4538"))
	_tabs.columns = 2
	add_child(_tabs)
	for i in 4:
		var tab := _button(_tabs, "", _pick.bind(i))
		tab.size_flags_horizontal = SIZE_EXPAND_FILL
		tab.clip_text = true
		tab.toggle_mode = true
	_label(self, _clue, 15, Color("#54583c"))
	_go = _button(self, "", _activate)
	_go.custom_minimum_size.y = 38
	_label(self, _progress, 15, Color("#54583c"))
	_goal_link = _button(self, "", choose_next)
	add_child(HSeparator.new())
	if not _world.discovered_scenes.is_empty():
		choose_next()


func _goal_scene(pair_count: int) -> String:
	if not _world._garden_unlocked():
		var restored: bool = _world.restoration_stage >= _world.content.restoration.stage_costs.size()
		return "shared_shade" if restored or _world.discovered_scenes.has("snack_share") else "snack_share"
	var target := Goals.next_scene(_world.garden_state, _world.content.garden, _world.discovered_scenes,
		pair_count, not _world.memories.reunited.is_empty())
	if target == "snack_share" and not _world.memories.pending.is_empty():
		return "shared_shade"
	return target


func choose_next() -> void:
	var target := _goal_scene(_world.relationships.snapshot().size())
	for i in Memories.CHAPTERS.size():
		for id: String in Memories.CHAPTERS[i][1]:
			if id == target or (target.is_empty() and not _world.discovered_scenes.has(id)):
				chapter = i
				scene = id
				refresh()
				return
	refresh()


func _turn(step: int) -> void:
	chapter = posmod(chapter + step, Memories.CHAPTERS.size())
	_pick(0)


func _pick(index: int) -> void:
	scene = Memories.CHAPTERS[chapter][1][index]
	refresh()


func _names(ids: Array) -> String:
	var names := PackedStringArray()
	for id in ids:
		names.append(_world.roster_catalog[id].name)
	return " · ".join(names)


func refresh() -> void:
	var story: Array = Memories.CHAPTERS[chapter]
	var seen: Dictionary = _world.discovered_scenes
	var memories: Memories = _world.memories
	var data: Dictionary = _world.content.scenes[scene]
	_heading.text = "%s    %d / %d" % [story[0], chapter + 1, Memories.CHAPTERS.size()]
	for i in _tabs.get_child_count():
		var button: Button = _tabs.get_child(i)
		button.visible = i < story[1].size()
		if button.visible:
			var id: String = story[1][i]
			var name_text: String = SHORT.get(id, _world.content.scenes[id].title)
			button.text = ("●  " if seen.has(id) else "○  ") + name_text
			button.set_pressed_no_signal(id == scene)
	var cast: Array = memories.firsts.get(scene, [])
	var caption := "아직 만나지 못한 장면"
	if seen.has(scene):
		caption = _names(cast) if not cast.is_empty() else "이름이 남지 않은 예전 기록"
	if chapter == 1 and not memories.reunited.is_empty():
		cast = memories.reunited
		caption = _names(cast)
	_illustration.show_scene(scene, cast, _world.roster_catalog, seen.has(scene))
	_caption.text = "%s  ·  %s" % [SHORT.get(scene, data.title), caption]
	_stamp.visible = chapter == 1 and not memories.reunited.is_empty()
	_stamp.text = "다시 만났어요  ·  재회 도장"
	_intent = _next()
	_clue.text = _intent.hint
	_go.text = _intent.text
	_refresh_goals()
	_go.disabled = _world.save_read_only and _intent.kind not in ["follow", "frame"]


func _refresh_goals() -> void:
	var pairs: Dictionary = _world.relationships.snapshot()
	var target := _goal_scene(pairs.size())
	var state: Dictionary = _world.garden_state
	var first_planting: bool = target.begins_with("garden_") and state.variant == ""
	_goal_link.visible = not target.is_empty() and target != scene \
		and not (first_planting and scene.begins_with("garden_"))
	if _goal_link.visible:
		var title: String = SHORT.get(target, _world.content.scenes[target].title)
		if first_planting:
			title = "수풀에 심을 꽃이나 열매 고르기"
		_goal_link.text = "다음 목표 · " + title
	_progress.visible = _world._garden_unlocked()
	if not _progress.visible:
		return
	var crops := 0
	for id: String in _world.content.garden.scene_ids.values():
		if int(_world.discovered_scenes.get(id, 0)) > 0:
			crops += 1
	var reunited: bool = not _world.memories.reunited.is_empty()
	var total: int = _world.content.garden.variants.size()
	_progress.text = "꽃과 열매 %d/%d종  ·  동행 %d/%d쌍  ·  %s" % [
		crops, total, mini(pairs.size(), Goals.PAIR_TARGET), Goals.PAIR_TARGET, "재회 도장" if reunited else "재회 대기"]
	if crops == total and pairs.size() >= Goals.PAIR_TARGET and reunited:
		_progress.text += "\n그늘막의 추억을 모두 모았어요."
	if state.meal_prepared or state.meal_served:
		_progress.text += "\n이번 %s 수풀 · %s" % ["꽃" if state.variant == "flower" else "열매",
			"식사 완료" if state.meal_served else "식탁 준비 완료"]
	if scene == "friends_greet":
		for pair: String in pairs:
			_progress.text += "\n%s · %d회" % [_names(Array(pair.split("+"))), pairs[pair]]


func _visit(action: String, hint: String) -> Dictionary:
	for i in _world.resident_states.size():
		var state: Dictionary = _world.resident_states[i]
		if state.action == action and state.phase in ["act", "travel", "wait_partner"] \
				and _world.resident_nodes[i].visible and not _world.live_requests.has(i) and not _world.live_releases.has(i):
			return {"kind": "follow", "id": state.id, "index": i, "hint": hint,
				"text": "%s 따라가기" % _world.roster_catalog[state.id].name}
	var label: String = _world.content.activities[action].cue
	if action == "work":
		label = "일터"
	elif _world.prop_definitions.has(action):
		label = _world.prop_definitions[action].title
	elif action == "shared_shade":
		label = "공동 그늘막"
	elif action == "shared_meal":
		label = "공동 식탁"
	elif action.begins_with("garden_"):
		label = SHORT[action]
	else:
		label = SHORT.get(scene, _world.content.scenes[scene].title)
	return {"kind": "frame", "action": action, "text": "%s 보기" % label, "hint": hint}


func _prop(action: String) -> Dictionary:
	var definition: Dictionary = _world.prop_definitions[action]
	var cost := 0 if _world.recovered_props.has(action) else int(definition.cost)
	if _world.materials < cost:
		return _visit("work", "%s 재료 %d/%d개 · 일을 마치면 재료가 모여요." % [definition.title, _world.materials, cost])
	return {"kind": "place", "action": action, "cost": cost, "hint": "놓은 뒤 주민이 찾아와 머무는 모습을 지켜보세요.",
		"text": "%s 놓기 · %s" % [definition.title, "무료" if cost == 0 else "재료 %d개" % cost]}


func _next() -> Dictionary:
	var action: String = ACTIONS.get(scene, scene)
	var seen: Dictionary = _world.discovered_scenes
	if (scene == "anoko_recall" and _world.map_mode != "full") or (scene == "east_visit" and _world.map_mode == "base"):
		return {"kind": "map", "text": "전체 지도로 전환", "hint": "이 장면은 동쪽 길 너머에서 만날 수 있어요."}
	if scene == "anoko_recall":
		return {"kind": "ticket", "text": "토벌 의뢰 살펴보기", "hint": "괴물·이웃에서 아노코 토벌을 의뢰할 수 있어요."}
	if scene == "friends_greet":
		return _visit(action, "인사나 간식 나눔을 마치면 동행으로 남아요. 같은 짝은 한 번만 세요.")
	if _world.prop_definitions.has(action) and not _world.placed_props.has(action):
		return _prop(action)
	if scene == "shared_shade" or scene.begins_with("garden_"):
		var shade: Dictionary = _world.content.restoration
		if _world.restoration_stage < shade.stage_costs.size():
			for id: String in shade.required_props:
				if not _world.placed_props.has(id):
					return _prop(id)
			for id: String in shade.required_scenes:
				if not seen.has(id):
					return _visit(ACTIONS[id], "그늘막을 복원하려면 ‘%s’ 장면을 먼저 만나세요." % _world.content.scenes[id].title)
			var cost := Shade.next_cost(_world.restoration_stage, shade)
			if _world.materials < cost:
				return _visit("work", "그늘막 복원 재료 %d/%d개" % [_world.materials, cost])
			return {"kind": "restore", "action": "shared_shade", "cost": cost, "stage": _world.restoration_stage,
				"text": "그늘막 한 단계 복원 · 재료 %d개" % cost,
				"hint": "그늘막이 완성되면 주민들이 함께 쉬러 와요."}
		if scene == "shared_shade" or not _world._garden_unlocked():
			return _visit("shared_shade", _reunion_hint())
		return _garden_intent()
	if scene == "snack_share":
		return _visit(action, _reunion_hint())
	var clue := String(_world.content.scenes[scene].description) if seen.has(scene) else "이곳에서 주민이 하던 일을 마치면 그림이 남아요."
	return _visit(action, clue)


func _garden_intent() -> Dictionary:
	var state: Dictionary = _world.garden_state
	var garden: Dictionary = _world.content.garden
	var variant := scene.trim_prefix("garden_")
	if state.meal_prepared:
		return _visit("shared_meal", "식탁을 차렸어요. 두 사람이 수풀에서 만나 함께 먹으러 가요.")
	if state.variant == variant and state.observed_scene:
		if state.meal_served:
			return _visit(scene, "이번 수풀의 공동 식탁에서 두 사람이 식사를 마쳤어요.")
		var cost := int(garden.shared_meal_cost)
		if Garden.can_prepare_shared_meal(_world.materials, state, garden):
			return {"kind": "meal", "action": "shared_meal", "cost": cost, "cycle": state.cycle,
				"hint": "식탁을 차리면 두 사람이 수풀에서 만나 함께 먹으러 가요.",
				"text": "공동 식탁 차리기 · 재료 %d개" % cost}
		return _visit("work", "공동 식탁 재료 %d/%d개 · 일을 마치면 재료가 모여요." % [_world.materials, cost])
	if Garden.can_plant(variant, _world.materials, state, true, garden):
		var hint := "다 자란 수풀에는 두 사람이 찾아와요."
		if state.observed_scene and not state.meal_served:
			hint = "다시 심으면 이번 수풀의 식탁은 차릴 수 없어요."
		return {"kind": "garden", "action": scene, "cost": int(garden.cost), "hint": hint,
			"text": "%s 심기 · 재료 %d개" % ["꽃" if variant == "flower" else "열매", int(garden.cost)]}
	if state.variant == "" or Garden.can_replant(variant, state, garden):
		return _visit("work", "수풀 재료 %d/%d개 · 일을 마치면 재료가 모여요." % [_world.materials, int(garden.cost)])
	return _visit(garden.scene_ids[state.variant], "지금 심은 수풀이 다 자라면 두 사람이 찾아와요.")


func _reunion_hint() -> String:
	if not _world.memories.pending.is_empty():
		return "%s\n간식을 나눈 두 사람이 그늘막에서 쉬면 도장이 찍혀요." % _names(_world.memories.pending)
	if not _world.memories.reunited.is_empty():
		return "간식을 나눈 두 사람이 그늘막에서 함께 쉬었어요."
	return "간식을 나눈 두 사람이 그늘막에서도 함께 쉬면 도장이 찍혀요."


func _activate() -> void:
	# If a shift, reservation or price changed between draw and click, refresh first.
	var next := _next()
	if next != _intent or _go.disabled:
		refresh()
		return
	match next.kind:
		"ticket":
			_world.guide.select(2)
			return
		"map":
			_world.set_map_mode("full")
			refresh()
			return
		"follow":
			_world.camera_controller.follow_actor(next.index, 2.0)
			_world.album_panel.hide()
			return
		"place":
			if not _world.place_prop(next.action):
				return
		"restore":
			if not _world.restore_shared_shade():
				return
		"garden":
			if not _world.plant_garden(next.action.trim_prefix("garden_")):
				return
		"meal":
			if not _world.prepare_shared_meal():
				return
	var target: Vector2 = _world._point(_world.prop_anchors.get(next.action, _world.content.activities[next.action].goal))
	_world.camera_controller.frame_area(Rect2(target - Vector2(380, 214), Vector2(760, 428)))
	_world.album_panel.hide()
