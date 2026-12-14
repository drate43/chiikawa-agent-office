extends RefCounted

# The high-resolution sheets use exactly the same keys and timing as the active
# actor. Load just the current visit, leaving world SpriteFrames untouched.
const INDEX := preload("res://data/idle_game/room_poses.json")
const SCALE := 4
const CELL := 128 * SCALE


static func sheet_for(id: String, frames: SpriteFrames, animation: StringName) -> Texture2D:
	var path: String = INDEX.data.get(id, {}).get(String(animation), "")
	if path.is_empty() or frames == null or not frames.has_animation(animation):
		return null
	var sheet := load(path) as Texture2D
	if sheet == null or sheet.get_size() != Vector2(CELL * frames.get_frame_count(animation), CELL):
		return null
	return sheet


static func tile_for(sheet: Texture2D, index: int) -> AtlasTexture:
	var tile := AtlasTexture.new()
	tile.atlas = sheet
	var size := sheet.get_height()
	tile.region = Rect2(index * size, 0, size, size)
	tile.filter_clip = true
	return tile


static func mirror(view: Sprite2D, actor: Node2D, pose: Transform2D) -> void:
	var source: AnimatedSprite2D = actor.sprite
	var frames := source.sprite_frames
	var sheet := sheet_for(actor.character_id, frames, source.animation)
	view.flip_h = source.flip_h
	if sheet == null:
		view.hframes = 1
		view.frame = 0
		view.texture = frames.get_frame_texture(source.animation, source.frame)
		view.transform = pose
		return
	view.texture = sheet
	view.hframes = frames.get_frame_count(source.animation)
	view.frame = source.frame
	view.transform = pose.scaled_local(Vector2.ONE / SCALE)


# Another customer entering or the user opening the panel must not restart a bite.
static func resume(view: AnimatedSprite2D, previous: AnimatedSprite2D, source: AnimatedSprite2D) -> void:
	for actor: AnimatedSprite2D in [previous, source]:
		if actor != null and actor.animation == view.animation and actor.frame < view.sprite_frames.get_frame_count(view.animation):
			view.set_frame_and_progress(actor.frame, actor.frame_progress)
			return


static func apply(view: AnimatedSprite2D, id: String, greet := false) -> void:
	var original := view.sprite_frames
	var active := view.animation
	var required := [active]
	if greet:
		required.append_array([&"idle_E", &"idle_W"])
	var detail := SpriteFrames.new()
	detail.remove_animation(&"default")
	for animation: StringName in required:
		var sheet := sheet_for(id, original, animation)
		if sheet == null:
			return
		detail.add_animation(animation)
		detail.set_animation_speed(animation, original.get_animation_speed(animation))
		detail.set_animation_loop(animation, original.get_animation_loop(animation))
		for i in original.get_frame_count(animation):
			detail.add_frame(animation, tile_for(sheet, i), original.get_frame_duration(animation, i))
	var frame := view.frame
	var progress := view.frame_progress
	var playing := view.is_playing()
	view.sprite_frames = detail
	view.animation = active
	view.scale /= SCALE
	view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if playing:
		view.play(active)
	view.set_frame_and_progress(frame, progress)
