extends Node2D

const DIRECTIONS := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]

var direction_index := 4


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo:
		return
	var sprite: AnimatedSprite2D = $Sprite
	if event.keycode == KEY_LEFT or event.keycode == KEY_RIGHT:
		direction_index = posmod(direction_index + (-1 if event.keycode == KEY_LEFT else 1), 8)
		sprite.play("walk_" + DIRECTIONS[direction_index])
	elif event.keycode == KEY_SPACE:
		if sprite.is_playing():
			sprite.pause()
		else:
			sprite.play()
