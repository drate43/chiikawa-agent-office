extends Node2D

signal cycle_completed(interaction_id: String)
signal action_marker(interaction_id: String, marker: String)
signal resource_available(interaction_id: String)

const ACTIONS := {
	"Weed": ["coding"],
	"GatheringBush": ["researching"],
	"StudyBook": ["planning", "reviewing"],
	"ExamDesk": ["testing"],
	"TrainingMonster": ["debugging"],
	"RestSpot": ["idle", "waiting_approval", "unknown", "completed"],
}
const SOURCE_KIND := "game_reinterpretation"
const FORAGING_REGROW_SECONDS := 25.0
const WEED_REGROW_SECONDS := 18.0
const HUNTING_RESPAWN_SECONDS := 3.0

var interaction_id := ""
var kind := "Weed"
var supported_actions: Array = []
var facing_direction := "N"
var reservation_state := "available"
var animation_state := "idle"
var reserved_by := -1
var show_when_available := false
var action_position := Vector2.ZERO
var visual_offset := Vector2.ZERO
var motion_phase := 0.0:
	set(value):
		motion_phase = value
		queue_redraw()
var work_tween: Tween
var food_visible := false
var regrow_seconds := 0.0
var regrow_remaining := 0.0
var cycle_sequence := 0
# Two independently reserved positions share only this existing monster lifecycle.
var hunting_target: Node2D
var hunting_points: Array = []
var hunting_finished := false
var hunting_hits: Dictionary = {}
var hunting_hit_remaining := 0.0


func record_hunting_attack(owner: int, sequence: int) -> bool:
	var target = hunting_target if hunting_target != null else self
	if sequence != target.cycle_sequence or target.reservation_state != "occupied":
		return false
	var event := str(owner) + ":" + str(sequence)
	if target.hunting_hits.has(event):
		return false
	for point in target.hunting_points:
		if point.reserved_by == owner and point.animation_state == "working":
			target.hunting_hits[event] = true
			target.hunting_hit_remaining = 0.3
			target.queue_redraw()
			return true
	return false


func _emit_work_marker(marker: String) -> void:
	action_marker.emit(interaction_id, marker)
	if marker == "attack" and not hunting_points.is_empty():
		record_hunting_attack(reserved_by, cycle_sequence)


func configure(new_kind: String, new_id: String, stand_at: Vector2) -> void:
	kind = new_kind
	interaction_id = new_id
	supported_actions = ACTIONS.get(kind, []).duplicate()
	action_position = stand_at
	name = new_id
	queue_redraw()


func reserve(agent_index: int, activity: String) -> bool:
	if hunting_target != null and hunting_target.reservation_state in ["depleted", "regrowing"]:
		return false
	if regrow_seconds > 0.0 and reservation_state != "available" and not (not hunting_points.is_empty() and reservation_state == "occupied"):
		return false
	if reserved_by != -1 and reserved_by != agent_index:
		return false
	if not supported_actions.has(activity):
		return false
	reserved_by = agent_index
	hunting_finished = false
	if hunting_target != null:
		hunting_target.reservation_state = "occupied"
	reservation_state = "occupied" if regrow_seconds > 0.0 else "reserved"
	visible = true
	queue_redraw()
	return true


func release(agent_index: int) -> void:
	if reserved_by != agent_index:
		return
	stop_work()
	reserved_by = -1
	if regrow_seconds <= 0.0 or reservation_state == "occupied":
		reservation_state = "available"
	if not hunting_points.is_empty():
		var target = hunting_target if hunting_target != null else self
		if target.reservation_state not in ["depleted", "regrowing"]:
			target.reservation_state = "available"
			for point in hunting_points:
				if point.reserved_by != -1:
					target.reservation_state = "occupied"
	visual_offset = Vector2.ZERO
	z_index = 0
	visible = show_when_available and not (kind == "TrainingMonster" and reservation_state in ["depleted", "regrowing"])
	queue_redraw()
	if not hunting_points.is_empty():
		for point in hunting_points:
			if point.reserved_by != -1 and point.hunting_finished and point.reservation_state == "occupied":
				point._complete_cycle()
				break
	if regrow_seconds > 0.0 and reservation_state == "available":
		resource_available.emit(interaction_id)


func _process(delta: float) -> void:
	if hunting_hit_remaining > 0.0:
		hunting_hit_remaining = maxf(0.0, hunting_hit_remaining - delta)
		queue_redraw()
	if hunting_target != null:
		return
	if regrow_seconds <= 0.0 or reservation_state not in ["depleted", "regrowing"]:
		return
	if reservation_state == "depleted":
		reservation_state = "regrowing"
	regrow_remaining = maxf(0.0, regrow_remaining - delta)
	if regrow_remaining == 0.0:
		reservation_state = "available"
		hunting_hits.clear()
		for point in hunting_points:
			point.reservation_state = "available"
		visible = show_when_available
		resource_available.emit(interaction_id)
	queue_redraw()


