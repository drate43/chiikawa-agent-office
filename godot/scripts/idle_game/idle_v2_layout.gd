extends RefCounted

const VILLAGE_SIZE := Vector2(1440.0, 1120.0)
const CENTRAL_EDGE := Vector2(1440.0, 810.0)
const OUTER_SCALE := Vector2(0.60, 0.65)
const SOURCE_BOUNDS := Rect2(0, 0, 3200, 1575)
const BOUNDS := Rect2(0, 0,
	CENTRAL_EDGE.x + (SOURCE_BOUNDS.size.x - CENTRAL_EDGE.x) * OUTER_SCALE.x,
	CENTRAL_EDGE.y + (SOURCE_BOUNDS.size.y - CENTRAL_EDGE.y) * OUTER_SCALE.y)
const FULL_VILLAGE_NODES := [{"id": 5104, "point": [449, 354]}]
const FULL_VILLAGE_EDGES := [[5102, 5104], [5104, 43], [85, 5210]]

# Width and color describe worn ground. Each row follows real graph edges.
const VILLAGE_TRACKS := [
	[[92, 5101, 5102, 44], 15.0, Color("#e1caac")],
	[[71, 2301, 2302], 10.0, Color("#e2cdab")],
	[[5102, 5104, 43], 12.0, Color("#dec9ab")],
	[[85, 5210], 12.0, Color("#d8c599")],
	[[44, 43, 8, 10, 11, 70, 77, 42], 16.0, Color("#e6c5a2")],
	[[39, 38, 37, 57, 36, 35, 34, 33], 21.0, Color("#e4c49b")],
	[[36, 5230], 15.0, Color("#e9c29c")],
	[[33, 97], 12.0, Color("#d7c29b")],
	[[39, 83, 86, 87, 5210, 5211, 5221], 17.0, Color("#d8c599")],
	[[36, 5227, 5215, 5214, 5213, 5212, 5228], 16.0, Color("#d8c599")],
]
const EAST_TRACK := [[[1002, 1003, 1004], 13.0, Color("#d8c9a1")]]
const OUTER_TRACKS := [
	[[87, 2051, 2052, 2019, 2020, 2021], 12.0, Color("#d7cb9f")],
	[[1004, 2001, 2002, 2007, 2008, 2009, 2010], 13.0, Color("#d6cba6")],
	[[2002, 2003, 2004, 2013], 12.0, Color("#d4c39e")],
	[[2040, 2049], 10.0, Color("#d8c9a1")],
	[[2044, 2050], 10.0, Color("#d8c9a1")],
	[[2002, 2025, 2005, 2006], 16.0, Color("#dec2a3")],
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
