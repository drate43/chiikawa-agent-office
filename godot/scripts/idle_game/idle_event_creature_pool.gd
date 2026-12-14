extends RefCounted

# Resources are cached, event leases are bounded by catalog.max_active. Preparing
# a lease does not create, reveal, observe or complete an event creature.
const GoblinGroup := preload("res://scripts/idle_game/idle_goblin_group.gd")
const Geometry := preload("res://scripts/frame_geometry.gd")

var _definitions := {}
var _resources := {}
var _leases := {}
var _parent: Node2D
var _limit := 1


func configure(catalog: Dictionary, parent: Node2D) -> void:
	release()
	_definitions.clear()
	_resources.clear()
	_parent = parent
	_limit = clampi(int(catalog.get("max_active", 1)), 1, 50)
	for definition in catalog.get("events", []):
		if definition is Dictionary and definition.get("id") is String and definition.get("creature") is Dictionary:
			_definitions[definition.id] = definition.duplicate(true)


# Browsing the field guide borrows only the cached picture, never an encounter slot.
func portrait(event_id: String) -> Texture2D:
	var source: Dictionary = _definitions.get(event_id, {}).get("creature", {})
	var sheet: Dictionary = source.get("sheet", {})
	var path: String = sheet.get("path", "")
	if sheet.get("columns") == 1 and ResourceLoader.exists(path):
		return load(path) as Texture2D
	var resource := _resource(sheet)
	return null if resource.is_empty() else resource.frames.get_frame_texture(&"default", 0)


# position is supplied by the NEW scene, never the old event.stage coordinates.
func prepare(event_id: String, role_id: String, position: Vector2) -> Dictionary:
	if role_id.is_empty() or not position.is_finite():
		return {"status": "unsupported", "reason": "invalid_role_or_position"}
	if _leases.has(role_id):
		if _leases[role_id].event_id != event_id:
			return {"status": "blocked", "reason": "role_already_leased"}
		return status(role_id)
	if _leases.size() >= _limit:
		return {"status": "blocked", "reason": "pool_capacity"}
	if not _definitions.has(event_id):
		return {"status": "unsupported", "reason": "no_catalog_creature"}
	var definition: Dictionary = _definitions[event_id]
	var sheet: Variant = definition.creature.get("sheet")
	var resource := _resource(sheet)
	if resource.is_empty():
		return {"status": "unsupported", "reason": "sheet_unavailable_or_invalid"}
	_leases[role_id] = {"event_id": event_id, "role_id": role_id, "position": position,
		"resource": resource, "node": null, "owned": false, "spawned": false}
	return status(role_id)


# Only a planning input: this must not be passed off as a visible actor fact.
# Once a real node exists, use actor_facts() for its current actual position.
func planned_binding(role_id: String) -> Dictionary:
	if not _leases.has(role_id) or _leases[role_id].spawned:
		return {}
	var lease: Dictionary = _leases[role_id]
	if lease.spawned and not is_instance_valid(lease.node):
		return {"status": "unsupported", "reason": "lease_node_lost"}
	return {"id": role_id, "position": lease.position, "available": true,
		"present": false, "visible": false, "planned": true,
		"asset_path": lease.resource.path, "state": "planned"}


# Only the owning event's planning/continuation context may use this lease. It
# remains available during appear/vanish, while visible/present remain truthful.
# Never use execution_only as an actual observation or a discovery trigger.
func execution_binding(role_id: String) -> Dictionary:
	var current := status(role_id)
	if current.status in ["released", "lost"]:
		return {}
	return {"id": role_id, "position": current.position, "available": true,
		"present": current.present, "visible": current.visible, "planned": current.planned,
		"execution_only": true, "asset_path": current.asset_path, "state": current.status}


