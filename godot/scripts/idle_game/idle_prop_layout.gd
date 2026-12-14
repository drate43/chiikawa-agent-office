extends RefCounted

const PROP_IDS := ["cushion", "snack_basket", "tidy_basket"]


# The district road uses node 83 and the labor counter reserves 5221.
# Both cushions need their own dead-end approach off those routes.
const CUSHION_SIDE := {"goal": [126, 752], "anchor": [126, 738], "approaches": [5303], "allowed": ["cushion"]}


static func install_cushion_bays(content: Dictionary) -> void:
	var cushion: Dictionary = content.activities.cushion
	cushion.goal = [1045, 922]
	cushion.prop_anchor = [1045, 908]
	cushion.approaches = [5302]
	content.paths.nodes.append_array([
		{"id": 5301, "point": [976, 924]}, {"id": 5302, "point": cushion.goal},
		{"id": 5303, "point": CUSHION_SIDE.goal},
	])
	content.paths.edges.append_array([[5215, 5301], [5301, 5302], [5403, 5303]])


static func default_slots(content: Dictionary) -> Dictionary:
	var result := {}
	for id in PROP_IDS:
		var action: Dictionary = content.activities[id]
		result[id] = {"goal": action.goal.duplicate(), "anchor": action.get("prop_anchor", action.goal).duplicate(),
			"approaches": action.approaches.duplicate()}
	return result


# Existing saves omit placements. An absent entry means the original slot for that prop.
static func plan_move(content: Dictionary, graph: AStar2D, slots: Dictionary, placements: Dictionary,
		placed_props: Dictionary, busy_props: Array, prop_id: String, target_slot: String,
		protected_rects: Array) -> Dictionary:
	if prop_id not in PROP_IDS or not placed_props.has(prop_id) or not slots.has(target_slot):
		return {"ok": false, "reason": "invalid", "placements": placements.duplicate(true)}
	var source := String(placements.get(prop_id, prop_id))
	if source == target_slot:
		return {"ok": true, "reason": "unchanged", "placements": placements.duplicate(true)}
	var other := ""
	for id in PROP_IDS:
		if id != prop_id and placed_props.has(id) and String(placements.get(id, id)) == target_slot:
			other = id
			break
	if prop_id in busy_props or (not other.is_empty() and other in busy_props):
		return {"ok": false, "reason": "busy", "placements": placements.duplicate(true)}
	var next := placements.duplicate(true)
	next[prop_id] = target_slot
	if not other.is_empty():
		next[other] = source
	for id in [prop_id, other]:
		if id.is_empty():
			continue
		var slot_id := String(next[id])
		if not slots.has(slot_id) or not _valid_slot(content, graph, slots[slot_id], id, protected_rects):
			return {"ok": false, "reason": "unsafe_slot", "placements": placements.duplicate(true)}
	var rectangles := []
	for id in PROP_IDS:
		if not placed_props.has(id):
			continue
		var slot_id := String(next.get(id, id))
		if not slots.has(slot_id):
			return {"ok": false, "reason": "invalid", "placements": placements.duplicate(true)}
		var rect := prop_rect(content, id, slots[slot_id])
		for existing: Rect2 in rectangles:
			if rect.intersects(existing):
				return {"ok": false, "reason": "collision", "placements": placements.duplicate(true)}
		rectangles.append(rect)
	return {"ok": true, "reason": "moved", "placements": next}


static func apply_layout(content: Dictionary, slots: Dictionary, placements: Dictionary) -> Dictionary:
	var result := content.duplicate(true)
	var anchors := {}
	for id in PROP_IDS:
		var slot_id := String(placements.get(id, id))
		if not slots.has(slot_id):
			slot_id = id
		var slot: Dictionary = slots[slot_id]
		result.activities[id].goal = slot.goal.duplicate()
		result.activities[id].approaches = slot.approaches.duplicate()
		anchors[id] = slot.anchor.duplicate()
	return {"content": result, "anchors": anchors}


static func _valid_slot(content: Dictionary, graph: AStar2D, slot: Dictionary, prop_id: String, protected_rects: Array) -> bool:
	if not slot.has("goal") or not slot.has("anchor") or not slot.has("approaches"):
		return false
	if slot.has("allowed") and prop_id not in slot.allowed:
		return false
	var approaches: Array = slot.approaches
	var required := 2 if content.activities[prop_id].get("paired", false) else 1
	if approaches.size() < required:
		return false
	var seen := {}
	for raw_id in approaches:
		var id := int(raw_id)
		if not graph.has_point(id) or seen.has(id):
			return false
		if prop_id == "cushion" and (graph.get_point_connections(id).size() != 1
				or not graph.get_point_position(id).is_equal_approx(_point(slot.goal))):
			return false
		seen[id] = true
	var rect := prop_rect(content, prop_id, slot)
	for blocked: Rect2 in protected_rects:
		if rect.intersects(blocked) or blocked.has_point(_point(slot.goal)):
			return false
	for id in graph.get_point_ids():
		var start := graph.get_point_position(id)
		for neighbor in graph.get_point_connections(id):
			if neighbor <= id:
				continue
			var end := graph.get_point_position(neighbor)
			# Only the final spur may enter its own cushion. Both junctions and
			# every unrelated road stay clear, including traffic to the counter.
			if prop_id == "cushion" and ((seen.has(id) and rect.has_point(start) and not rect.has_point(end)) \
					or (seen.has(neighbor) and rect.has_point(end) and not rect.has_point(start))):
				continue
			if segment_intersects_rect(start, end, rect):
				return false
	return true


static func prop_rect(content: Dictionary, id: String, slot: Dictionary) -> Rect2:
	for prop: Dictionary in content.props:
		if prop.id == id:
			return Rect2(_point(slot.anchor) - _point(prop.visual.pivot), _point(prop.visual.size))
	return Rect2()


static func _point(value: Array) -> Vector2:
	return Vector2(float(value[0]), float(value[1]))


static func segment_intersects_rect(start: Vector2, end: Vector2, rect: Rect2) -> bool:
	if rect.has_point(start) or rect.has_point(end):
		return true
	var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	for i in 4:
		if Geometry2D.segment_intersects_segment(start, end, corners[i], corners[(i + 1) % 4]) != null:
			return true
	return false
