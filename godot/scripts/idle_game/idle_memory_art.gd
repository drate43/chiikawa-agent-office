extends Control

# The album uses its own stills. It never moves a world actor or advances a clip.
const ActionClips := preload("res://scripts/action_clips.gd")
const Ground := preload("res://scripts/idle_game/idle_open_ground.gd")
const Details := preload("res://scripts/idle_game/idle_field_details.gd")
const Facades := preload("res://scripts/idle_game/idle_facility_exteriors.gd")
const Ramen := preload("res://scripts/idle_game/idle_ramen_room.gd")
const Village := preload("res://data/idle_game/village.json")
const CARD := Rect2(0, 0, 354, 134)

var _shown := []
var _cast: Array[Dictionary] = []


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func show_scene(scene_id: String, participants: Array, roster: Dictionary, discovered: bool) -> void:
	var cast: Array[Dictionary] = []
	if discovered:
		for id in participants:
			if roster.has(id):
				cast.append(roster[id])
	var selection := [scene_id, cast, discovered]
	if _shown == selection:
		return
	_shown = selection
	_cast = cast
	for item in get_children():
		item.free()

	match scene_id:
		"daily_meal":
			_layer(load(Ramen.BACKGROUND), Rect2(0, -36, 354, 211))
			_people("ramen_dining", Vector2(195, 107), 0.86, 4, 75)
		"pochette_visit":
			_layer(preload("res://assets/candidates/v2_interior_models/pochette.png"), Rect2(0, -48, 354, 211))
			_people("idle_SW", Vector2(179, 123), 0.86)
		"snack_share":
			_layer(load("res://assets/candidates/v2_interior_models/usagi_room.png"), Rect2(0, -57, 354, 211))
			_people("canon_share", Vector2(165, 106), 0.82, 3, 85)
			_prop("snack_basket", Rect2(135, 83, 60, 45))
		_:
			_outdoors(scene_id, discovered)
	if not discovered:
		var veil := ColorRect.new()
		veil.color = Color("#fbf2e89c")
		veil.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(veil)
		veil.set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _outdoors(scene_id: String, discovered: bool) -> void:
	var dusk := scene_id == "anoko_recall"
	_layer(Ground.MEADOW, CARD, Color("#bdc9eb") if dusk else Color.WHITE)
	_layer(Details.WASH, Rect2(-40, 37, 445, 130), Color("#ffedb2d2"))
	match scene_id:
		"anoko_recall":
			_layer(Ground.TREES[2], Rect2(251, -108, 174, 218), Color("#93acbc"))
			_layer(Facades.FACADES.hunt[0], Rect2(15, 18, 135, 110))
			if discovered:
				_layer(Details.WASH, Rect2(203, 96, 139, 29), Color("#62493e99"))
				var anoko := AtlasTexture.new()
				anoko.atlas = load("res://assets/candidates/v2_encounter_models/anoko.png")
				anoko.region = Rect2(Vector2.ZERO, Vector2.ONE * anoko.atlas.get_height())
				_layer(anoko, Rect2(206, 0, 120, 120))
			_people("surprised", Vector2(146, 116), 0.77, 2, 76)
			_layer(Ground.ART.bush, Rect2(268, 86, 118, 75))
		"daily_work":
			_layer(Facades.FACADES.labor[0], Rect2(14, -17, 110, 90))
			_layer(Details.ART.bundle, Rect2(42, 67, 77, 59))
			_layer(Ground.ART.bush, Rect2(259, -22, 136, 87))
			var weed := load(Village.data.visual_assets.work_weed) as Texture2D
			for at in [Vector2(236, 62), Vector2(290, 86), Vector2(217, 104), Vector2(123, 45)]:
				_layer(weed, Rect2(at, Vector2(40, 20)))
			_people("grass_pull_hard", Vector2(170, 117), 0.96, 6)
		"daily_rest":
			_layer(Ground.TREES[0], Rect2(-52, -150, 208, 260))
			_layer(Details.ART.bed, Rect2(195, -14, 197, 85))
			_people("resting", Vector2(163, 112), 0.83, 3)
			_layer(Details.ART.clover, Rect2(-4, 85, 99, 41))
		"east_visit":
			_layer(Ground.TREES[1], Rect2(-61, -100, 168, 210))
			_layer(Details.ART.bed, Rect2(191, -33, 195, 85))
			_layer(Details.ART.hollow, Rect2(221, 14, 119, 83))
			_layer(Details.WASH, Rect2(-47, 65, 299, 80), Color("#ebbf89ef"))
			_people("walk_SE", Vector2(146, 110), 0.89, 1)
			_layer(Details.ART.rockrose, Rect2(-24, 73, 135, 60))
		"friends_greet":
			_layer(load(Village.data.visual_assets.chiikawa_home), Rect2(-8, -28, 109, 106))
			_layer(Ground.TREES[2], Rect2(238, -98, 155, 194))
			_layer(Details.ART.bed, Rect2(249, 43, 154, 67))
			_people("idle_SE", Vector2(171, 112), 0.93, 0, 99)
			_layer(Details.ART.clover, Rect2(16, 79, 95, 40))
		"cushion_nap":
			_layer(Ground.TREES[0], Rect2(213, -195, 238, 298))
			_layer(Details.ART.bed, Rect2(-38, -24, 208, 90))
			_layer(Details.WASH, Rect2(26, 9, 392, 145), Color("#71976f84"))
			_prop("cushion", Rect2(77, 10, 188, 120))
			_people("context_sleeping", Vector2(171, 101), 0.91)
			_layer(Details.ART.rockrose, Rect2(245, 75, 129, 57))
		"tidy_help":
			_layer(Details.ART.linen, Rect2(9, -3, 129, 78))
			_layer(Ground.ART.flowers, Rect2(268, 8, 102, 65))
			_people("idle_SE", Vector2(190, 107), 0.88, 0, 126)
			_prop("tidy_basket", Rect2(151, 67, 78, 59))
		"shared_shade":
			_layer(Details.ART.bed, Rect2(-30, 13, 175, 76))
			_layer(Ground.TREES[1], Rect2(219, -95, 168, 210))
			for path in Village.data.restoration.stage_layers:
				_layer(load(path), Rect2(59, -3, 236, 132))
			_people("resting", Vector2(177, 105), 0.65, 2, 78)
			_layer(Details.ART.clover, Rect2(265, 84, 95, 40))
		"garden_flower", "garden_berry":
			var flowers := scene_id == "garden_flower"
			_layer(Ground.TREES[0 if flowers else 1], Rect2(-62 if flowers else 219, -133, 177, 221))
			_layer(Details.ART.bed, Rect2(218 if flowers else -36, -19, 186, 80))
			var state := scene_id.trim_prefix("garden_") if discovered else "leaves"
			_layer(load(Village.data.garden.state_paths[state]), Rect2(108, 18, 138, 85))
			_people("surprised" if flowers else "canon_share", Vector2(177, 116), 0.84, 3, 171)
			_layer(Details.ART.clover, Rect2(128, 94, 98, 41))


