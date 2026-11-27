extends RefCounted

const BASE := "base"
const EAST := "east"
const VillageLayout := preload("res://scripts/idle_game/idle_v2_layout.gd")
const BASE_BOUNDS := Rect2(Vector2.ZERO, VillageLayout.VILLAGE_SIZE)
const EAST_BOUNDS := Rect2(0, 0, 1800, VillageLayout.VILLAGE_SIZE.y)
const EAST_BACKGROUND := "res://assets/candidates/village_east_trail_ground_20261030/east_trail_ground.png"
const EAST_NODES := [
	{"id": 1001, "point": [1305, 298]},
	{"id": 1002, "point": [1455, 310]},
	{"id": 1003, "point": [1600, 350]},
	{"id": 1004, "point": [1680, 420]},
	{"id": 1005, "point": [1600, 495]},
	{"id": 1006, "point": [1450, 500]},
	{"id": 1007, "point": [1350, 480]},
]
const EAST_EDGES := [[15, 1001], [1001, 1002], [1002, 1003], [1003, 1004], [1004, 1005], [1005, 1006], [1006, 1007], [1007, 24]]


static func restore_mode(value: Variant) -> String:
	return EAST if value is String and value == EAST else BASE


static func build(content: Dictionary, mode: Variant) -> Dictionary:
	var selected := restore_mode(mode)
	var result := {"ok": true, "mode": selected, "content": content.duplicate(true),
		"bounds": BASE_BOUNDS, "background": {}, "visit_nodes": []}
	if selected == BASE:
		return result
	var paths: Dictionary = result.content.paths
	var ids := {}
	for node: Dictionary in paths.nodes:
		ids[int(node.id)] = true
	if not ids.has(15) or not ids.has(24):
		return {"ok": false, "reason": "missing_connection"}
	for node: Dictionary in EAST_NODES:
		if ids.has(int(node.id)):
			return {"ok": false, "reason": "node_conflict"}
	paths.nodes.append_array(EAST_NODES.duplicate(true))
	paths.edges.append_array(EAST_EDGES.duplicate(true))
	result.bounds = EAST_BOUNDS
	result.background = {"path": EAST_BACKGROUND, "rect": Rect2(1450, 350, 330, 171), "approved": false}
	result.visit_nodes = [1003, 1005]
	return result


# Callers must first route residents and cancel/replan paths outside the smaller map.
static func can_return_to_base(actor_positions: Array, route_points: Array) -> bool:
	for point in actor_positions + route_points:
		if not point is Vector2 or not BASE_BOUNDS.has_point(point):
			return false
	return true
