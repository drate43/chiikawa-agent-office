extends Node2D

# The garden art stays independent of the village's game rules and save state.
var definition: Dictionary = {}
var textures: Dictionary = {}
var variant := ""
var stage := -1


func configure(garden_definition: Dictionary) -> void:
	definition = garden_definition
	for key in definition.state_paths:
		var texture: Texture2D = load(String(definition.state_paths[key]))
		assert(texture != null, "Missing garden state texture")
		textures[key] = texture
	position = Vector2(float(definition.point[0]), float(definition.point[1]))
	queue_redraw()


func show_state(next_variant: String, next_stage: int) -> void:
	if variant == next_variant and stage == next_stage:
		return
	variant = next_variant
	stage = next_stage
	queue_redraw()


func _draw() -> void:
	if variant.is_empty() or stage < 0:
		return
	var key := "soil" if stage == 0 else "sprout" if stage == 1 else "leaves" if stage == 2 else variant
	var texture: Texture2D = textures[key]
	draw_texture_rect(texture, Rect2(-65, -79, 130, 80), false)