func _prop(id: String, box: Rect2) -> void:
	for prop in Village.data.props:
		if prop.id == id:
			_layer(load(prop.visual.asset), box)
			return


func _people(pose: String, center: Vector2, fit: float, frame := 0, spacing := 93.0) -> void:
	for i in _cast.size():
		var person := _cast[i]
		var still := _still(person, "idle_SW" if i == 1 and pose == "idle_SE" else pose, frame)
		var bounds := still.get_image().get_used_rect()
		var foot := center + Vector2((i - (_cast.size() - 1) * 0.5) * spacing, 0)
		var contact := Vector2(bounds.get_center().x, bounds.end.y)
		_layer(Details.WASH, Rect2(foot - Vector2(43, 10) * fit, Vector2(86, 19) * fit), Color("#6a5039a3"))
		_layer(still, Rect2(foot - contact * fit, still.get_size() * fit))


func _still(person: Dictionary, pose: String, frame: int) -> Texture2D:
	if pose == "ramen_dining":
		pose = Ramen.meal_clip(person.id)
	if pose == "canon_share" and not person.action_clip_ids.has(pose):
		pose = "eating"
	if pose in person.action_clip_ids or pose in Village.data.action_clip_ids:
		var clips := ActionClips.new(person.id, [pose], person.action_index)
		var animation := "clip_%s_S" % pose
		if clips.frames.has_animation(animation):
			return clips.frames.get_frame_texture(animation, mini(frame, clips.frames.get_frame_count(animation) - 1))
	var walk := load(person.walk) as SpriteFrames
	var facing := pose if walk.has_animation(pose) else "idle_S"
	return walk.get_frame_texture(facing, mini(frame, walk.get_frame_count(facing) - 1))


# Edge anchors scale the original composition with the album and crop only the scenery.
func _layer(texture: Texture2D, box: Rect2, tint := Color.WHITE) -> void:
	var layer := TextureRect.new()
	layer.mouse_filter = MOUSE_FILTER_IGNORE
	layer.texture = texture
	layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layer.self_modulate = tint
	add_child(layer)
	layer.anchor_left = box.position.x / CARD.size.x
	layer.anchor_top = box.position.y / CARD.size.y
	layer.anchor_right = box.end.x / CARD.size.x
	layer.anchor_bottom = box.end.y / CARD.size.y
