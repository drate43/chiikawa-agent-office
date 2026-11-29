extends RefCounted
## Local V2 prototype facades. All offsets are native texture pixels.

const FACADES := {
	"home": [preload("res://assets/candidates/v2_facility_exteriors/home.png"), Vector2(72, 126)],
	"cave_home": [preload("res://assets/candidates/v2_facility_exteriors/cave_home.png"), Vector2(72, 97)],
	"hut_home": [preload("res://assets/candidates/v2_facility_exteriors/hut_home.png"), Vector2(67, 108)],
	"market": [preload("res://assets/candidates/v2_facility_exteriors/market.png"), Vector2(82, 124)],
	"pochette": [preload("res://assets/candidates/v2_facility_exteriors/pochette.png"), Vector2(75, 108)],
	"ramen": [preload("res://assets/candidates/v2_facility_exteriors/ramen.png"), Vector2(77, 129)],
	"labor": [preload("res://assets/candidates/v2_facility_exteriors/labor.png"), Vector2(66, 112)],
	"bookshop": [preload("res://assets/candidates/v2_facility_exteriors/bookshop.png"), Vector2(43, 69)],
	"bookshop_v2": [preload("res://assets/candidates/v2_facility_exteriors/bookshop_v2.png"), Vector2(41, 67)],
	"hunt": [preload("res://assets/candidates/v2_facility_exteriors/hunt.png"), Vector2(70, 115)],
}


static func visual_rect(id: String, door_world: Vector2) -> Rect2:
	var facade: Array = FACADES[id]
	var texture: Texture2D = facade[0]
	var door_px: Vector2 = facade[1]
	return Rect2(door_world - door_px, texture.get_size())


static func draw_facade(canvas: CanvasItem, id: String, door_world: Vector2) -> void:
	var facade: Array = FACADES[id]
	var door_px: Vector2 = facade[1]
	canvas.draw_texture(facade[0], door_world - door_px)
