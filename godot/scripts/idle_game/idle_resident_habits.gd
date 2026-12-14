extends RefCounted

const Catalog := preload("res://scripts/idle_game/idle_resident_habit_catalog.gd")
const Rules := preload("res://scripts/rules/idle_resident_habit_rules.gd")
const CharacterEngine := preload("res://scripts/idle_game/idle_character_engine.gd")
const FrameGeometry := preload("res://scripts/frame_geometry.gd")
const RoomPoses := preload("res://scripts/idle_game/idle_room_poses.gd")
const RamenRoom := preload("res://scripts/idle_game/idle_ramen_room.gd")
const KurimanjuOuting := preload("res://scripts/idle_game/idle_kurimanju_outing.gd")
const HabitChoice := preload("res://scripts/idle_game/idle_habit_choice.gd")
const PERSONAL_SIZE := 256
const PERSONAL_COUNT := Catalog.Profile.Motion.SHEET_FRAMES
const VILLAGE_GAP_SECONDS := 5.0
const OBSERVER_DISTANCE := 132.0

var ready_at: Dictionary = {}
var _idle_since: Dictionary = {}
var _last_key: Dictionary = {}
var _next_start := 0.0
var _active: Dictionary = {}
var _carry: KurimanjuOuting
var _choice := HabitChoice.new()
var _drink_check := preload("res://scripts/idle_game/idle_drink_check.gd").new()


func tick(world: Node) -> void:
	var now: float = world.game_seconds
	var dry: bool = not world._environment_state().raining
	var plan := KurimanjuOuting.carry_plan(world, ready_at.get("kurimanju", 0.0), _last_key) if dry else {}
	var holder: Node2D = plan.get("parent")
	if is_instance_valid(_carry) and _carry.get_parent() != holder:
		_carry.free()
	if holder != null and not is_instance_valid(_carry):
		_carry = KurimanjuOuting.new()
		_carry.silver = plan.silver
		_carry.attach(holder)
	if is_instance_valid(_active.get("actor")):
		var actor: Node2D = _active.actor
		var index: int = world.resident_nodes.find(actor)
		var view := _view(world, index, dry) if index >= 0 else null
		var same_view: bool = is_instance_valid(_active.view) and view == _active.view
		if view != null and (same_view or _active.action == "ramen_help") \
				and world.resident_states[index].phase == _active.phase \
				and world.resident_states[index].action == _active.action \
				and world.resident_states[index].goal_id == _active.goal_id \
				and actor.position.is_equal_approx(_active.origin) \
				and actor.current_action == _active.actor_action:
			var beat := Rules.beat_index(_active.habit, now - float(_active.started))
			if beat >= 0:
				# A panel refresh rebuilds the visible counter without changing the shift.
				if not same_view:
					_active.view = view
					_active.sprite_alpha = view.self_modulate.a
					_active.pose = _room_pose(view, _active.frames[0].texture)
					_active.beat = -1
					view.self_modulate.a = 0.0
				_present(beat)
			if _active.id == "kurimanju" and _drink_check.tick(world, _active, beat):
				return
			if beat >= 0:
				return
		cancel(String(_active.id))
	elif not _active.is_empty():
		cancel(String(_active.id))
	if now < _next_start:
		return
	for index in world.resident_states.size():
		var state: Dictionary = world.resident_states[index]
		var id: String = state.id
		var actor: Node2D = world.resident_nodes[index]
		var view := _view(world, index, dry)
		if view == null or view.self_modulate.a <= 0.0 or actor.cue_label.visible:
			_choice.cancel(id)
			_idle_since.erase(id)
			continue
		var ready: float = ready_at.get(id, 0.0)
		var context := [state.phase, state.action, state.goal_id, actor.position]
		if _idle_since.get(id, {}).get("context") != context:
			_choice.cancel(id)
			_idle_since[id] = {"context": context, "time": now}
		ready = maxf(ready, float(_idle_since[id].time) + Rules.MIN_IDLE_SECONDS)
		if now < ready or _idle_since[id].has("deferred"):
			continue
		var observer := _observer_id(world, index)
		var nearby := not observer.is_empty()
		var setting := "%s/%s" % [id, state.action]
		if nearby and Catalog.by_resident[id].any(func(option: Dictionary):
				return option.get("nearby_observer", false) and state.action in option.actions):
			setting += "/together"
		var last: String = _last_key.get(setting, "")
		var recent: String = _last_key.get(id, "")
		var options := Rules.choices(state, now, ready, nearby, last, recent)
		var selected := _choice.choose(world, state, context, options, nearby, recent, observer)
		if selected == HabitChoice.WAIT:
			return
		if selected == HabitChoice.DEFER:
			_idle_since[id].deferred = true
			continue
		if not selected.is_empty():
			var preferred := options.find_custom(func(option: Dictionary): return option.key == selected)
			options.push_front(options.pop_at(preferred))
		for habit in options:
			if habit.key == "guitar" and world.request_guitar_picnic(index):
				_idle_since.erase(id)
			elif _start(actor, state, habit, now, view):
				_last_key[setting] = habit.key
				_last_key[id] = habit.key
			else:
				continue
			if habit.key == selected:
				world.resident_qwen.habit_accepted += 1
				world.resident_qwen.accepted += 1
				print_verbose("Habit Qwen selected %s / %s" % [id, selected])
			return


