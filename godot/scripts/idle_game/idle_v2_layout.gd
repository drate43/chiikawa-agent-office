extends RefCounted

const VILLAGE_SIZE := Vector2(1440.0, 1120.0)
const CENTRAL_EDGE := Vector2(1440.0, 810.0)
const OUTER_SCALE := Vector2(0.60, 0.65)
const SOURCE_BOUNDS := Rect2(0, 0, 3200, 1575)
const BOUNDS := Rect2(0, 0,
	CENTRAL_EDGE.x + (SOURCE_BOUNDS.size.x - CENTRAL_EDGE.x) * OUTER_SCALE.x,
	CENTRAL_EDGE.y + (SOURCE_BOUNDS.size.y - CENTRAL_EDGE.y) * OUTER_SCALE.y)
const FULL_VILLAGE_NODES := [{"id": 5104, "point": [449, 354]}]
const FULL_VILLAGE_EDGES := [[5102, 5104], [5104, 43]]

# Graph links that share a doorstep with an approach in idle_open_ground meet
# it at the same node. Keep passing lanes and individual seats off the map.
const VILLAGE_TRACKS := [
	[[3, 92, 5101, 5102, 44], 14.0, Color("#e1caac")],
	[[71, 5404, 2301, 2302], 14.0, Color("#e2cdab")],
	[[5404, 5405, 5406, 77], 14.0, Color("#dfbf99")],
	[[8, 5501], 13.0, Color("#dfc6a8")],
	[[5402, 5403], 16.0, Color("#e0c29c")],
	[[5210, 87, 5505, 72], 12.0, Color("#d8c599")],
	[[5402, 2, 3, 4, 5, 6, 39], 18.0, Color("#e6c5a2")],
	[[6, 7, 8], 17.0, Color("#e4c49b")],
	[[15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32], 18.0, Color("#d7c29b")],
	[[39, 38, 37, 57], 18.0, Color("#d8c599")],
	[[52, 5214], 16.0, Color("#d8c599")],
	[[36, 5227, 5215], 15.0, Color("#d8c599")],
]
const EAST_TRACK := [
	[[15, 1001, 1002], 17.0, Color("#d8c9a1")],
	[[1004, 1005, 1006, 1007, 24], 17.0, Color("#dbc7a3")],
]
const OUTER_TRACKS := [
	[[87, 2051, 2052, 2019, 2020, 2021, 2022, 2023, 2011, 2012, 2016,
		2044, 2043, 2042, 2041, 2040, 2010, 2009, 2008, 2007, 1006], 16.0, Color("#d7cb9f")],
	[[1004, 2001, 2002, 2025], 18.0, Color("#d6cba6")],
	[[2002, 2007], 16.0, Color("#d6cba6")],
]


static func worn_tracks(graph: AStar2D, mode: String) -> Array[Dictionary]:
	var rows := VILLAGE_TRACKS.duplicate()
	if mode in ["east", "full"]:
		rows.append_array(EAST_TRACK)
	if mode == "full":
		rows.append_array(OUTER_TRACKS)
	var tracks: Array[Dictionary] = []
	for row: Array in rows:
		var points := PackedVector2Array()
		for id: int in row[0]:
			if not graph.has_point(id) or (not points.is_empty() and not graph.are_points_connected(row[0][points.size() - 1], id)):
				break
			points.append(graph.get_point_position(id))
		if points.size() == row[0].size():
			tracks.append({"points": points, "width": row[1], "tint": row[2]})
	return tracks


# Round only the last 12 pixels of each segment at a corner.
static func round_track(points: PackedVector2Array) -> PackedVector2Array:
	var rounded := PackedVector2Array([points[0]])
	for index in range(1, points.size() - 1):
		var vertex := points[index]
		var start := vertex.move_toward(points[index - 1], 12.0)
		var finish := vertex.move_toward(points[index + 1], 12.0)
		for sample in range(5):
			var t := float(sample) / 4.0
			rounded.append(start.lerp(vertex, t).lerp(vertex.lerp(finish, t), t))
	rounded.append(points[-1])
	return rounded


# Only full-map geography uses this transform. Actors and their clearance keep their pixel size.
static func point(source: Vector2) -> Vector2:
	var outer := (source - CENTRAL_EDGE).max(Vector2.ZERO)
	return source - outer + outer * OUTER_SCALE


static func rectangle(source: Rect2) -> Rect2:
	var start := point(source.position)
	return Rect2(start, point(source.end) - start)


static func unproject(world: Vector2) -> Vector2:
	var outer := (world - CENTRAL_EDGE).max(Vector2.ZERO)
	return world - outer + outer / OUTER_SCALE
