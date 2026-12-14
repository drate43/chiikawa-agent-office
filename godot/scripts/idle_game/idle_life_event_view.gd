extends RefCounted

# Visual lease only: the actor keeps its original animation, transform and life
# state. One child overlay temporarily replaces its sprite, never its visibility.
const Geometry := preload("res://scripts/frame_geometry.gd")
# Preview identifies the scene. Only the participants speak in its two beats.
const LINES := {
	"C": {"chiikawa": ["…", "응…"], "hachiware": ["…", "가만히 있어도 좋네."]},
	"V22": {"chiikawa": ["와아…!", "응!"], "hachiware": ["여기야~!", "이따 봐!"]},
	"V23": {"chiikawa": ["후아…", "으음…"]},
}
const PREVIEW_SECONDS := 1.0
const Guest := preload("res://scripts/idle_game/idle_guest_visits.gd")
var _visitor: Guest
var _last_pose_time := 0.0
var _guest_seconds := 0.0

var _participants := {}
var _event_id := ""
var _phase := ""
var _started_at := 0.0


func apply(event: Dictionary, resident_nodes: Array) -> void:
	var phase := String(event.get("phase", ""))
	if event.is_empty() or phase not in ["preview", "action", "reaction"]:
		clear()
		return
	var event_id := String(event.get("event_id", ""))
	if event_id != _event_id:
		clear()
		_event_id = event_id
		_started_at = Time.get_ticks_msec() / 1000.0
		for id in event.get("resident_ids", []):
			for actor in resident_nodes:
				if not is_instance_valid(actor) or actor.get("character_id") != id:
					continue
				var original: AnimatedSprite2D = actor.get("sprite")
				if not is_instance_valid(original):
					continue
				var cue: Label = actor.get("cue_label")
				if event.get("definition", {}).has("guest"):
					_visitor = Guest.new()
					_visitor.begin(actor, event.definition)
				_participants[id] = {"actor": actor, "sprite": original,
					"sprite_visible": original.visible, "overlay": null, "sheet_fps": 0.0,
					"cue_text": cue.text if is_instance_valid(cue) else "",
					"cue_visible": cue.visible if is_instance_valid(cue) else false,
					"cue_remaining": float(actor.get("cue_remaining")), "owned_cue": ""}
				break
	if phase != _phase:
		_phase = phase
		for id in _participants:
			var participant: Dictionary = _participants[id]
			if not is_instance_valid(participant.actor):
				continue
			_remove_overlay(participant)
			var text := "생활 장면 · " + String(event.get("title", "잠깐의 여유"))
			if phase == "action":
				var visual: Dictionary = event.get("visuals", {}).get(id, {})
				var overlay := _visitor.make_pose(participant.actor) if _visitor != null else _sheet_overlay(visual.get("sheet", {}))
				if overlay == null:
					overlay = _fallback_overlay(participant.actor, visual)
				elif _visitor == null:
					participant.sheet_fps = float(visual.sheet.fps)
				if overlay != null:
					participant.actor.add_child(overlay)
					participant.sprite.visible = false
					participant.overlay = overlay
			if phase in ["action", "reaction"] and _visitor == null:
				var lines: Array = LINES.get(event.get("id"), {}).get(id, ["…", "…"])
				text = lines[0 if phase == "action" else 1]
			if _visitor != null:
				text = event.title if phase == "preview" else event.definition.action_line if phase == "action" else event.definition.reply
			if participant.actor.has_method("show_cue"):
				participant.actor.show_cue(text, _phase_seconds(event, phase))
				participant.owned_cue = text
	if _visitor != null:
		var elapsed := maxf(0.0, float(event.elapsed) - PREVIEW_SECONDS)
		# The previous frame's label layout is authoritative. A hidden bubble
		# or a skipped action cannot count as having seen a visitor.
		var bubble: Label = _visitor.get_parent()
		if phase == "action" and bubble.is_visible_in_tree() and bubble.self_modulate.a > 0.0:
			_guest_seconds += clampf(elapsed - _last_pose_time, 0.0, 0.25)
		_last_pose_time = elapsed
		_visitor.show_beat(phase, elapsed)
	# Time comes from the scene model, so pause, headless and fixed-fps runs agree.
	for participant in _participants.values():
		if is_instance_valid(participant.overlay) and float(participant.sheet_fps) > 0.0:
			var overlay: AnimatedSprite2D = participant.overlay
			var count := overlay.sprite_frames.get_frame_count("default")
			overlay.frame = int(maxf(0.0, float(event.get("elapsed", PREVIEW_SECONDS)) - PREVIEW_SECONDS) * float(participant.sheet_fps)) % count


func guest_observed() -> bool:
	return _visitor == null or _guest_seconds >= 1.0


