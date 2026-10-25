class_name CharacterActionManifest
extends Resource

@export var character_id := ""
@export var action_frames: SpriteFrames
@export var animations: Dictionary = {}


func animation_for(action_type: String, direction: String) -> String:
	return String(animations.get(action_type + "_" + direction, ""))
