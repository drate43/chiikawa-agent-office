extends SceneTree

const BACKGROUND := preload("res://scripts/village_tile_background.gd")
const LAYOUT := preload("res://world/village_layout.tres")
const DISTRICT := preload("res://world/village_district_candidate.tres")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var background := BACKGROUND.new()
	root.add_child(background)
	var zones: Dictionary = LAYOUT.zones.duplicate(true)
	var info: Dictionary = LAYOUT.zone_info.duplicate(true)
	var paths: Array[PackedVector2Array] = []
	for expanded in [false, true, false]:
		if expanded:
			zones.merge(DISTRICT.zones)
			info.merge(DISTRICT.zone_info)
		else:
			zones.erase("outer_living")
			info.erase("outer_living")
		var size := Vector2i(2304, 1280) if expanded else Vector2i(2048, 1152)
		background.configure(zones, paths, size, info)
		for pair in [[background.forest_layer, Vector2(160, 80)], [background.flora_layer, Vector2(144, 48)]]:
			var layer: TileMapLayer = pair[0]
			if layer.get_used_cells().is_empty():
				_fail("peripheral vegetation disappeared")
				return
			for cell in layer.get_used_cells():
				var footprint := Rect2(layer.map_to_local(cell) - pair[1] * 0.5, pair[1])
				if not Rect2(Vector2.ZERO, Vector2(size)).encloses(footprint):
					_fail("painted tile outside map")
					return
				for zone in info.values():
					if not zone.get("supportedActivities", []).is_empty() and footprint.intersects(zone.bounds):
						_fail("painted vegetation overlaps activity bounds")
						return
	print("VILLAGE ACTION SPACE PASS: base/expanded/restored work clearings and map bounds")
	quit(0)


func _fail(message: String) -> void:
	push_error("VILLAGE ACTION SPACE FAIL: " + message)
	quit(1)