func cancel(id: String) -> bool:
	_choice.cancel(id)
	if id == "kurimanju":
		_drink_check.clear()
		if is_instance_valid(_carry):
			_carry.free()
	_idle_since.erase(id)
	if _active.get("id") != id:
		return false
	if is_instance_valid(_active.view):
		_active.view.self_modulate.a = _active.sprite_alpha
	for child in [_active.pose, _active.cue, _active.get("can")]:
		if is_instance_valid(child):
			child.get_parent().remove_child(child)
			child.queue_free()
	_active.clear()
	return true


func _view(world: Node, index: int, dry: bool) -> AnimatedSprite2D:
	var actor: Node2D = world.resident_nodes[index]
	var pair: Dictionary = world.pair_session
	var owner: int = world.character_engine.owner(world, index)
	# A scripted exchange owns both poses until the pair leaves the basket.
	if owner == CharacterEngine.Owner.PAIR and pair.has("scene") and pair.indices.has(index):
		return null
	var snack_pair: bool = owner == CharacterEngine.Owner.PAIR and pair.get("phase") == "act" \
		and pair.indices.has(index) and world._food_pair_ready("snack_basket")
	var available: bool = (owner == CharacterEngine.Owner.ROUTINE and world.character_engine.permits_event(world, index)) \
		or (snack_pair and not world.live_requests.has(index) and not world.live_releases.has(index))
	var state: Dictionary = world.resident_states[index]
	if actor.is_queued_for_deletion() or actor.character_id != state.id \
			or not Rules.eligible(state, available, dry, snack_pair) \
			or not Rules.at_activity(state, actor.current_action, CharacterEngine.foot_position(actor),
				world.content.activities, world.path_graph, world.EXPLORATION_AREAS):
		return null
	if state.action != "ramen_help":
		return actor.sprite if actor.sprite.is_visible_in_tree() else null
	# During a shift the outdoor actor is hidden. Leave guest greetings and all diners alone.
	if not world.venue_panel.is_visible_in_tree() or world.work_only_mode \
			or world.hidden_residents.get(state.id, false) or world.game_seconds < state.get("ramen_greet_until", 0.0):
		return null
	for room_actor: AnimatedSprite2D in world.venue_actors:
		if room_actor.get_meta("resident_id") == state.id and room_actor.animation == RamenRoom.SERVE \
				and room_actor.is_visible_in_tree() and not room_actor.is_queued_for_deletion():
			return room_actor
	return null


func _observer_near(world: Node, index: int) -> bool:
	return not _observer_id(world, index).is_empty()


func _observer_id(world: Node, index: int) -> String:
	var actor: Node2D = world.resident_nodes[index]
	for peer in world.resident_nodes.size():
		var other: Node2D = world.resident_nodes[peer]
		# A crowd can watch Momonga show off. A portrait or a lesson needs the right companion.
		if actor.character_id in ["hachiware", "rakko", "usagi"] \
				and not world.relationships.can_invite(actor.character_id, other.character_id, "friend"):
			continue
		if peer != index and other.sprite.is_visible_in_tree() and not other.is_queued_for_deletion() \
				and other.position.distance_to(actor.position) <= OBSERVER_DISTANCE \
				and world.character_engine.owner(world, peer) == CharacterEngine.Owner.ROUTINE \
				and world.character_engine.permits_event(world, peer) \
				and other.current_action not in ["sleep", "cushion"]:
			return other.character_id
	return ""


