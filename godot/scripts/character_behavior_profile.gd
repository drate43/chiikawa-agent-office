class_name CharacterBehaviorProfile
extends Resource

@export var character_id := ""
@export var display_name := ""
@export var personality := "cautious"
@export var available_animations: Array[String] = []
@export var behavior_variants: Dictionary = {}
@export var animation_speed := 1.0
@export var reaction_weights: Dictionary = {}
@export var cooldowns: Dictionary = {}
@export var canon_status := "inspired"
