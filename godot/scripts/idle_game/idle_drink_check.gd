extends RefCounted

# A short local reconstruction of the permit inspection, not the entire lost-license story.
# https://x.com/ngnchiikawa/status/1744289861019083008
# https://chiikawamarket.jp/collections/kurimanju/products/4570189212625
const Staff := preload("res://scripts/idle_game/idle_venue_staff.gd")
const EngineRules := preload("res://scripts/idle_game/idle_character_engine.gd")
const ROLE := "drink_check"
const COOLDOWN := 600.0
const CHECK_SECONDS := 3.8
const REQUEST := "술 자격증 보여 주세요."
const CONFIRM := "확인했습니다."
const Catalog := preload("res://scripts/idle_game/idle_resident_habit_catalog.gd")
var ready_at := 0.0
var _client: RefCounted
var _visitor: Node2D
var _arrival := 0.0
var _side := 0.0


func clear() -> void:
	if _client != null:
		_client.take(ROLE)
		_client = null
	if is_instance_valid(_visitor):
		_visitor.free()


# The underlying resident controller still owns the stop, including every interruption.
# Keep only the neutral, lowered-can frame for the inspection. Never extend a grimace.
func tick(world: Node, active: Dictionary, beat: int) -> bool:
	var actor: Node2D = active.actor
	var habit: Dictionary = active.habit
	if active.phase != "act" or not (habit.has("sip_at") or habit.key in ["cup", "sausage_sip", "stump_snack"]):
		return false
	if world.work_only_mode or world.venue_panel.visible or not world.observing_enabled or not world.window_lifecycle.focused:
		clear()
		active.check_skipped = true
		return false
	var now: float = world.game_seconds
	if is_instance_valid(_visitor):
		var elapsed := now - _arrival
		if elapsed >= CHECK_SECONDS or not _has_space(world, actor, _side):
			clear()
			return false
		_play(elapsed)
		return true
	if now < ready_at or beat < habit.beats.size() - 4 or active.has("check_skipped"):
		return false
	# Ask while the drink plays. No visible check until the last beat, after the sip.
	if beat < habit.beats.size() - 1:
		var client: RefCounted = world.resident_qwen
		if _client == null and world.settings.resident_qwen and client.available(ROLE):
			var options: Array[String] = ["check", "pass"]
			var sky: Dictionary = world._environment_state()
			var prompt := " ".join([
				"You are an armor patrol officer. Kurimanju: " + Catalog.profiles.kurimanju.personality,
				"Outdoors at %s, %s, %s. Kurimanju is finishing %s. No recent permit check." % [
					active.action, sky.period, "rain" if sky.raining else "clear", habit.key],
				"Choose one: A. Check his alcohol permit after the sip and leave. B. Pass by quietly."
			])
			client.submit(ROLE, [active.started, active.goal_id], options, "kurimanju", prompt)
			_client = client
		return false
	active.check_skipped = true
	var answer: Dictionary = _client.take(ROLE) if _client != null else {}
	_client = null
	var index: int = world.resident_nodes.find(actor)
	if index < 0 or world.resident_states[index].remaining < CHECK_SECONDS:
		return false
	for side: float in [1.0, -1.0]:
		if not _has_space(world, actor, side):
			continue
		ready_at = now + COOLDOWN
		if world.settings.resident_qwen and answer.get("context") == [active.started, active.goal_id]:
			print_verbose("Drink check Qwen selected %s" % answer.action)
			if answer.action != "check":
				return false
		_side = side
		_arrival = now
		_attach(actor)
		return true
	return false


func _has_space(world: Node, actor: Node2D, side: float) -> bool:
	var near := actor.position + Vector2(side * 96.0, 0)
	var far := actor.position + Vector2(side * 128.0, 0)
	var walkers: Array = world.resident_nodes + world.gray_passers + world.temporary_role_view.walking_actors()
	# The movement helpers allow leaving an occupied start, so check both directions.
	return EngineRules.step_clear(near, far, walkers, actor, 83.0) and EngineRules.step_clear(far, near, walkers, actor, 83.0) \
		and world._resident_mob_step_clear(near, far) and world._resident_mob_step_clear(far, near) \
		and world._field_segment_clear(near, far, world._exploration_blockers())


func _attach(actor: Node2D) -> void:
	_visitor = Node2D.new()
	_visitor.name = "DrinkCheck"
	actor.add_child(_visitor)
	var staff := Sprite2D.new()
	staff.name = "Staff"
	staff.scale = Vector2.ONE * 0.15
	staff.position.y = -55.0
	staff.flip_h = _side < 0.0
	_visitor.add_child(staff)
	var label: Label = actor.cue_label.duplicate()
	label.name = "Question"
	_visitor.add_child(label)
	_play(0.0)


func _play(elapsed: float) -> void:
	var presence := clampf(minf(elapsed, CHECK_SECONDS - elapsed) / 0.48, 0.0, 1.0)
	_visitor.position.x = _side * lerpf(128.0, 96.0, presence)
	_visitor.modulate.a = presence
	var staff: Sprite2D = _visitor.get_node("Staff")
	var label: Label = _visitor.get_node("Question")
	var stage := "idle" if presence < 1.0 else "point" if elapsed < 2.0 else "work"
	if staff.get_meta("stage", "") == stage:
		return
	staff.set_meta("stage", stage)
	staff.texture = Staff.pose_texture(Staff.ASSETS.labor[stage])
	label.visible = stage != "idle"
	label.text = REQUEST if stage == "point" else CONFIRM
	label.size = label.get_combined_minimum_size()
	label.position = Vector2(-label.size.x * 0.5, -117.0 - label.size.y)
