extends CharacterBody2D

signal ground_motion(actor: Node2D, before: Vector2, after: Vector2, delta: float)

const DIRECTIONS := ["E", "SE", "S", "SW", "W", "NW", "N", "NE"]
const RESIDENT_TEXTURE := "res://assets/candidates/resident_mouse_poc/resident_pajama_lavender_v1.png"
const FrameGeometry := preload("res://scripts/frame_geometry.gd")

var move_speed := 132.0
var controlled := true
var manual_input_suspended := false
var facing := "S"
var walk_frames: SpriteFrames
var walk_scale := 1.0
var walk_preview := false
var walk_clock := 0.0

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var resident_sprite: Sprite2D = $VisitorResidentSprite


func _ready() -> void:
	sprite.sprite_frames = walk_frames
	sprite.position = FrameGeometry.SPRITE_OFFSET + Vector2(0, FrameGeometry.AGENT_GROUND_SINK)
	sprite.scale = Vector2.ONE * walk_scale
	sprite.play("idle_S")
	var source := ProjectSettings.globalize_path(RESIDENT_TEXTURE)
	if FileAccess.file_exists(source):
		var image := Image.load_from_file(source)
		if image != null and not image.is_empty():
			resident_sprite.texture = ImageTexture.create_from_image(image)
	resident_sprite.visible = not walk_preview and resident_sprite.texture != null
	sprite.visible = not resident_sprite.visible


func _physics_process(delta: float) -> void:
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down") if controlled and not manual_input_suspended else Vector2.ZERO
	velocity = direction * move_speed
	var before := global_position
	if direction != Vector2.ZERO:
		move_and_slide()
		var octant := posmod(roundi(wrapf(direction.angle(), 0.0, TAU) / (PI / 4.0)), 8)
		facing = DIRECTIONS[octant]
		var animation := "walk_" + facing
		if sprite.animation != animation:
			sprite.play(animation)
	else:
		var animation := "idle_" + facing
		if sprite.animation != animation:
			sprite.play(animation)
	ground_motion.emit(self, before, global_position, delta)


func _process(delta: float) -> void:
	if not resident_sprite.visible:
		return
	if velocity.length_squared() > 16.0:
		walk_clock += delta * 14.0
		resident_sprite.position.y = -48.0 - absf(sin(walk_clock)) * 2.0
		if absf(velocity.x) > 8.0:
			resident_sprite.flip_h = velocity.x < 0.0
	else:
		resident_sprite.position.y = move_toward(resident_sprite.position.y, -48.0, delta * 20.0)
