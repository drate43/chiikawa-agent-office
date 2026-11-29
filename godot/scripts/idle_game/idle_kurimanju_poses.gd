extends RefCounted

const SHEET := "res://assets/candidates/kurimanju_v2_life_pose_20261128/poses.png"
const SIP_SHEET := "res://assets/candidates/kurimanju_v2_life_pose_20261128/one_hand.png"
const CELL := 128
const COLUMN_COUNT := 6
const STANDING := {"S": 0, "N": 1, "E": 2, "NE": 2, "SE": 2, "W": 3, "NW": 3, "SW": 3}


static func apply_standing(frames: SpriteFrames) -> void:
	var sheet := _sheet(SHEET)
	if sheet == null:
		return
	var poses: Array[AtlasTexture] = []
	for column in 4:
		poses.append(_pose(sheet, column))
	for direction: String in STANDING:
		var idle := StringName("idle_" + direction)
		frames.clear(idle)
		frames.add_frame(idle, poses[STANDING[direction]])


static func sip_frame(index: int) -> Texture2D:
	var sheet := _sheet(SIP_SHEET)
	return null if sheet == null or index < 0 or index >= COLUMN_COUNT else _pose(sheet, index)


static func _sheet(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	var sheet := load(path) as Texture2D
	return sheet if sheet != null and sheet.get_size() == Vector2(CELL * COLUMN_COUNT, CELL) else null


static func _pose(sheet: Texture2D, column: int) -> AtlasTexture:
	var pose := AtlasTexture.new()
	pose.atlas = sheet
	pose.region = Rect2(column * CELL, 0, CELL, CELL)
	pose.filter_clip = true
	return pose
