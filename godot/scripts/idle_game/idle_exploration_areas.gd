extends RefCounted

const V2Layout := preload("res://scripts/idle_game/idle_v2_layout.gd")

# Clearings include their road entry. Buildings, props and other residents clip the actual walkable surface.
const SOURCE_AREAS := {
	61: Rect2(650, 440, 235, 185),
	2015: Rect2(2360, 685, 280, 175),
	2016: Rect2(2150, 1170, 300, 135),
	2049: Rect2(2770, 655, 380, 245),
	2050: Rect2(2730, 1100, 425, 260), # Open slope north of the rest mat and everyday lane.
}


# The first leg stays within sight of the road entry. Further choices use the whole clearing.
const SOURCE_ENTRY_CLEARINGS := {
	61: Rect2(735, 460, 132, 139),
	2015: Rect2(2440, 740, 120, 120),
	2016: Rect2(2240, 1185, 120, 120),
	2049: Rect2(2800, 720, 120, 100),
	2050: Rect2(2820, 1180, 120, 120),
}


static var AREAS := _relayout_areas()
static var ENTRY_CLEARINGS := _relayout_entry_clearings()


static func _relayout_areas() -> Dictionary:
	var result := {}
	for entry: int in SOURCE_AREAS:
		result[entry] = V2Layout.rectangle(SOURCE_AREAS[entry])
	return result


static func _relayout_entry_clearings() -> Dictionary:
	var result := {}
	for entry: int in SOURCE_ENTRY_CLEARINGS:
		var source: Rect2 = SOURCE_ENTRY_CLEARINGS[entry]
		var center := V2Layout.point(source.get_center())
		# A resident still needs the same space next to a road for the first steps.
		result[entry] = Rect2(center - source.size / 2.0, source.size).intersection(AREAS[entry])
	return result


static func destination_bounds(entry: int, starting_from_entry: bool) -> Rect2:
	var bounds: Rect2 = ENTRY_CLEARINGS[entry] if starting_from_entry else AREAS[entry]
	return bounds.grow(-18.0)


static func available(graph: AStar2D) -> Dictionary:
	var result := {}
	for entry in AREAS:
		if graph.has_point(entry):
			result[entry] = AREAS[entry]
	return result
