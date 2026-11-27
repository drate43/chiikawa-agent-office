extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("IDLE DECOR WORLD FAIL: " + message)


func _village(path: String) -> Node:
	var village := SCENE.instantiate()
	village.save_path = path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	return village


func _run() -> void:
	var path := "/private/tmp/idle-decor-world-%d.json" % OS.get_process_id()
	for suffix in ["", ".tmp", ".bak"]:
		DirAccess.remove_absolute(path + suffix)
	var village := _village(path)
	village.materials = 10
	_check(village.place_prop("cushion"), "first placement succeeds")
	var after_purchase: int = village.materials
	var state: Dictionary = village.resident_states[0]
	state.action = "cushion"
	state.phase = "act"
	village.resident_states[0] = state
	_check(not village.recover_prop("cushion"), "occupied prop cannot disappear under a resident")
	state.action = "home"
	village.resident_states[0] = state
	_check(village.recover_prop("cushion") and village.recovered_props.has("cushion"),
		"safe recovery keeps one owned prop")
	_check(not village.placed_props.has("cushion"), "recovered prop leaves the world")
	_check(village.place_prop("cushion") and village.materials == after_purchase,
		"reinstall does not charge twice or duplicate materials")
	_check(not village.recovered_props.has("cushion"), "installed prop consumes the recovery token")
	_check(village.move_prop("cushion") and village.prop_placements.get("cushion", "") == "cushion_side",
		"owned cushion moves to a validated second slot")
	_check(village.content.activities.cushion.goal == [510, 780] and village.materials == after_purchase,
		"new visual and activity goal move together without a new charge")
	_check(village.move_prop("cushion") and not village.prop_placements.has("cushion"),
		"legacy base slot remains a safe return option")
	_check(Vector2(village.content.activities.cushion.goal[0], village.content.activities.cushion.goal[1]) == Vector2(620, 613),
		"activity target returns with the object")
	var cushion_node: int = village.content.activities.cushion.approaches[0]
	_check(village.path_graph.get_point_connections(cushion_node).size() == 1,
		"cushion dwell is off the through route")
	for prop_id in ["snack_basket", "tidy_basket"]:
		_check(village.place_prop(prop_id), "additional prop placed: " + prop_id)
		_check(village.move_prop(prop_id), "additional prop moves to side slot: " + prop_id)
		_check(village.move_prop(prop_id), "additional prop returns to base slot: " + prop_id)
	village.queue_free()
	await process_frame
	var restored := _village(path)
	_check(restored.placed_props.has("cushion") and not restored.recovered_props.has("cushion"),
		"final placement survives restart")
	restored.queue_free()
	await process_frame
	for suffix in ["", ".tmp", ".bak"]:
		DirAccess.remove_absolute(path + suffix)
	print("IDLE DECOR WORLD: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
