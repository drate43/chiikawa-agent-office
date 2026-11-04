extends Node2D

signal cycle_completed(interaction_id: String)
signal action_marker(interaction_id: String, marker: String)
signal resource_available(interaction_id: String)

const ACTIONS := {
	"Weed": ["coding"],
	"GatheringBush": ["researching"],
	"ObservationPlant": ["researching"],
	"StudyBook": ["planning"],
	"ExamDesk": ["testing"],
	"StickerDesk": ["reviewing"],
	"TrainingMonster": ["debugging"],
	"RestSpot": ["idle", "waiting_approval", "unknown", "completed"],
}
const SOURCE_KIND := "game_reinterpretation"
const FORAGING_REGROW_SECONDS := 25.0
const WEED_REGROW_SECONDS := 18.0
const HUNTING_RESPAWN_SECONDS := 3.0
const STUDY_BOOK_TEXTURE := preload("res://assets/candidates/chiikawa_study_book_original_ref_v2/book_runtime.png")
const EXAM_DESK_TEXTURE := preload("res://assets/candidates/village_exam_desk_v1/exam_desk.png")
const STICKER_DESK_TEXTURE := preload("res://assets/candidates/village_sticker_workbench_20261030/sticker_workbench.png")
const TRAINING_TARGET_TEXTURE := preload("res://assets/candidates/village_training_target_20261030/training_target.png")
const WORK_WEED_TEXTURE := preload("res://assets/candidates/village_work_weed_20261030/work_weed.png")
const GATHERING_BUSH_TEXTURE := preload("res://assets/candidates/village_berry_bush_20261030/bush.png")
const GATHERING_EMPTY_BUSH_TEXTURE := preload("res://assets/candidates/village_berry_bush_20261030/empty.png")
# Ground-level berry bush (no trunk); its berry cluster covers the worker's reach at (-9, -18).
const GATHERING_BUSH_RECT := Rect2(-32, -38, 64, 38)
const REST_CUSHION_TEXTURE := preload("res://assets/candidates/village_rest_cushion_v1/cushion.png")

var interaction_id := ""
var kind := "Weed"
var supported_actions: Array = []
var facing_direction := "N"
var reservation_state := "available"
var animation_state := "idle"
var reserved_by := -1
var furniture_actor: Node2D
var show_when_available := false
# Reward-counter stands receive at the painted counter; a cushion there sat on the table.
var show_cushion := true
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
	furniture_actor = null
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
	var first_marker := "contact" if kind == "Weed" else "inspect" if kind == "ObservationPlant" else "prepare" if kind == "TrainingMonster" else "open_book" if kind == "StudyBook" else "exam_start" if kind == "ExamDesk" else "check_sheet" if kind == "StickerDesk" else "contact"
	var second_marker := "pull" if kind == "Weed" else "note" if kind == "ObservationPlant" else "attack" if kind == "TrainingMonster" else "page_turn" if kind == "StudyBook" else "writing" if kind == "ExamDesk" else "place_sticker" if kind == "StickerDesk" else "cycle"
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
	queue_redraw()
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


func has_embedded_furniture() -> bool:
	return kind in ["StudyBook", "ExamDesk", "StickerDesk"] and reserved_by != -1 and animation_state == "working" and is_instance_valid(furniture_actor) and furniture_actor.active_action_point == self and bool(furniture_actor.clips.furniture_animations.get(String(furniture_actor.sprite.animation), false))


