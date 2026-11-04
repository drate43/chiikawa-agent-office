extends SceneTree

const LAYOUT := preload("res://world/village_layout.tres")
const EXPECTED := {
	"coding": "meadow", "researching": "forest_marron", "planning": "study",
	"testing": "exam", "debugging": "battle", "reviewing": "review",
	"waiting_approval": "central", "unknown": "rest", "idle": "rest",
	"completed": "central",
}


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var world: Node = main.get_node("World")
	world.live_bridge.set_process(false)
	if world.STATE_ZONES != EXPECTED or world.STATE_ZONES != LAYOUT.activity_zones:
		_fail("Runtime activity destinations differ from layout data")
		return
	for activity in world.STATE_ZONES:
		var zone: String = world.STATE_ZONES[activity]
		if not world.ZONES.has(zone) or not world.ZONE_INFO[zone].supportedActivities.has(activity):
			_fail("Layout activity has no matching work zone: " + activity)
			return
	world.STATE_ZONES["researching"] = "study"
	if LAYOUT.activity_zones["researching"] != "forest_marron":
		_fail("Runtime destination map modified the source layout")
		return
	print("ACTIVITY ZONE DATA PASS: destinations come from the layout and match supported zones")
	quit(0)


func _fail(message: String) -> void:
	push_error("ACTIVITY ZONE DATA FAIL: " + message)
	quit(1)
