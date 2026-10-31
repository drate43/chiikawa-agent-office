extends RefCounted
# Optional adapter for an AnimatedSprite2D; unsupported directions are never guessed.

var sprite: AnimatedSprite2D
var followup := ""
var followup_direction := ""


func _init(target: AnimatedSprite2D) -> void:
	sprite = target
	sprite.animation_finished.connect(_on_animation_finished)


func is_animation_available(action: String, direction: String) -> bool:
	return sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation(action + "_" + direction)


func get_available_animations() -> PackedStringArray:
	return PackedStringArray() if sprite == null or sprite.sprite_frames == null else sprite.sprite_frames.get_animation_names()


func play_animation(action: String, direction: String) -> bool:
	if not is_animation_available(action, direction):
		return false
	followup = ""
	sprite.play(action + "_" + direction)
	return true


func play_one_shot(action: String, direction: String, after: String = "idle") -> bool:
	if not is_animation_available(action, direction):
		return false
	var name := action + "_" + direction
	if sprite.sprite_frames.get_animation_loop(name):
		return false
	followup = after
	followup_direction = direction
	sprite.play(name)
	return true


func return_to_idle(direction: String) -> bool:
	return play_animation("idle", direction)


func _on_animation_finished() -> void:
	if followup.is_empty():
		return
	var action := followup
	var direction := followup_direction
	followup = ""
	play_animation(action, direction)
