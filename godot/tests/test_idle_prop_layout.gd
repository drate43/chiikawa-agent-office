extends SceneTree

const Layout := preload("res://scripts/idle_game/idle_prop_layout.gd")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE PROP LAYOUT FAIL: " + message)


func _run() -> void:
	var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/village.json"))
	var original := content.duplicate(true)
	var graph := AStar2D.new()
	graph.add_point(1, Vector2(0, 0))
	graph.add_point(2, Vector2(100, 0))
	graph.connect_points(1, 2)
	var slots := Layout.default_slots(content)
	slots["safe"] = {"goal": [150, 150], "anchor": [150, 150], "approaches": [1, 2]}
	slots["lane"] = {"goal": [50, 0], "anchor": [50, 0], "approaches": [1, 2]}
	slots["single"] = {"goal": [300, 150], "anchor": [300, 150], "approaches": [1]}
	var placed := {"cushion": true, "snack_basket": true, "tidy_basket": true}
	var legacy := Layout.apply_layout(content, slots, {})
	_check(legacy.content.activities.cushion.goal == content.activities.cushion.goal and legacy.anchors.cushion == content.activities.cushion.prop_anchor, "legacy saves retain original goal and drawing")
	var result := Layout.plan_move(content, graph, slots, {}, placed, [], "snack_basket", "safe", [])
	_check(result.ok and result.placements.snack_basket == "safe", "free placement is allowed")
	var applied := Layout.apply_layout(content, slots, result.placements)
	_check(applied.content.activities.snack_basket.goal == [150, 150] and applied.content.activities.snack_basket.approaches == [1, 2] and applied.anchors.snack_basket == [150, 150], "destination and visual move together")
	_check(not Layout.plan_move(content, graph, slots, {}, placed, [], "snack_basket", "lane", []).ok, "road intersection rejected")
	_check(not Layout.plan_move(content, graph, slots, {}, placed, [], "snack_basket", "single", []).ok, "paired activity needs two approach nodes")
	_check(not Layout.plan_move(content, graph, slots, {}, placed, [], "snack_basket", "safe", [Rect2(130, 130, 50, 50)]).ok, "protected work area rejected")
	_check(Layout.plan_move(content, graph, slots, {}, placed, ["snack_basket"], "snack_basket", "safe", []).reason == "busy", "active prop is not moved")
	graph.add_point(3, Vector2(200, 0))
	graph.connect_points(2, 3)
	slots["cushion_bay"] = {"goal": [100, 0], "anchor": [100, -70], "approaches": [2]}
	_check(not Layout.plan_move(content, graph, slots, {}, placed, [], "cushion", "cushion_bay", []).ok,
		"a clear cushion footprint cannot turn a through junction into seating")
	slots.cushion_bay.approaches = [3]
	_check(not Layout.plan_move(content, graph, slots, {}, placed, [], "cushion", "cushion_bay", []).ok,
		"seating must use the declared stop")
	slots.cushion_bay.goal = [200, 0]
	_check(Layout.plan_move(content, graph, slots, {}, placed, [], "cushion", "cushion_bay", []).ok,
		"a clear cushion with a matching dead-end stop is usable")
	_check(content == original, "content and original choices are unchanged")
	if failures == 0:
		print("IDLE PROP LAYOUT PASS")
	quit(1 if failures else 0)