func deplete() -> void:
	if regrow_seconds <= 0.0 or reservation_state != "occupied":
		return
	stop_work()
	reservation_state = "depleted"
	regrow_remaining = regrow_seconds
	if kind == "TrainingMonster":
		visible = false
	queue_redraw()


func start_work(agent_index: int, speed: float = 1.0, eating: bool = false) -> void:
	if reserved_by != agent_index or (regrow_seconds > 0.0 and reservation_state != "occupied"):
		return
	hunting_finished = false
	# An earlier arrival waits at its position, then replays the existing attack
	# alongside the arriving partner. Its already accepted event cannot hit twice.
	for point in hunting_points:
		if point != self and point.hunting_finished and point.animation_state == "working":
			point.start_work(point.reserved_by, speed)
	stop_work()
	animation_state = "working"
	food_visible = kind == "RestSpot" and eating and not interaction_id.begins_with("central_")
	work_tween = create_tween().set_loops().set_speed_scale(speed)
	var first_marker := "contact" if kind == "Weed" else "prepare" if kind == "TrainingMonster" else "open_book" if kind == "StudyBook" else "exam_start" if kind == "ExamDesk" else "contact"
	var second_marker := "pull" if kind == "Weed" else "attack" if kind == "TrainingMonster" else "page_turn" if kind == "StudyBook" else "writing" if kind == "ExamDesk" else "cycle"
	work_tween.tween_callback(func() -> void: _emit_work_marker(first_marker))
	work_tween.tween_property(self, "motion_phase", 0.32, 0.25).set_trans(Tween.TRANS_SINE)
	if kind != "Weed":
		work_tween.tween_callback(func() -> void: _emit_work_marker(second_marker))
	work_tween.tween_property(self, "motion_phase", 1.0, 0.55).set_trans(Tween.TRANS_SINE)
	if kind == "Weed":
		work_tween.tween_callback(func() -> void: _emit_work_marker(second_marker))
	# Hunting keeps the existing react marker and recoil before leaving the scene.
	var hunting_cycle := kind == "TrainingMonster" and regrow_seconds > 0.0
	if not hunting_cycle:
		work_tween.tween_callback(_complete_cycle)
	if kind in ["TrainingMonster", "StudyBook", "ExamDesk"]:
		var end_marker := "react" if kind == "TrainingMonster" else "think" if kind == "StudyBook" else "waiting"
		work_tween.tween_callback(func() -> void: _emit_work_marker(end_marker))
	work_tween.tween_property(self, "motion_phase", 0.0, 0.45).set_trans(Tween.TRANS_SINE)
	if hunting_cycle:
		work_tween.tween_callback(_complete_cycle)
	queue_redraw()


func _complete_cycle() -> void:
	if not hunting_points.is_empty():
		hunting_finished = true
		if work_tween != null:
			work_tween.pause()
		var target = hunting_target if hunting_target != null else self
		for point in hunting_points:
			if point.reserved_by != -1 and not point.hunting_finished:
				return
		# Mark every slot before emitting: callbacks may release and route actors.
		for point in hunting_points:
			point.stop_work()
			point.reservation_state = "depleted"
			point.cycle_sequence += 1
			target.regrow_remaining = target.regrow_seconds
			target.visible = false
		for point in hunting_points:
			point.cycle_completed.emit(point.interaction_id)
		return
	cycle_sequence += 1
	# Cycles are game choreography, never evidence of tool or Worker success.
	food_visible = false
	if regrow_seconds > 0.0:
		deplete()
	cycle_completed.emit(interaction_id)


