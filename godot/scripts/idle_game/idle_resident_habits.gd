extends RefCounted

const Catalog := preload("res://scripts/idle_game/idle_resident_habit_catalog.gd")
const Rules := preload("res://scripts/rules/idle_resident_habit_rules.gd")
const CharacterEngine := preload("res://scripts/idle_game/idle_character_engine.gd")
const FrameGeometry := preload("res://scripts/frame_geometry.gd")
const KurimanjuPoses := preload("res://scripts/idle_game/idle_kurimanju_poses.gd")
const VILLAGE_GAP_SECONDS := 5.0
const OBSERVER_DISTANCE := 132.0

var ready_at: Dictionary = {}
var _idle_since: Dictionary = {}
var _next_start := 0.0
var _active: Dictionary = {}


func tick(world: Node) -> void:
	var now: float = world.game_seconds
	var dry: bool = not world._environment_state().raining
	if is_instance_valid(_active.get("actor")):
		var actor: Node2D = _active.actor
		var index: int = world.resident_nodes.find(actor)
		if index >= 0 and _eligible(world, index, dry) \
				and world.resident_states[index].phase == _active.phase \
				and world.resident_states[index].action == _active.action \
				and world.resident_states[index].goal_id == _active.goal_id \
				and actor.position.is_equal_approx(_active.origin) \
				and actor.current_action == _active.actor_action:
			var beat := Rules.beat_index(_active.habit, now - float(_active.started))
			if beat >= 0:
				_present(beat)
				return
		cancel(String(_active.id))
	elif not _active.is_empty():
		_active.clear()
	if now < _next_start:
		return
	for index in world.resident_states.size():
		var state: Dictionary = world.resident_states[index]
		var id: String = state.id
		var actor: Node2D = world.resident_nodes[index]
		if not _eligible(world, index, dry) or not actor.sprite.visible \
				or actor.sprite.self_modulate.a <= 0.0 or actor.cue_label.visible:
			_idle_since.erase(id)
			continue
		var ready: float = ready_at.get(id, 0.0)
		var context := [state.phase, state.action, state.goal_id, actor.position]
		if _idle_since.get(id, {}).get("context") != context:
			_idle_since[id] = {"context": context, "time": now}
		ready = maxf(ready, float(_idle_since[id].time) + Rules.MIN_IDLE_SECONDS)
		var habit: Dictionary = Catalog.HABITS[id]
		var observer_near: bool = not habit.get("nearby_observer", false) or _observer_near(world, index)
		if Rules.can_start(state, now, ready, observer_near) and _start(actor, state, habit, now):
			break


func cancel(id: String) -> bool:
	_idle_since.erase(id)
	if _active.get("id") != id:
		return false
	if is_instance_valid(_active.actor):
		var actor: Node2D = _active.actor
		var sprite: AnimatedSprite2D = actor.sprite
		sprite.self_modulate.a = _active.sprite_alpha
		var pose: Sprite2D = _active.pose
		var cue: Label = _active.cue
		actor.remove_child(pose)
		actor.remove_child(cue)
		pose.queue_free()
		cue.queue_free()
	_active.clear()
	return true


func _eligible(world: Node, index: int, dry: bool) -> bool:
	var actor: Node2D = world.resident_nodes[index]
	var pair: Dictionary = world.pair_session
	var owner: int = world.character_engine.owner(world, index)
	var snack_pair: bool = owner == CharacterEngine.Owner.PAIR and pair.get("phase") == "act" \
		and pair.get("action") == "snack_basket" and pair.indices.has(index)
	var available: bool = (owner == CharacterEngine.Owner.ROUTINE and world.character_engine.permits_event(world, index)) \
		or (snack_pair and not world.live_requests.has(index) and not world.live_releases.has(index))
	var routine_clear: bool = actor.is_visible_in_tree() and not actor.is_queued_for_deletion() \
		and actor.current_action not in ["walk", "sleep", "wake", "cushion"] \
		and available
	return Rules.eligible(world.resident_states[index], routine_clear, dry, snack_pair)


