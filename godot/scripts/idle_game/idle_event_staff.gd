extends Node2D

const VenueStaff := preload("res://scripts/idle_game/idle_venue_staff.gd")

const BODY_HEIGHT := 112.0
const RAMEN_OUTDOOR_BODY_HEIGHT := 100.0
const FOOT_OFFSET_Y := -8.0
const VISIBLE_ALPHA := 0.25

var staff_id := ""
var sprite: AnimatedSprite2D
var clips = null
var standing_scale := 1.0
var job_motion: Tween
var display_height := BODY_HEIGHT


# The world supplies the actual on-screen position; invalid IDs or assets fail closed.
func configure(id: String, point: Vector2, height := BODY_HEIGHT) -> bool:
	var venue := id.trim_suffix("_armor")
	if id != venue + "_armor" or not VenueStaff.ASSETS.has(venue) or not point.is_finite():
		return false
	var path: String = VenueStaff.ASSETS[venue].idle
	var texture := VenueStaff.pose_texture(path)
	if texture == null or not _apply_pose(texture, height):
		return false
	display_height = height
	staff_id = id
	position = point
	return true


func available() -> bool:
	return not staff_id.is_empty() and is_inside_tree() and is_visible_in_tree() and is_instance_valid(sprite) and sprite.is_visible_in_tree()


func set_pose(path: String) -> bool:
	var poses: Dictionary = VenueStaff.ASSETS.get(staff_id.trim_suffix("_armor"), {})
	if not poses.values().has(path):
		return false
	var texture := VenueStaff.pose_texture(path)
	return texture != null and _apply_pose(texture, display_height)


func set_job_pose(path: String, offset_x: float) -> bool:
	if not set_pose(path):
		return false
	if job_motion != null and job_motion.is_valid():
		job_motion.kill()
	job_motion = create_tween()
	job_motion.tween_property(sprite, "position:x", offset_x, 0.28).set_trans(Tween.TRANS_SINE)
	return true


func _visible_row(image: Image, ink: Rect2i, direction: int) -> int:
	var y := ink.position.y if direction == 1 else ink.end.y - 1
	while y >= ink.position.y and y < ink.end.y:
		for x in range(ink.position.x, ink.end.x):
			if image.get_pixel(x, y).a >= VISIBLE_ALPHA:
				return y
		y += direction
	return -1


func _apply_pose(texture: Texture2D, height: float) -> bool:
	# The imported texture can be smaller than its source PNG.
	var image := texture.get_image()
	if image == null or image.is_empty():
		return false
	if image.is_compressed() and image.decompress() != OK:
		return false
	# Only scan the antialiased top and bottom edges of the high-resolution pose.
	var ink := image.get_used_rect()
	if not ink.has_area():
		return false
	var top := _visible_row(image, ink, 1)
	var bottom := _visible_row(image, ink, -1) + 1
	if top < 0 or bottom <= top:
		return false
	var scale_factor := height / float(bottom - top)
	var frames := SpriteFrames.new()
	frames.add_animation("idle_S")
	frames.add_frame("idle_S", texture)
	if not is_instance_valid(sprite):
		sprite = AnimatedSprite2D.new()
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(sprite)
	sprite.sprite_frames = frames
	sprite.scale = Vector2.ONE * scale_factor
	sprite.position.y = FOOT_OFFSET_Y - (bottom - texture.get_height() / 2.0) * scale_factor
	sprite.play("idle_S")
	return true


# The shared adapter validates the actual sheet supplied by a clip command.
func capabilities() -> Dictionary:
	return {"face_directions": ["S"], "say": true, "clip_sheet": true, "clip_variant": false}