func _draw() -> void:
	if hunting_target != null:
		return
	var active := reservation_state in ["reserved", "occupied"]
	var ink := Color("#594b3b")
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
				var weed_size := Vector2(34, 31) * growth
				var weed_position := Vector2(-weed_size.x * 0.5 + sway * growth * 0.5, 4 - weed_size.y - lifted) + visual_offset
				draw_texture_rect(WORK_WEED_TEXTURE, Rect2(weed_position, weed_size), false)
			elif regrow_seconds > 0.0:
				draw_circle(Vector2(0, 5) + visual_offset, 3.0, Color("#bda477"))
			if active:
				draw_circle(Vector2(0, 6) + visual_offset, 3.0, Color("#bda477"))
		"GatheringBush":
			var picked := active and motion_phase > 0.6
			var empty := reservation_state in ["depleted", "regrowing"] or picked
			var texture: Texture2D = GATHERING_EMPTY_BUSH_TEXTURE if empty else GATHERING_BUSH_TEXTURE
			draw_texture_rect(texture, Rect2(GATHERING_BUSH_RECT.position + Vector2(sway * 0.35, 0), GATHERING_BUSH_RECT.size), false)
			if not empty:
				draw_circle(Vector2(-9, -18), 3.0, Color("#75413a"))
				draw_circle(Vector2(-9, -18), 2.2, Color("#d85e58"))
				draw_circle(Vector2(-9.7, -18.8), 0.7, Color("#ffe8cc"))
		"ObservationPlant":
			# A low sample patch and field-note stone distinguish observing from berry picking.
			draw_colored_polygon(PackedVector2Array([Vector2(-32, 3), Vector2(-24, -1), Vector2(24, -1), Vector2(32, 3), Vector2(24, 7), Vector2(-24, 7)]), Color("#c0b48b"))
			for index in range(3):
				var root := Vector2(-12 + index * 12, 1)
				var tip := root + Vector2(sway * 0.16, -23 - index % 2 * 5)
				draw_line(root, tip, Color("#66845b"), 2.2)
				draw_colored_polygon(PackedVector2Array([tip + Vector2(0, 2), tip + Vector2(-8, -3), tip + Vector2(-3, -9), tip + Vector2(1, -5)]), Color("#80a276"))
				draw_colored_polygon(PackedVector2Array([tip + Vector2(1, 3), tip + Vector2(8, -2), tip + Vector2(5, -9), tip + Vector2(0, -5)]), Color("#9eb987"))
			draw_colored_polygon(PackedVector2Array([Vector2(-40, 5), Vector2(-34, 2), Vector2(-20, 2), Vector2(-14, 5), Vector2(-20, 8), Vector2(-34, 8)]), Color("#9a9681"))
			draw_rect(Rect2(-32, -3, 12, 9), Color("#faf1d5"))
			draw_rect(Rect2(-32, -3, 12, 9), ink, false, 0.8)
			if cycle_sequence > 0:
				draw_line(Vector2(-30, 0), Vector2(-24, 0), Color("#839d7b"), 0.8)
		"StudyBook":
			if not has_embedded_furniture():
				draw_texture_rect(STUDY_BOOK_TEXTURE, Rect2(-26, -13, 52, 27), false)
				if active:
					var page_edge: float = 8.0 * (1.0 - absf(2.0 * motion_phase - 1.0))
					draw_line(Vector2(0, -7), Vector2(page_edge, 4), ink, 1.0)
		"ExamDesk":
			if not has_embedded_furniture():
				draw_texture_rect(EXAM_DESK_TEXTURE, Rect2(-23, -12, 46, 21), false)
				draw_line(Vector2(8 + sway, -5), Vector2(10 + sway, 3), ink, 2.0)
		"StickerDesk":
			if not has_embedded_furniture():
				draw_texture_rect(STICKER_DESK_TEXTURE, Rect2(-36, -19, 72, 34), false)
				if active and animation_state == "working":
					# Move a loose sticker from the supply sheet to the label at contact.
					var sticker_center := Vector2(18, -9).lerp(Vector2(-13, -9), clampf(motion_phase * 1.5, 0.0, 1.0))
					sticker_center.y -= sin(motion_phase * PI) * 5.0
					draw_circle(sticker_center, 2.8, Color("#eeb779"))
		"TrainingMonster":
			var recoil := 7.0 if hunting_hit_remaining > 0.0 or (active and motion_phase > 0.75) else 0.0
			draw_texture_rect(TRAINING_TARGET_TEXTURE, Rect2(sway + recoil - 20, -35, 40, 48), false)
		"RestSpot":
			if show_cushion:
				draw_texture(REST_CUSHION_TEXTURE, Vector2(-24, -15))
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
	if kind in ["StudyBook", "ExamDesk", "StickerDesk"] and cycle_sequence > 0:
		# A small stack records in-world activity; it does not claim a real plan, test result, or review decision.
		var paper := Color("#fff8e9")
		var mark := Color("#8c9d83") if kind == "StudyBook" else Color("#9ba8b2") if kind == "ExamDesk" else Color("#e3a66f")
		for index in range(mini(cycle_sequence, 3)):
			var offset := Vector2(24 + index * 4, 4 - index * 3)
			draw_rect(Rect2(offset, Vector2(15, 12)), paper)
			draw_rect(Rect2(offset, Vector2(15, 12)), ink, false, 1.0)
			draw_line(offset + Vector2(3, 4), offset + Vector2(11, 4), mark, 1.2)
			draw_line(offset + Vector2(3, 7), offset + Vector2(9, 7), mark, 1.2)
	if active and visual_offset == Vector2.ZERO:
		draw_arc(Vector2.ZERO, 28.0, 0.0, TAU, 24, Color("#f8efca", 0.6), 2.0)