func start_reward_pickup(agent_index: int) -> void:
	if kind != "RestSpot" or not interaction_id.begins_with("central_") or reserved_by != agent_index:
		return
	stop_work()
	animation_state = "reward_pickup"
	work_tween = create_tween()
	work_tween.tween_property(self, "motion_phase", 1.0, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	work_tween.tween_callback(func() -> void:
		animation_state = "reward_picked"
		queue_redraw()
	)
	queue_redraw()


func stop_work() -> void:
	if work_tween != null:
		work_tween.kill()
	work_tween = null
	animation_state = "idle"
	food_visible = false
	motion_phase = 0.0


func _draw() -> void:
	if hunting_target != null:
		return
	var active := reservation_state in ["reserved", "occupied"]
	var ink := Color("#594b3b")
	var green := Color("#43884a")
	var sway := sin(motion_phase * TAU * 1.5) * 5.0
	match kind:
		"Weed":
			var growth := 1.0
			if regrow_seconds > 0.0 and reservation_state == "depleted":
				growth = 0.0
			elif regrow_seconds > 0.0 and reservation_state == "regrowing":
				growth = 1.0 - regrow_remaining / regrow_seconds
			var lifted := motion_phase * 13.0 if active else 0.0
			if growth > 0.01:
				draw_line(Vector2(0, 4 - lifted) + visual_offset, Vector2(sway * growth, 4 - 23 * growth - lifted) + visual_offset, green, 3.0)
				draw_line(Vector2(0, 4 - 9 * growth - lifted) + visual_offset, Vector2((-8 + sway) * growth, 4 - 19 * growth - lifted) + visual_offset, green, 2.5)
				draw_line(Vector2(0, 4 - 10 * growth - lifted) + visual_offset, Vector2((8 + sway) * growth, 4 - 20 * growth - lifted) + visual_offset, green, 2.5)
			elif regrow_seconds > 0.0:
				draw_circle(Vector2(0, 5) + visual_offset, 3.0, Color("#bda477"))
			if active:
				draw_circle(Vector2(0, 6) + visual_offset, 3.0, Color("#bda477"))
		"GatheringBush":
			var growth := 1.0
			if regrow_seconds > 0.0 and reservation_state == "depleted":
				growth = 0.15
			elif regrow_seconds > 0.0 and reservation_state == "regrowing":
				growth = 0.15 + 0.85 * (1.0 - regrow_remaining / regrow_seconds)
			draw_circle(Vector2(sway * 0.5, -12), 21.0 * growth, Color("#609e5e"))
			draw_circle(Vector2(-8 + sway, -19), 14.0 * growth, Color("#79b36b"))
			if active and motion_phase > 0.6:
				draw_circle(Vector2(15, -18 - motion_phase * 9.0), 4.0, Color("#e3bf77"))
		"StudyBook":
			draw_rect(Rect2(-19, -8, 38, 17), Color("#a77752"))
			draw_colored_polygon(PackedVector2Array([Vector2(-16, -9), Vector2(0, -7), Vector2(0, 6), Vector2(-16, 4)]), Color("#f6eac6"))
			draw_colored_polygon(PackedVector2Array([Vector2(0, -7), Vector2(16, -9), Vector2(16, 4), Vector2(0, 6)]), Color("#fff1d5"))
			if active:
				var page_edge: float = 8.0 * (1.0 - absf(2.0 * motion_phase - 1.0))
				draw_line(Vector2(0, -7), Vector2(page_edge, 4), ink, 1.0)
		"ExamDesk":
			draw_rect(Rect2(-23, -12, 46, 27), Color("#9c8b70"))
			draw_rect(Rect2(-16, -10, 32, 20), Color("#f3ecd8"))
			draw_line(Vector2(8 + sway, -5), Vector2(10 + sway, 3), ink, 2.0)
		"TrainingMonster":
			var recoil := 7.0 if hunting_hit_remaining > 0.0 or (active and motion_phase > 0.75) else 0.0
			draw_circle(Vector2(sway + recoil, -8), 21.0, Color("#c78774"))
			draw_circle(Vector2(-6 + sway + recoil, -12), 2.0, ink)
			draw_circle(Vector2(6 + sway + recoil, -12), 2.0, ink)
			draw_arc(Vector2(sway + recoil, -3), 6.0, 0.0, PI, 9, ink, 2.0)
		"RestSpot":
			draw_circle(Vector2.ZERO, 23.0, Color("#c5a878"))
			draw_circle(Vector2.ZERO, 17.0, Color("#e5ce9b"))
			if active and food_visible and animation_state == "working":
				var bite := sin(motion_phase * TAU) * 3.0
				var food_position := Vector2(62, 10 - bite)
				draw_circle(food_position, 9.0, Color("#fff4da"))
				draw_arc(food_position, 10.0, 0.0, PI, 12, Color("#b88852"), 1.5)
				draw_circle(food_position + Vector2(2, -2), 1.5, Color("#eaa57f"))
			if animation_state == "reward_pickup":
				var reward_position := Vector2(0, -33 - motion_phase * 29.0)
				var reward_color := Color("#f8cc73", 1.0 - motion_phase)
				var outline_color := Color("#8d6038", 1.0 - motion_phase)
				var bag := PackedVector2Array([
					reward_position + Vector2(-4, -9), reward_position + Vector2(4, -9),
					reward_position + Vector2(11, -1), reward_position + Vector2(10, 10),
					reward_position + Vector2(6, 14), reward_position + Vector2(-6, 14),
					reward_position + Vector2(-10, 10), reward_position + Vector2(-11, -1),
				])
				draw_colored_polygon(bag, reward_color)
				draw_polyline(bag + PackedVector2Array([bag[0]]), outline_color, 1.5)
				draw_line(reward_position + Vector2(-5, -8), reward_position + Vector2(5, -8), outline_color, 2.0)
				draw_circle(reward_position + Vector2.ZERO, 3.0, Color(1.0, 0.95, 0.74, 1.0 - motion_phase))
			elif active and animation_state == "working":
				draw_circle(Vector2(0, -13 - motion_phase * 4.0), 3.0, Color("#fff7df", 0.6))
	if active and visual_offset == Vector2.ZERO:
		draw_arc(Vector2.ZERO, 28.0, 0.0, TAU, 24, Color("#f8efca", 0.6), 2.0)
