extends RefCounted
## Local V2 prototype facades. All offsets are in village units. Optional third field is texture pixels per unit.

const FACADES := {
	"home": [preload("res://assets/candidates/v2_facility_exteriors/home.png"), Vector2(72, 126)],
	"cave_home": [preload("res://assets/candidates/v2_facility_exteriors/cave_home.png"), Vector2(72, 97)],
	"hut_home": [preload("res://assets/candidates/v2_facility_exteriors/hut_home.png"), Vector2(67, 108)],
	"market": [preload("res://assets/candidates/v2_facility_exteriors/market.png"), Vector2(82, 124)],
	"pochette": [preload("res://assets/candidates/v2_building_models/pochette.png"), Vector2(75, 108), 3.0],
	"ramen": [preload("res://assets/candidates/v2_building_models/ramen.png"), Vector2(77, 129), 3.0],
	"labor": [preload("res://assets/candidates/v2_building_models/labor.png"), Vector2(66, 112), 3.0],
	"bookshop": [preload("res://assets/candidates/v2_facility_exteriors/bookshop.png"), Vector2(43, 69)],
	"bookshop_v2": [preload("res://assets/candidates/v2_building_models/bookshop_v2.png"), Vector2(41, 67), 3.0],
	"hunt": [preload("res://assets/candidates/v2_building_models/hunt.png"), Vector2(70, 115), 3.0],
}


static func visual_rect(id: String, door_world: Vector2) -> Rect2:
	var facade: Array = FACADES[id]
	var texture: Texture2D = facade[0]
	var door_px: Vector2 = facade[1]
	var density := float(facade[2]) if facade.size() > 2 else 1.0
	return Rect2(door_world - door_px, texture.get_size() / density)


static func draw_facade(canvas: CanvasItem, id: String, door_world: Vector2) -> void:
	canvas.draw_texture_rect(FACADES[id][0], visual_rect(id, door_world), false)