# Spawn starts hidden. The appear command must show/fade this actual node; the
# pool never claims visibility merely because the resource or node is ready.
func spawn(role_id: String) -> Node2D:
	if not _leases.has(role_id) or not is_instance_valid(_parent) or not _parent.is_inside_tree():
		return null
	var lease: Dictionary = _leases[role_id]
	if is_instance_valid(lease.node):
		return lease.node
	if lease.spawned:
		return null
	var node: Node2D
	if lease.resource.path == GoblinGroup.GROUP_PATH:
		var group := GoblinGroup.new()
		group.setup(lease.resource.scale, Geometry.AGENT_GROUND_SINK)
		node = group
	else:
		node = Node2D.new()
		var sprite := AnimatedSprite2D.new()
		sprite.name = "CreatureSprite"
		sprite.sprite_frames = lease.resource.frames
		sprite.position = lease.resource.offset
		sprite.scale = Vector2.ONE * float(lease.resource.scale)
		sprite.play("default")
		node.add_child(sprite)
	node.name = "IdleEventCreature"
	node.position = lease.position
	node.hide()
	_parent.add_child(node)
	lease.node = node
	lease.owned = true
	lease.spawned = true
	return node


# Compatibility with the adapter's CURRENT ownership: register the actual node
# it created, without creating a duplicate or acquiring permission to free it.
# Caller passes the sheet path actually used by appear, not a catalog-only guess.
func adopt(role_id: String, actual_node: Node2D, actual_sheet_path: String) -> Dictionary:
	if not _leases.has(role_id) or not is_instance_valid(actual_node) or not actual_node.is_inside_tree():
		return {"status": "unsupported", "reason": "actual_node_missing"}
	if actual_node.get_parent() != _parent:
		return {"status": "unsupported", "reason": "actual_parent_mismatch"}
	var lease: Dictionary = _leases[role_id]
	if is_instance_valid(lease.node) and lease.node != actual_node:
		return {"status": "blocked", "reason": "different_node_already_owned"}
	if actual_sheet_path != lease.resource.path or not _matching_sprite(actual_node, lease.resource):
		return {"status": "unsupported", "reason": "actual_sheet_mismatch"}
	lease.node = actual_node
	lease.spawned = true
	return status(role_id)


func status(role_id: String) -> Dictionary:
	if not _leases.has(role_id):
		return {"status": "released", "role_id": role_id, "present": false, "visible": false, "planned": false}
	var lease: Dictionary = _leases[role_id]
	var node: Node2D = lease.node if is_instance_valid(lease.node) else null
	var present := node != null and node.is_inside_tree()
	var visible := present and _visible(node, lease.resource)
	return {"status": "visible" if visible else "spawned_hidden" if present else "lost" if lease.spawned else "planned",
		"role_id": role_id, "event_id": lease.event_id, "present": present, "visible": visible,
		"planned": not present and not lease.spawned, "position": node.position if present else lease.position,
		"asset_path": lease.resource.path, "ready": true,
		"source_ref": _definitions[lease.event_id].get("source_ref", "res://data/world_events.json#" + String(lease.event_id))}


func label_obstacles() -> Array[Rect2]:
	var areas: Array[Rect2] = []
	for lease: Dictionary in _leases.values():
		var actor: Node2D = lease.node if is_instance_valid(lease.node) else null
		if actor == null or not _visible(actor, lease.resource):
			continue
		for child in actor.get_children():
			if child is AnimatedSprite2D and child.visible:
				var size: Vector2 = lease.resource.cell
				var origin: Vector2 = child.offset - size * 0.5 if child.centered else child.offset
				areas.append((actor.transform * child.transform * Rect2(origin, size)).grow(3.0))
	return areas


func actor_facts() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for id in _leases:
		var current := status(id)
		if not current.present:
			continue
		result.append({"id": id, "kind": "creature", "present": true, "visible": current.visible,
			"available": current.visible, "position": current.position,
			"planned": false, "asset_path": current.asset_path})
	return result


# Ready means decoded resource availability, not a visible creature or an
# approved/official image. It matches IdleWorldEventContext's props fact format.
func resource_facts() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var seen := {}
	for resource in _resources.values():
		if not seen.has(resource.path):
			seen[resource.path] = true
			result.append({"path": resource.path, "ready": true})
	return result


# Adapter-owned adopted nodes must be cleared by that adapter FIRST. The pool
# frees only nodes it spawned; releasing a borrowed node never deletes it.
func release(role_id: String = "") -> void:
	var ids: Array = _leases.keys() if role_id.is_empty() else [role_id]
	for id in ids:
		if not _leases.has(id):
			continue
		var lease: Dictionary = _leases[id]
		if lease.owned and is_instance_valid(lease.node):
			lease.node.free()
		_leases.erase(id)


