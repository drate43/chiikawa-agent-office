extends SceneTree

const Pool := preload("res://scripts/idle_game/idle_event_creature_pool.gd")
const Adapter := preload("res://scripts/idle_game/idle_world_event_adapter.gd")
const Context := preload("res://scripts/idle_game/idle_world_event_context.gd")
var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error("IDLE EVENT CREATURE POOL FAIL: " + message)


func _run() -> void:
	var host := Node2D.new()
	root.add_child(host)
	var pool := Pool.new()
	var path := "/private/tmp/idle-creature-pool-%d.png" % OS.get_process_id()
	var bad_path := path + ".bad.png"
	var image := Image.create(64, 16, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	_check(image.save_png(path) == OK, "synthetic image stays outside user assets")
	var file := FileAccess.open(bad_path, FileAccess.WRITE)
	file.store_string("not a PNG")
	file.close()
	var sheet := {"path": path, "columns": 4, "cell_size": 16, "fps": 4.0, "scale": 2.0, "foot_pivot": [8, 14]}
	var catalog := {"max_active": 1, "events": [
		{"id": "S", "creature": {"sheet": sheet}},
		{"id": "MISSING", "creature": {"sheet": {"path": path + ".missing", "columns": 4, "cell_size": 16, "fps": 4, "foot_pivot": [8, 14]}}},
		{"id": "BAD", "creature": {"sheet": {"path": bad_path, "columns": 4, "cell_size": 16, "fps": 4, "foot_pivot": [8, 14]}}}]}
	pool.configure(catalog, host)
	_check(pool.actor_facts().is_empty() and pool.resource_facts().is_empty(), "configuration does not spawn creatures or claim decoded files")
	_check(pool.prepare("MISSING", "creature", Vector2.ZERO).status == "unsupported", "missing original sheet cannot be prepared")
	_check(pool.prepare("BAD", "creature", Vector2.ZERO).status == "unsupported", "present but undecodable file cannot be prepared")
	_check(pool.prepare("unknown", "creature", Vector2.ZERO).reason == "no_catalog_creature", "no invented creature for events without original definition")
	_check(pool.prepare("S", "creature", Vector2(INF, 0)).status == "unsupported", "unknown placement cannot become a creature anchor")
	var state := pool.prepare("S", "creature", Vector2(82, 40))
	_check(state.status == "planned" and state.ready and not state.visible and not state.present, "prepare decodes resource but records only an offscreen plan")
	_check(host.get_child_count() == 0 and pool.actor_facts().is_empty(), "prepare never creates a hidden actor fact or screen node")
	_check(pool.resource_facts() == [{"path": path, "ready": true}], "ready prop resource is separate from actual creature existence")
	var binding := pool.planned_binding("creature")
	_check(binding.planned and not binding.present and not binding.visible and binding.position == Vector2(82, 40), "planning binding explicitly marks unspawned offscreen state")
	_check(pool.execution_binding("creature").execution_only and not pool.execution_binding("creature").present, "reserved execution binding never claims a planned node exists")
	_check(not Context.build([binding], {}).context.roles.has("creature"), "planned binding is not promoted by actual-context builder")
	_check(pool.prepare("S", "another", Vector2.ZERO).reason == "pool_capacity", "catalog active limit bounds leases")
	var node := pool.spawn("creature")
	_check(node != null and node.position == Vector2(82, 40) and not node.visible, "spawn creates the actual object hidden at the planned new-map anchor")
	_check(pool.spawn("creature") == node and host.get_child_count() == 1, "spawn is idempotent and creates no duplicate")
	_check(pool.adopt("creature", node, path).present, "reobserving the same pool-owned node does not transfer ownership")
	_check(pool.status("creature").status == "spawned_hidden" and pool.actor_facts().size() == 1 and not pool.actor_facts()[0].visible, "spawned hidden differs from planned and visible")
	_check(pool.execution_binding("creature").available and not pool.execution_binding("creature").visible, "active appear lease remains schedulable without claiming visible observation")
	_check(pool.planned_binding("creature").is_empty(), "real spawned object can no longer be replaced by a planning-only position")
	var sprite := node.get_child(0) as AnimatedSprite2D
	_check(sprite.sprite_frames.get_frame_count("default") == 4 and sprite.scale == Vector2(2, 2) and sprite.position == Vector2(0, -10), "pool preserves V1 frame count, scale and grounded foot pivot")
	node.show()
	node.modulate.a = 0.0
	_check(pool.label_obstacles().is_empty(), "invisible creatures leave room for labels")
	_check(not pool.status("creature").visible, "fully transparent appear frame is not claimed as visible")
	node.modulate.a = 0.5
	_check(pool.status("creature").visible and Context.build(pool.actor_facts(), {}).context.roles.has("creature"), "only actually revealed node becomes an observable creature role")
	var before := pool.label_obstacles()
	_check(before.size() == 1 and before[0].get_center().is_equal_approx(node.position + sprite.position), "labels avoid the rendered body, offset from the ground pivot")
	node.position = Vector2(150, 70)
	_check(pool.label_obstacles()[0].get_center().is_equal_approx(node.position + sprite.position), "label blocker follows the moving creature")
	_check(pool.actor_facts()[0].position == Vector2(150, 70), "role location follows actual current node rather than the original plan")
	host.hide()
	_check(not pool.actor_facts()[0].visible, "hidden parent removes actual visible status")
	host.show()
	node.hide()
	_check(pool.status("creature").status == "spawned_hidden", "vanish returns an actual node to hidden state")
	pool.release("creature")
	_check(host.get_child_count() == 0 and pool.status("creature").status == "released", "release frees only pool-owned creature")
	_check(pool.resource_facts().size() == 1, "release keeps decoded resource cache available for reuse")
	pool.prepare("S", "creature", Vector2.ZERO)
	node = pool.spawn("creature")
	node.free()
	_check(pool.status("creature").status == "lost" and pool.planned_binding("creature").is_empty() and pool.spawn("creature") == null, "external destruction cannot silently become a new planned spawn")
	_check(pool.execution_binding("creature").is_empty(), "lost actual node cannot remain an execution target")
	pool.release()
	# Current adapter integration: it owns appear/vanish; pool adopts the actual
	# created node for position/visibility facts and never creates a second one.
	pool.prepare("S", "creature", Vector2(32, 48))
	var adapter := Adapter.new()
	adapter.configure({}, null, Callable(), host)
	var event := {"event_id": "world-event:pool:1", "definition": {"creature": {"sheet": sheet}}}
	var appear := {"token": "world-event:pool:1:0", "do": "appear", "who": "creature", "actor_ids": ["creature"], "target_position": Vector2(32, 48), "seconds": 1.0}
	_check(adapter.submit([appear], event)[0].status == "started", "actual adapter starts appear from the same original sheet")
	node = host.get_node("IdleWorldEventProp")
	_check(pool.adopt("creature", node, path + ".wrong").status == "unsupported", "adoption checks actual sheet identity argument")
	state = pool.adopt("creature", node, path)
	_check(state.status == "spawned_hidden" and host.get_child_count() == 1, "adopting adapter object does not duplicate or claim premature visibility")
	adapter.tick(0.5)
	_check(pool.status("creature").visible and pool.actor_facts()[0].position == node.position, "appear frame and actual creature role share one object and position")
	_check(adapter.tick(0.5).get(appear.token) == "done", "appearance completion remains the adapter's real fade acknowledgment")
	var shake := {"token": "world-event:pool:1:2", "do": "shake", "who": "creature", "actor_ids": ["creature"], "seconds": 0.5}
	adapter.submit([shake], event)
	adapter.tick(0.1)
	_check(pool.status("creature").visible and pool.actor_facts()[0].available, "owned effect overlay stays an actual visible creature when base sprite is hidden")
	adapter.tick(0.4)
	var other_host := Node2D.new()
	root.add_child(other_host)
	other_host.add_child(Node2D.new())
	_check(pool.adopt("creature", other_host.get_child(0), path).reason == "actual_parent_mismatch", "adoption rejects a position in a different coordinate parent")
	other_host.free()
	var vanish := {"token": "world-event:pool:1:1", "do": "vanish", "who": "creature", "actor_ids": ["creature"], "seconds": 1.0}
	adapter.submit([vanish], event)
	adapter.tick(1.0)
	_check(not pool.status("creature").visible and not pool.actor_facts()[0].available, "vanished adapter object is not an available visible role")
	_check(pool.execution_binding("creature").available and not pool.execution_binding("creature").visible, "reserved hidden prop survives final scripted lines without becoming a visible creature")
	pool.release()
	_check(is_instance_valid(node), "releasing an adopted object never deletes another module's node")
	adapter.clear()
	_check(host.get_child_count() == 0, "adapter retains responsibility for freeing its own object")
	# Real source sheets are decoded, not edited or visually approved by this test.
	var original: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world_events.json"))
	pool.configure(original, host)
	var count := 0
	for definition in original.events:
		if not definition.has("creature"):
			continue
		state = pool.prepare(definition.id, "creature", Vector2(82, 0))
		_check(state.status == "planned", "actual original creature sheet decodes with its exact dimensions: " + definition.id)
		if state.status == "planned":
			_check(state.source_ref.ends_with("#" + definition.id) and not state.visible, "original source and planned state survive for " + definition.id)
			count += 1
		pool.release()
	_check(count == 8 and pool.resource_facts().size() == 6, "all eight original creature events use six actual cached source resources")
	pool.release()
	host.free()
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(bad_path)
	print("IDLE EVENT CREATURE POOL: %s (%d checks)" % ["PASS" if failures == 0 else "FAIL", checks])
	print("AGENT_RESULT=" + JSON.stringify({"status": "PASS" if failures == 0 else "FAIL", "checks": checks, "failures": failures}))
	quit(0 if failures == 0 else 1)