# The album and the world resolve exactly the same poses, with no changes to SpriteFrames.
static func frames_for(habit: Dictionary, clips: SpriteFrames, enlarged := true) -> Array[Dictionary]:
	var sheet: Texture2D
	if habit.has("sheet"):
		if not ResourceLoader.exists(habit.sheet):
			return []
		sheet = load(habit.sheet) as Texture2D
		if sheet == null or sheet.get_size() != Vector2(PERSONAL_SIZE * PERSONAL_COUNT, PERSONAL_SIZE):
			return []
	elif enlarged and not habit.beats.is_empty():
		# Albums and interior panels magnify the same timed poses as the village.
		sheet = RoomPoses.sheet_for(habit.get("resident_id", ""), clips, habit.beats[0][0])
	var frames: Array[Dictionary] = []
	for beat: Array in habit.beats:
		var animation: String = beat[0]
		var index: int = beat[1]
		var texture: Texture2D
		if sheet != null:
			if index < 0 or index * sheet.get_height() >= sheet.get_width():
				return []
			texture = RoomPoses.tile_for(sheet, index)
		elif clips != null and clips.has_animation(animation) and index >= 0 and index < clips.get_frame_count(animation):
			texture = clips.get_frame_texture(animation, index)
		if texture == null:
			return []
		frames.append({"texture": texture, "cue": String(beat[3]) if beat.size() > 3 else ""})
	return frames


static func _new_pose(parent: Node2D) -> Sprite2D:
	var pose := Sprite2D.new()
	pose.name = "HabitPose"
	pose.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	parent.add_child(pose)
	return pose


static func _room_pose(view: AnimatedSprite2D, texture: Texture2D) -> Sprite2D:
	# Room actors are centered and may already use high-resolution serving frames.
	var pose := _new_pose(view)
	var base := view.sprite_frames.get_frame_texture(view.animation, view.frame)
	pose.scale = base.get_size() / texture.get_size()
	return pose


func _start(actor: Node2D, state: Dictionary, habit: Dictionary, now: float, view: AnimatedSprite2D = null) -> bool:
	if actor.character_id != state.id or habit.get("resident_id") != state.id:
		return false
	if state.id == "kurimanju" and habit.key in KurimanjuOuting.BITES and state.action in KurimanjuOuting.OUTINGS:
		habit = KurimanjuOuting.with_sip(habit, state.remaining)
		if habit.is_empty():
			return false
	var beats := frames_for(habit, actor.sprite.sprite_frames, view != null and view != actor.sprite)
	if beats.is_empty():
		return false
	if view == null:
		view = actor.sprite
	var pose: Sprite2D
	var cue: Label
	if view == actor.sprite:
		pose = _new_pose(actor)
		var ratio := float(beats[0].texture.get_width()) / FrameGeometry.FRAME_SIZE
		var scale: float = actor.standing_scale if habit.has("sheet") else actor.animation_scale(habit.beats[0][0])
		pose.scale = Vector2.ONE * scale / ratio
		var pivot := FrameGeometry.FOOT_PIVOT * ratio
		pose.position = (beats[0].texture.get_size() * 0.5 - pivot) * pose.scale + Vector2(0, FrameGeometry.AGENT_GROUND_SINK)
		cue = actor.cue_label.duplicate()
		cue.name = "HabitCue"
		cue.hide()
		actor.add_child(cue)
	else:
		pose = _room_pose(view, beats[0].texture)
	_active = {
		"id": state.id, "actor": actor, "habit": habit, "started": now,
		"phase": state.phase, "action": state.action, "goal_id": state.goal_id,
		"origin": actor.position, "actor_action": actor.current_action, "view": view,
		"sprite_alpha": view.self_modulate.a, "pose": pose, "cue": cue, "frames": beats, "beat": -1,
	}
	if state.id == "kurimanju" and is_instance_valid(_carry):
		_carry.free()
	if habit.has("sip_at"):
		var can := KurimanjuOuting.new()
		can.name = "KurimanjuCan"
		actor.add_child(can)
		_active.can = can
	ready_at[state.id] = now + float(habit.cooldown)
	_next_start = now + VILLAGE_GAP_SECONDS
	# Event views snapshot sprite.visible for restoration as they take control.
	view.self_modulate.a = 0.0
	_present(0)
	return true


func _present(index: int) -> void:
	if int(_active.beat) == index:
		return
	var frame: Dictionary = _active.frames[index]
	_active.beat = index
	_active.pose.texture = frame.texture
	if _active.has("can"):
		_active.can.visible = index < _active.habit.sip_at
	var cue: Label = _active.cue
	if cue == null:
		return
	cue.text = frame.cue
	var base_cue: Label = _active.actor.cue_label
	cue.size = cue.get_combined_minimum_size()
	cue.position = base_cue.position + Vector2((base_cue.size.x - cue.size.x) * 0.5, 0.0)
	cue.visible = not cue.text.is_empty() and not base_cue.visible