func _matching_sprite(node: Node2D, resource: Dictionary) -> bool:
	if resource.path == GoblinGroup.GROUP_PATH:
		if not node is GoblinGroup or node.get_child_count() != GoblinGroup.FEET.size():
			return false
		for member in node.get_children():
			if not member is AnimatedSprite2D or not _sprite_matches(member, resource):
				return false
		return true
	for child in node.get_children():
		if child is AnimatedSprite2D and _sprite_matches(child, resource):
			return true
	return false


func _sprite_matches(sprite: AnimatedSprite2D, resource: Dictionary) -> bool:
	if sprite.sprite_frames == null or not sprite.sprite_frames.has_animation("default") \
			or sprite.sprite_frames.get_frame_count("default") != int(resource.columns):
		return false
	for index in range(int(resource.columns)):
		var texture := sprite.sprite_frames.get_frame_texture("default", index)
		if texture == null or texture.get_size() != resource.cell:
			return false
	return true


func _visible(node: Node2D, resource: Dictionary) -> bool:
	if not node.is_visible_in_tree():
		return false
	var current: Node = node
	while current != null:
		if current is CanvasItem and current.modulate.a <= 0.0:
			return false
		current = current.get_parent()
	for child in node.get_children():
		if child is AnimatedSprite2D and _sprite_matches(child, resource) and child.is_visible_in_tree() \
				and child.modulate.a > 0.0 and child.self_modulate.a > 0.0:
			return true
	return false


func _resource(value: Variant) -> Dictionary:
	if not value is Dictionary or not value.get("path") is String or not value.get("foot_pivot") is Array or value.foot_pivot.size() != 2:
		return {}
	var cell: Variant = value.get("cell_size")
	var size := Vector2.ZERO
	if cell is Array and cell.size() == 2 and _number(cell[0]) and _number(cell[1]):
		size = Vector2(float(cell[0]), float(cell[1]))
	elif _number(cell):
		size = Vector2.ONE * float(cell)
	if not size.is_finite() or size.x <= 0 or size.y <= 0 or size != size.floor() \
			or not _number(value.get("columns")) or float(value.columns) < 1 or float(value.columns) != floorf(float(value.columns)) \
			or not _number(value.get("fps")) or float(value.fps) <= 0 \
			or not _number(value.get("scale", 1.0)) or float(value.get("scale", 1.0)) <= 0 \
			or not _number(value.foot_pivot[0]) or not _number(value.foot_pivot[1]):
		return {}
	var key := JSON.stringify(value)
	if _resources.has(key):
		return _resources[key]
	var texture: Texture2D
	# Raw PNGs work in local candidate builds; imported textures work in exports.
	if FileAccess.file_exists(value.path):
		var bytes := FileAccess.get_file_as_bytes(value.path)
		if bytes.size() < 24 or bytes.slice(0, 8) != PackedByteArray([137, 80, 78, 71, 13, 10, 26, 10]):
			return {}
		var image := Image.new()
		if image.load_png_from_buffer(bytes) != OK or image.is_empty():
			return {}
		texture = ImageTexture.create_from_image(image)
	elif ResourceLoader.exists(value.path):
		texture = load(value.path) as Texture2D
	if texture == null or texture.get_size() != Vector2(size.x * int(value.columns), size.y):
		return {}
	var frames := SpriteFrames.new()
	frames.set_animation_speed("default", float(value.fps))
	for index in range(int(value.columns)):
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(Vector2(index * size.x, 0), size)
		frames.add_frame("default", atlas)
	var factor := float(value.get("scale", 1.0))
	var offset := (size * 0.5 - Vector2(float(value.foot_pivot[0]), float(value.foot_pivot[1]))) * factor + Vector2(0, Geometry.AGENT_GROUND_SINK)
	var resource := {"path": value.path, "frames": frames, "columns": int(value.columns),
		"cell": size, "scale": factor, "offset": offset}
	_resources[key] = resource
	return resource


func _number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))
