extends Node2D

# These are local, unapproved candidate poses. They are not directional sprite sheets.
const IDLE_ASSETS := {
	"ramen_armor": "res://assets/candidates/ramen_armor_gemini_web_20261127/idle.png",
	"pochette_armor": "res://assets/candidates/pochette_armor_poses_20261103/idle.png",
	"labor_armor": "res://assets/candidates/labor_armor_actions_gpt_v1/idle.png"}

const BODY_HEIGHT := 112.0
const FOOT_OFFSET_Y := -8.0
const VISIBLE_ALPHA := 0.25

var staff_id := ""
var sprite: AnimatedSprite2D
var clips = null
var standing_scale := 1.0
var job_motion: Tween


# The world supplies the actual on-screen position; invalid IDs or assets fail closed.
func configure(id: String, point: Vector2) -> bool:
	if not IDLE_ASSETS.has(id) or not point.is_finite():
		return false
	var path: String = IDLE_ASSETS[id]
	var texture: Texture2D = null
	if ResourceLoader.exists(path):
		texture = load(path) as Texture2D
	elif FileAccess.file_exists(path):
		var image := Image.load_from_file(ProjectSettings.globalize_path(path))
		if image != null and not image.is_empty():
			texture = ImageTexture.create_from_image(image)
	if texture == null or not _apply_pose(texture):
		return false
	staff_id = id
	position = point
	return true


func available() -> bool:
	return not staff_id.is_empty() and is_inside_tree() and is_visible_in_tree() and is_instance_valid(sprite) and sprite.is_visible_in_tree()


func set_pose(path: String) -> bool:
	if not IDLE_ASSETS.values().has(path) and not path in [
		"res://assets/candidates/ramen_armor_gemini_web_20261127/welcome.png",
		"res://assets/candidates/ramen_armor_gemini_web_20261127/work.png",
		"res://assets/candidates/pochette_armor_poses_20261103/welcome.png",
		"res://assets/candidates/pochette_armor_poses_20261103/work.png",
		"res://assets/candidates/labor_armor_actions_gpt_v1/paper.png",
		"res://assets/candidates/labor_armor_actions_gpt_v1/point.png",
		"res://assets/candidates/labor_armor_actions_gpt_v1/reward.png"]:
		return false
	if not ResourceLoader.exists(path):
		return false
	var texture := load(path) as Texture2D
	return texture != null and _apply_pose(texture)


func set_job_pose(path: String, offset_x: float) -> bool:
	if not set_pose(path):
		return false
	if job_motion != null and job_motion.is_valid():
		job_motion.kill()
	job_motion = create_tween()
	job_motion.tween_property(sprite, "position:x", offset_x, 0.28).set_trans(Tween.TRANS_SINE)
	return true


func _apply_pose(texture: Texture2D) -> bool:
	# The imported texture can be smaller than its source PNG.
	var image := texture.get_image()
	if image == null or image.is_empty():
		return false
	if image.is_compressed() and image.decompress() != OK:
		return false
	var top := image.get_height()
	var bottom := 0
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			if image.get_pixel(x, y).a >= VISIBLE_ALPHA:
				top = mini(top, y)
				bottom = y + 1
				break
	if bottom <= top:
		return false
	var scale_factor := BODY_HEIGHT / float(bottom - top)
	var frames := SpriteFrames.new()
	frames.add_animation("idle_S")
	frames.add_frame("idle_S", texture)
	if not is_instance_valid(sprite):
		sprite = AnimatedSprite2D.new()
		add_child(sprite)
	sprite.sprite_frames = frames
	sprite.scale = Vector2.ONE * scale_factor
	sprite.position.y = FOOT_OFFSET_Y - (bottom - texture.get_height() / 2.0) * scale_factor
	sprite.play("idle_S")
	return true


# The shared adapter validates the actual sheet supplied by a clip command.
func capabilities() -> Dictionary:
	return {"face_directions": ["S"], "say": true, "clip_sheet": true, "clip_variant": false}