func clear() -> void:
	_guest_seconds = 0.0
	_last_pose_time = 0.0
	var elapsed := Time.get_ticks_msec() / 1000.0 - _started_at
	for participant in _participants.values():
		_remove_overlay(participant)
		if not is_instance_valid(participant.actor):
			continue
		var cue: Label = participant.actor.get("cue_label")
		# A new actual-AI cue set before cancellation belongs to the caller.
		if is_instance_valid(cue) and cue.text == participant.owned_cue:
			var remaining := maxf(0.0, float(participant.cue_remaining) - elapsed)
			cue.text = String(participant.cue_text)
			cue.visible = bool(participant.cue_visible) and remaining > 0.0
			participant.actor.set("cue_remaining", remaining)
	if is_instance_valid(_visitor):
		_visitor.finish()
		_visitor.free()
	_visitor = null
	_participants.clear()
	_event_id = ""
	_phase = ""


func _remove_overlay(participant: Dictionary) -> void:
	if is_instance_valid(participant.overlay):
		var overlay: Node = participant.overlay
		if overlay.get_parent() != null:
			overlay.get_parent().remove_child(overlay)
		overlay.free()
	participant.overlay = null
	participant.sheet_fps = 0.0
	if is_instance_valid(participant.sprite):
		participant.sprite.visible = bool(participant.sprite_visible)


func _phase_seconds(event: Dictionary, phase: String) -> float:
	if phase == "preview":
		return PREVIEW_SECONDS
	if phase == "action":
		return maxf(1.0, float(event.get("definition", {}).get("duration_seconds", 5.0)))
	return 1.5


func _fallback_overlay(actor: Node, visual: Dictionary) -> AnimatedSprite2D:
	var original: AnimatedSprite2D = actor.get("sprite")
	if original.sprite_frames == null:
		return null
	var animation := String(original.animation)
	var clips: Variant = actor.get("clips")
	if clips != null and clips.has_method("animation_for"):
		var candidate := String(clips.animation_for(String(visual.get("behavior", "waiting")), "S", String(visual.get("variant", ""))))
		if original.sprite_frames.has_animation(candidate):
			animation = candidate
	if not original.sprite_frames.has_animation(animation) or original.sprite_frames.get_frame_count(animation) == 0:
		return null
	var overlay := AnimatedSprite2D.new()
	overlay.name = "IdleLifeEventVisual"
	overlay.sprite_frames = original.sprite_frames
	overlay.transform = original.transform
	overlay.z_index = original.z_index
	# C uses waiting; otherwise the already grounded actor animation is safe.
	# Existing action clips may have different canvas/pivot scales, so copy the
	# original animation geometry only when no dedicated visual was resolved.
	if animation != String(original.animation):
		var frame := overlay.sprite_frames.get_frame_texture(animation, 0)
		var factor := float(actor.get("standing_scale"))
		if clips.display_scales.has(animation):
			factor = float(clips.display_scales[animation])
		elif clips.body_heights.has(animation):
			factor = Geometry.TARGET_BODY_HEIGHT / float(clips.body_heights[animation])
		var pivot := Geometry.RUNTIME_FOOT_PIVOT if frame.get_size() == Vector2(Geometry.RUNTIME_FRAME_SIZE, Geometry.RUNTIME_FRAME_SIZE) else Geometry.FOOT_PIVOT
		overlay.scale = Vector2.ONE * factor
		overlay.position = (frame.get_size() * 0.5 - pivot) * factor + Vector2(0, Geometry.AGENT_GROUND_SINK)
		overlay.rotation = 0.0
	overlay.play(animation)
	return overlay


func _sheet_overlay(value: Variant) -> AnimatedSprite2D:
	if not value is Dictionary or not value.get("path") is String:
		return null
	for field in ["columns", "cell_size", "fps"]:
		if not (value.get(field) is int or value.get(field) is float) or not is_finite(float(value[field])) or float(value[field]) <= 0.0:
			return null
	var factor: Variant = value.get("scale", 1.0)
	var pivot: Variant = value.get("foot_pivot")
	if not (factor is int or factor is float) or not is_finite(float(factor)) or float(factor) <= 0.0 \
			or not pivot is Array or pivot.size() != 2:
		return null
	for coordinate in pivot:
		if not (coordinate is int or coordinate is float) or not is_finite(float(coordinate)):
			return null
	var texture: Texture2D = null
	if ResourceLoader.exists(value.path):
		texture = load(value.path) as Texture2D
	elif FileAccess.file_exists(value.path):
		var image := Image.load_from_file(ProjectSettings.globalize_path(value.path))
		if image != null and not image.is_empty():
			texture = ImageTexture.create_from_image(image)
	if texture == null:
		return null
	var cell := int(value.cell_size)
	var columns := int(value.columns)
	if cell <= 0 or columns <= 0 or texture.get_width() != columns * cell or texture.get_height() != cell:
		return null
	var frames := SpriteFrames.new()
	frames.set_animation_speed("default", float(value.fps))
	for index in range(columns):
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(index * cell, 0, cell, cell)
		frames.add_frame("default", atlas)
	var overlay := AnimatedSprite2D.new()
	overlay.name = "IdleLifeEventVisual"
	overlay.sprite_frames = frames
	overlay.scale = Vector2.ONE * float(factor)
	overlay.position = (Vector2.ONE * cell * 0.5 - Vector2(float(pivot[0]), float(pivot[1]))) * float(factor) + Vector2(0, Geometry.AGENT_GROUND_SINK)
	return overlay
