extends Node2D

# A closed takeaway can follows a walking paw. The Blender sip owns the open
# can, fingers and mouth together once Kurimanju is stationary.
const Catalog := preload("res://scripts/idle_game/idle_resident_habit_catalog.gd")
const Rules := preload("res://scripts/rules/idle_resident_habit_rules.gd")
const EngineRules := preload("res://scripts/idle_game/idle_character_engine.gd")
const OUTINGS := ["meadow_rest", "southeast_rest", "river_lookout", "east_walk", "event_walk"]
const BITES := ["nibble", "shiitake"]
const INK := Color("#42282a")
const COAT := Color("#fbe7c4")
# Palm contact in the eight cells of the 128px walk. Side views expose
# the near paw. Rear views show only the can extending past the silhouette.
const PAW_X := {
	"S": [34,34,34,34,34,34,34,34],
	"SW": [87,86,84,81,80,81,84,86],
	"W": [68,66,63,59,56,58,62,66],
	"NW": [45,44,42,40,38,40,42,44],
	"N": [94,94,94,94,94,94,94,94],
	"NE": [90,88,86,84,82,84,86,88],
	"E": [72,70,66,62,59,61,65,69],
	"SE": [48,47,44,41,39,41,44,47],
}

var hand := false
var silver := false


static func carry_plan(world: Node, ready: float, last: Dictionary) -> Dictionary:
	if world.game_seconds < ready or world.work_only_mode:
		return {}
	var index: int = world.resident_states.find_custom(func(state): return state.id == "kurimanju")
	if index < 0:
		return {}
	var state: Dictionary = world.resident_states[index]
	var actor: Node2D = world.resident_nodes[index]
	if state.phase not in ["travel", "act"] or state.action not in OUTINGS or state.has("armor_request_id") \
			or actor.carrying_material or not actor.sprite.is_visible_in_tree() \
			or actor.sprite.self_modulate.a <= 0 or actor.character_id != state.id \
			or world.character_engine.owner(world, index) != EngineRules.Owner.ROUTINE \
			or not world.character_engine.permits_event(world, index):
		return {}
	if state.phase == "travel" and actor.current_action != "walk":
		return {}
	if state.phase == "act" and not Rules.at_activity(state, actor.current_action, EngineRules.foot_position(actor),
			world.content.activities, world.path_graph, world.EXPLORATION_AREAS):
		return {}
	# Predict only the next stop's visual choice. Do not start the habit,
	# use a cooldown, or reserve the outing before he reaches the actual bay.
	var visit := {"id": state.id, "phase": "act", "action": state.action,
		"remaining": world.content.activities[state.action].duration}
	var options := Rules.choices(state if state.phase == "act" else visit, world.game_seconds, ready, false,
		last.get("kurimanju/" + state.action, ""), last.get("kurimanju", ""))
	if options.is_empty() or (options[0].key not in BITES and options[0].key not in ["sausage_sip", "stump_snack"]):
		return {}
	return {"parent": actor.sprite if state.phase == "travel" else actor, "silver": options[0].key == "stump_snack"}


static func with_sip(bite: Dictionary, remaining: float) -> Dictionary:
	var cup: Dictionary = Catalog.HABITS.kurimanju
	if remaining < Rules.duration(bite) + Rules.duration(cup) + Rules.FINISH_MARGIN:
		return {}
	var combination := bite.duplicate(true)
	combination.sip_at = combination.beats.size()
	combination.beats.append_array(cup.beats)
	return combination


func attach(view: Node2D) -> void:
	name = "KurimanjuCarry"
	view.add_child(self)
	if view is AnimatedSprite2D:
		hand = true
		view.frame_changed.connect(queue_redraw)
		view.animation_changed.connect(queue_redraw)


func _draw() -> void:
	if hand:
		var view := get_parent() as AnimatedSprite2D
		if not view.animation.begins_with("walk_"):
			return
		var direction := String(view.animation).trim_prefix("walk_")
		var step := view.frame % 8
		var palm := Vector2(PAW_X[direction][step], 90 if direction.length() == 1 else 89)
		var side := 1.0 if direction in ["E", "SE"] else -1.0
		var offset := Vector2(6.0 * side, -2.0)
		if direction in ["S","N","NW","NE"]:
			offset.x = -5.0 if palm.x < 64 else 5.0
		draw_set_transform(palm + offset - Vector2(64,64))
		_draw_can()
		# Keep the shoulder edge open and curl the same paw over the label.
		var reach := 5.2 if direction in ["W", "E", "NW", "NE"] else 3.6
		draw_set_transform(palm - Vector2(64,64), 0, Vector2(signf(offset.x), 1))
		var outline := PackedVector2Array([Vector2(-reach, -4.5), Vector2(0.8, -3.6),
			Vector2(2.9,-2.9), Vector2(4,-1.5), Vector2(4.1,0), Vector2(3.6,1.7),
			Vector2(2.4,3), Vector2(0.9,3.7), Vector2(-1.1,3.8), Vector2(-reach,2.5)])
		draw_colored_polygon(outline, COAT)
		draw_polyline(outline, INK, 1.2, true)
	else:
		draw_set_transform(Vector2(-36, 0), 0, Vector2(1, 0.22))
		draw_circle(Vector2.ZERO, 10.5, Color("#76564544"), true, -1.0, true)
		draw_set_transform(Vector2(-36, -9))
		_draw_can()


func _draw_can() -> void:
	var shell := PackedVector2Array([Vector2(-6,-8), Vector2(6,-8), Vector2(7,-6),
		Vector2(7,6), Vector2(5.8,8), Vector2(-5.8,8), Vector2(-7,6), Vector2(-7,-6)])
	draw_colored_polygon(shell, Color("#dadde3") if silver else Color("#ff9865"))
	if silver:
		draw_rect(Rect2(-7, 3.1, 14, 1.1), Color("#afb6c2"))
	else:
		draw_rect(Rect2(-7, 2, 14, 1.1), Color("#ffd568"))
		draw_rect(Rect2(-7, 3.1, 14, 1.1), Color("#fff7dd"))
	draw_line(Vector2(-4,-4), Vector2(-4,-1), Color("#fff7dd"), 1.4, true)
	draw_rect(Rect2(-6, -8, 12, 1.7), Color("#e0dbd6"))
	shell.append(shell[0])
	draw_polyline(shell, INK, 1.25, true)
	draw_line(Vector2(-6.5,-6.2), Vector2(6.5,-6.2), INK, 0.9, true)
