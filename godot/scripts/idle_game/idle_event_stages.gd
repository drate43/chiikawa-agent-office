extends RefCounted

# All points returned are graph nodes; visual offsets are never used as off-road destinations.
const VENUE_SNAP_DISTANCE := 40.0
const OFFSET_SNAP_DISTANCE := 24.0
const OCCUPIED_DISTANCE := 96.0
const DOOR_DISTANCE := 96.0
const NARROW_NODES := [29, 30, 31, 32, 33, 34]
const VENUE_NODES := [
	{"id": 1801, "point": [1140, 620]},
	{"id": 1802, "point": [1200, 700]},
	{"id": 1803, "point": [900, 620]},
	{"id": 1804, "point": [1150, 680]},
	{"id": 1805, "point": [1165, 240]},
]
const VENUE_EDGES := [[50, 1801], [1801, 1802], [36, 1803], [1802, 1804], [15, 1805]]


static func with_venue_nodes(content: Dictionary) -> Dictionary:
	var copy := content.duplicate(true)
	for node: Dictionary in VENUE_NODES:
		if not copy.paths.nodes.any(func(existing: Dictionary) -> bool: return int(existing.id) == int(node.id)):
			copy.paths.nodes.append(node.duplicate(true))
	for edge: Array in VENUE_EDGES:
		if not copy.paths.edges.has(edge):
			copy.paths.edges.append(edge.duplicate())
	return copy


# Stage-less events need no anchor. Unsupported stage zones are never relocated silently.
static func resolve(event: Dictionary, graph: AStar2D, bounds: Rect2, ramen_entrance: Vector2,
		occupied_points: Array = [], protected_rects: Array = [], busy_zones: Array = []) -> Dictionary:
	if event.has("zone_quiet"):
		var zone := String(event.zone_quiet)
		if zone not in ["rest", "east_trail"]:
			return {"status": "unsupported", "reason": "zone_unavailable"}
		if zone in busy_zones:
			return {"status": "busy", "reason": "zone_busy"}
	if not event.has("stage"):
		return {"status": "ready", "stage": null, "targets": {}}
	var stage: Dictionary = event.stage
	if stage.get("venue", "") != "ramen" or not stage.get("offsets") is Array:
		return {"status": "unsupported", "reason": "stage_unavailable"}
	if graph.get_point_count() == 0 or not bounds.has_point(ramen_entrance):
		return {"status": "unsupported", "reason": "venue_unavailable"}
	var had_viable_candidate := false
	for offset in stage.offsets:
		if not offset is Array or offset.size() != 2:
			continue
		var desired := ramen_entrance + Vector2(float(offset[0]), float(offset[1]))
		var lead_id := graph.get_closest_point(desired)
		var lead := graph.get_point_position(lead_id)
		if lead_id in NARROW_NODES or lead.distance_to(desired) > VENUE_SNAP_DISTANCE or lead.distance_to(ramen_entrance) < DOOR_DISTANCE or not bounds.has_point(lead):
			continue
		var targets := {"lead": {"node_id": lead_id, "position": lead}}
		var valid := true
		for step in event.get("performance", {}).get("steps", []):
			if step.get("do", "") != "walk_to" or step.get("target", "") != "stage":
				continue
			var who := String(step.get("who", "lead"))
			var off: Array = step.get("offset", [0, 0])
			if off.size() != 2:
				valid = false
				break
			var target := lead + Vector2(float(off[0]), float(off[1]))
			var id := graph.get_closest_point(target)
			var point := graph.get_point_position(id)
			if id in NARROW_NODES or point.distance_to(target) > OFFSET_SNAP_DISTANCE or not bounds.has_point(point) or graph.get_id_path(lead_id, id).is_empty():
				valid = false
				break
			if who != "lead" and point.distance_to(lead) < 64.0:
				valid = false
				break
			targets[who] = {"node_id": id, "position": point}
		if not valid:
			continue
		had_viable_candidate = true
		var blocked := false
		for target in targets.values():
			var point: Vector2 = target.position
			for rect: Rect2 in protected_rects:
				if rect.has_point(point):
					blocked = true
			for occupied: Vector2 in occupied_points:
				if occupied.distance_to(point) < OCCUPIED_DISTANCE:
					blocked = true
		if not blocked:
			return {"status": "ready", "stage": lead, "targets": targets}
	return {"status": "busy" if had_viable_candidate else "unsupported",
		"reason": "occupied" if had_viable_candidate else "no_safe_anchor"}