func _observer_near(world: Node, index: int) -> bool:
	var actor: Node2D = world.resident_nodes[index]
	for peer in world.resident_nodes.size():
		var other: Node2D = world.resident_nodes[peer]
		if peer != index and other.is_visible_in_tree() and other.position.distance_to(actor.position) <= OBSERVER_DISTANCE \
				and world.character_engine.owner(world, peer) == CharacterEngine.Owner.ROUTINE \
				and world.character_engine.permits_event(world, peer) \
				and other.current_action not in ["sleep", "cushion"]:
			return true
	return false


func _start(actor: Node2D, state: Dictionary, habit: Dictionary, now: float) -> bool:
	var beats: Array[Dictionary] = []
	for beat: Array in habit.beats:
		var frame := _frame(actor, String(beat[0]), int(beat[1]))
		if frame.is_empty():
			return false
		frame.cue = String(beat[3]) if beat.size() > 3 else ""
		beats.append(frame)
	var pose := Sprite2D.new()
	pose.name = "HabitPose"
	actor.add_child(pose)
	var cue: Label = actor.cue_label.duplicate()
	cue.name = "HabitCue"
	cue.hide()
	actor.add_child(cue)
	_active = {
		"id": state.id, "actor": actor, "habit": habit, "started": now,
		"phase": state.phase, "action": state.action, "goal_id": state.goal_id,
		"origin": actor.position, "actor_action": actor.current_action,
		"sprite_alpha": actor.sprite.self_modulate.a, "pose": pose, "cue": cue, "frames": beats, "beat": -1,
	}
	ready_at[state.id] = now + float(habit.cooldown)
	_next_start = now + VILLAGE_GAP_SECONDS
	# Event views snapshot sprite.visible for restoration as they take control.
	actor.sprite.self_modulate.a = 0.0
	_present(0)
	return true


func _frame(actor: Node2D, animation: String, index: int) -> Dictionary:
	if animation == "kurimanju_sip":
		var texture := KurimanjuPoses.sip_frame(index)
		return {} if texture == null else {"texture": texture,
			"scale": actor.animation_scale("clip_kurimanju_v1_sip_S"), "pivot": FrameGeometry.FOOT_PIVOT}
	if Catalog.RUNTIME_SHEETS.has(animation):
		var source: Array = Catalog.RUNTIME_SHEETS[animation]
		if not ResourceLoader.exists(source[0]):
			return {}
		var sheet := load(source[0]) as Texture2D
		var cell := float(FrameGeometry.RUNTIME_FRAME_SIZE)
		if sheet == null or sheet.get_width() < (index + 1) * cell or sheet.get_height() != cell:
			return {}
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(cell * index, 0, cell, cell)
		atlas.filter_clip = true
		return {"texture": atlas, "scale": float(source[1]), "pivot": FrameGeometry.RUNTIME_FOOT_PIVOT}
	var frames: SpriteFrames = actor.sprite.sprite_frames
	if frames == null or not frames.has_animation(animation) or index >= frames.get_frame_count(animation):
		return {}
	var texture := frames.get_frame_texture(animation, index)
	return {"texture": texture, "scale": actor.animation_scale(animation), "pivot": FrameGeometry.FOOT_PIVOT}


func _present(index: int) -> void:
	if int(_active.beat) == index:
		return
	var frame: Dictionary = _active.frames[index]
	var pose: Sprite2D = _active.pose
	pose.texture = frame.texture
	pose.scale = Vector2.ONE * float(frame.scale)
	pose.position = (pose.texture.get_size() * 0.5 - Vector2(frame.pivot)) * pose.scale \
		+ Vector2(0, FrameGeometry.AGENT_GROUND_SINK)
	var cue: Label = _active.cue
	cue.text = frame.cue
	var base_cue: Label = _active.actor.cue_label
	cue.size = cue.get_combined_minimum_size()
	cue.position = base_cue.position + Vector2((base_cue.size.x - cue.size.x) * 0.5, 0.0)
	cue.visible = not cue.text.is_empty() and not base_cue.visible
	_active.beat = index
