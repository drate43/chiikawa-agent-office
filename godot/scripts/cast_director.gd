extends Node

# Character creation (cast, labels, badges, behavior controller) and activity assignment: state -> zone ->
# reserved action point -> route. The per-actor arrays (agents, controllers, actor_keys, agent_labels,
# agent_badges, social_effects) stay on the world because most modules share them.
const AGENT_SCENE := preload("res://scenes/mock_agent.tscn")
const FrameGeometry := preload("res://scripts/frame_geometry.gd")
const BEHAVIOR_CONTROLLER := preload("res://scripts/behavior_controller.gd")
const BehaviorStyles := preload("res://scripts/behavior_styles.gd")
const AssignmentRules := preload("res://scripts/rules/assignment_rules.gd")
# Greeting bubble per character; quiet or cry-only characters get their canon sound (docs/CANON_LINES_CHECK_2026-11-02.md).
const REWARD_GREET_LINES := {"usagi": "야하!", "chiikawa": "와아…", "kurimanju": "!"}
const REWARD_GREET_DEFAULT := "반가워!"
const TURN_DONE_LINES := {"chiikawa": "후—", "hachiware": "다 했다!", "usagi": "야하!", "momonga": "흥!", "kurimanju": "하아…", "rakko": "좋아.", "shisa": "해냈어요!", "kani": "!"}
const TAP_REACT_LINES := {"chiikawa": "와아…", "hachiware": "헤헤…", "usagi": "야하!", "momonga": "봐봐!", "kurimanju": "하아…", "rakko": "흠.", "shisa": "네!", "kani": "!"}
const RewardGreetingRules := preload("res://scripts/rules/reward_greeting_rules.gd")
const CODEX_PET_PACK := "res://assets/candidates/codex_minipet_pack"
const USAGI_SIDE_SCALE_PACK := "res://assets/candidates/usagi_codex_side_scale_v1"
const MOMONGA_GROUND_WALK_PACK := "res://assets/candidates/momonga_ground_walk_context_v1"
const WALK_DIRECTION_SCALE_PATH := "res://data/walk_direction_scale.json"
const MANAGER_VISIT_ACTIVITIES := ["coding", "researching", "planning", "reviewing", "testing", "debugging"]
const FIXED_PROTAGONIST_COUNT := 3
const WALK_ANIMATIONS := ["walk_N", "walk_NE", "walk_E", "walk_SE", "walk_S", "walk_SW", "walk_W", "walk_NW"]
# Home rest spacing (px) and overflow offsets from a door spot when every door is taken (checked reachable in tests/test_live_display_polish.gd).
const HOME_SPACING := 40.0
const HOME_OVERFLOW := [Vector2(48, 0), Vector2(0, -56)]
const IDLE_ANIMATIONS := ["idle_N", "idle_NE", "idle_E", "idle_SE", "idle_S", "idle_SW", "idle_W", "idle_NW"]
var world
var requested_manager_visits := {}
var active_manager_visits := {}
var waiting_roam := {}
# agent index -> rest spot last handed out by walk_home (only counts while the actor is going to or at it).
var home_spots := {}
var roam_random := RandomNumberGenerator.new()
var codex_pet_manifest := {}
# One companion welcoming a reward at a time: {index, recipient, kind, phase, meet_at, remaining, timeout}.
var reward_greeting := {}
var reward_greeting_last_s := -INF
var reward_greeting_random := RandomNumberGenerator.new()


func _ready() -> void:
	roam_random.randomize()
	reward_greeting_random.randomize()


func _process(delta: float) -> void:
	_tick_reward_greeting(delta)
	for index_value in waiting_roam.keys():
		var index: int = index_value
		if index < 0 or index >= world.agents.size() or (not _is_fixed_protagonist(index) and not world.live_sessions.values().has(index) and not world.orca_slots.values().has(index)):
			stop_waiting_roam(index)
			continue
		var state: Dictionary = waiting_roam[index]
		var actor: CharacterBody2D = world.agents[index]
		if state.moving and actor.route.is_empty():
			state.moving = false
			# Free Live visitors pause briefly at the rest clearing; assigned rest/sleep
			# never enters waiting_roam and keeps its controller-owned timing.
			var short_rest: bool = world.live_mode == 0 and state.get("clearing", false) and not actor.sleeping and world.ZONE_INFO.rest.bounds.has_point(actor.position)
			# Idle art is a single frame, so a Live visitor standing 12-22 s read as frozen; other Live clearings stop 6-10 s.
			var live_clearing: bool = world.live_mode == 0 and state.get("clearing", false)
			state.pause = roam_random.randf_range(4.0, 7.0) if short_rest else roam_random.randf_range(6.0, 10.0) if live_clearing else roam_random.randf_range(12.0, 22.0) if state.get("clearing", false) else roam_random.randf_range(1.5, 4.0)
		elif not state.moving:
			state.pause = maxf(0.0, float(state.pause) - delta)
			if state.pause <= 0.0:
				state.moving = _route_waiting_actor(index)
				if not state.moving:
					state.pause = 2.0
		waiting_roam[index] = state


func start_waiting_roam(index: int) -> void:
	if reward_greeting.get("index", -1) == index:
		return
	if world.world_events != null and index >= 0 and index < world.agents.size() and world.world_events.has_actor(world.agents[index]):
		return
	if index < 0 or index >= world.agents.size() or (not _is_fixed_protagonist(index) and not world.live_sessions.values().has(index) and not world.orca_slots.values().has(index)):
		return
	var key: String = world.actor_keys[index]
	if waiting_roam.has(index) or world.riverside.owns(key) or world.district_rest.owns(key):
		return
	if world.live_mode == 0:
		world.agents[index].controlled = false
	world.controllers[index].clear_assignment()
	world.controllers[index].agent_activity = "idle"
	world.controllers[index].zone_name = "hamlet"
	world.agents[index].task_state = "idle"
	waiting_roam[index] = {"moving": false, "pause": 0.0}
	waiting_roam[index].moving = _route_waiting_actor(index)


func stop_waiting_roam(index: int) -> void:
	if not waiting_roam.has(index):
		return
	waiting_roam.erase(index)
	if index < 0 or index >= world.agents.size():
		return
	var actor: CharacterBody2D = world.agents[index]
	actor.route.clear()
	actor.route_index = 0
	actor.social_destination = Vector2.INF
	actor.velocity = Vector2.ZERO


func _route_waiting_actor(index: int) -> bool:
	var actor: CharacterBody2D = world.agents[index]
	var origin_id: int = world.path_graph.get_closest_point(actor.global_position)
	var map: RID = world.navigation_region.get_navigation_map()
	var destinations: Array[int] = []
	for zone_name in ["hamlet", "east_trail", "riverside", "rest"]:
		var bounds: Rect2 = world.ZONE_INFO[zone_name]["bounds"].grow(-24.0)
		for point_id in world.path_graph.get_point_ids():
			var point: Vector2 = world.path_graph.get_point_position(point_id)
			# A lane point inside a booth's counter is off the mesh: the walker flipped left/right every
			# frame for ~15 s before giving up (docs/AMBIENT_MOTION_AUDIT_2026-10-31.md, 2차 수정).
			if bounds.has_point(point) and point.distance_to(actor.global_position) > 72.0 and not (world.ambient_villagers != null and world.ambient_villagers.in_booth(point, 20.0)) and NavigationServer2D.map_get_closest_point(map, point).distance_to(point) <= 8.0:
				destinations.append(point_id)
	# The lanes now run outside these district bounds, so an empty lane list must not cost a 2 s retry.
	if destinations.is_empty() or roam_random.randf() < 0.65:
		var clearings := PackedVector2Array()
		for zone in ["hamlet", "east_trail", "riverside", "rest"]:
			for point: Vector2 in world.ZONE_INFO[zone].get("leisurePoints", []):
				if _roam_clearing_available(point, index):
					clearings.append(point)
		if not clearings.is_empty():
			var destination: Vector2 = clearings[roam_random.randi_range(0, clearings.size() - 1)]
			var route: PackedVector2Array = world.path_graph.get_point_path(origin_id, world.path_graph.get_closest_point(destination))
			route.append(destination)
			waiting_roam[index]["clearing"] = true
			actor.assign_task("idle", route)
			return true
	waiting_roam[index]["clearing"] = false
	if destinations.is_empty():
		return false
	for _attempt in range(mini(8, destinations.size())):
		var target_id: int = destinations[roam_random.randi_range(0, destinations.size() - 1)]
		var destination: Vector2 = world.path_graph.get_point_position(target_id)
		var route: PackedVector2Array = world.path_graph.get_point_path(origin_id, target_id)
		if route.is_empty():
			continue
		var occupied := false
		for other_index in range(world.agents.size()):
			if other_index != index and world.agents[other_index].visible and world.agents[other_index].position.distance_to(destination) < 80.0:
				occupied = true
				break
		if occupied:
			continue
		actor.assign_task("idle", route)
		return true
	return false


func _roam_clearing_available(point: Vector2, index: int) -> bool:
	if world.agents[index].position.distance_to(point) <= 96.0:
		return false
	var map: RID = world.navigation_region.get_navigation_map()
	if NavigationServer2D.map_get_iteration_id(map) == 0 or NavigationServer2D.map_get_closest_point(map, point).distance_to(point) > 8.0:
		return false
	if world.ambient_villagers != null and world.ambient_villagers.in_booth(point, 20.0): # same booth-wall margin as background residents
		return false
	for info in world.ZONE_INFO.values():
		for position: Vector2 in info.get("interactionPositions", []):
			if position.distance_to(point) < 68.0: return false
		for entry: Vector2 in info.get("entryPoints", []):
			if entry.distance_to(point) < 68.0: return false
	for staff in world.LAYOUT.staff:
		if staff.position.distance_to(point) < 96.0: return false
	for path in world.paths:
		for segment in range(path.size() - 1):
			if Geometry2D.get_closest_point_to_segment(point, path[segment], path[segment + 1]).distance_to(point) < 38.0: return false
	for other in world.agents:
		if other != world.agents[index] and other.visible and other.position.distance_to(point) < 96.0: return false
	return true


func setup_agents() -> void:
	for index in range(world.CHARACTER_CAST.size()):
		spawn_agent(index)
		apply_codex_pet_walk_art(index)
		set_actor_presence(index, world.live_mode == 1 or _is_fixed_protagonist(index))
		if world.live_mode == 0 and _is_fixed_protagonist(index):
			start_waiting_roam(index)


func set_actor_presence(index: int, present: bool) -> void:
	if index < 0 or index >= world.agents.size():
		return
	if world.live_mode == 1:
		stop_waiting_roam(index)
	var has_session: bool = world.live_sessions.values().has(index) or world.orca_slots.values().has(index)
	var keep_protagonist: bool = world.live_mode == 0 and _is_fixed_protagonist(index)
	world.agents[index].visible = present or keep_protagonist
	world.agents[index].set_physics_process(world.agents[index].visible)
	world.agents[index].get_node("CollisionShape2D").set_deferred("disabled", not world.agents[index].visible)
	world.controllers[index].set_process(world.agents[index].visible)
	if has_session:
		apply_codex_pet_walk_art(index)
	if not present and not keep_protagonist:
		world.agents[index].controlled = false
	elif keep_protagonist and not has_session:
		start_waiting_roam(index)
	elif present and world.live_mode == 1 and not has_session:
		world.agents[index].controlled = index == 0


func _is_fixed_protagonist(index: int) -> bool:
	return index >= 0 and index < FIXED_PROTAGONIST_COUNT


const WALK_SCALE_PROFILES := {
	"chiikawa": [74.0, 77.0 / 98.0], "hachiware": [77.0, 1.0],
	"momonga": [59.7, 77.0 / 80.0], "kurimanju": [67.6, 77.0 / 82.0],
	"rakko": [66.5, 77.0 / 81.0], "shisa": [65.3, 77.0 / 92.0], "kani": [57.8, 77.0 / 84.0],
}

func _walk_head_width(image: Image, character_id: String) -> float:
	var padding := 16 if image.get_width() == 160 else 0
	var widest := 0
	var x_start := 5 if character_id in ["rakko", "shisa", "kani"] else 14
	var x_end := 123 if character_id in ["rakko", "shisa", "kani"] else 114
	var y_start := 20 if character_id in ["rakko", "shisa", "kani"] else 32
	var y_end := 75 if character_id == "rakko" else (85 if character_id in ["shisa", "kani"] else 89)
	for y in range(y_start + padding, y_end + padding):
		var left := image.get_width()
		var right := -1
		for x in range(x_start + padding, x_end + padding):
			var c := image.get_pixel(x, y)
			var valid := c.a > 0.5
			if character_id == "momonga":
				valid = valid and c.r8 > 225 and c.g8 > 225 and c.b8 > 225 and absi(c.r8 - c.b8) < 12
			elif character_id == "kurimanju":
				valid = valid and c.r8 > 185 and c.g8 > 125 and c.r8 > c.b8 + 15
			elif character_id in ["rakko", "shisa", "kani"]:
				valid = valid and c.r8 > 210 and c.g8 > 175 and c.b8 > 145 and maxi(c.r8, maxi(c.g8, c.b8)) - mini(c.r8, mini(c.g8, c.b8)) < 90
			if valid:
				left = mini(left, x); right = maxi(right, x)
		widest = maxi(widest, right - left + 1)
	return float(maxi(1, widest))

func _normalize_walk_sizes(sprite_frames: SpriteFrames, target_body_height: float, usagi: bool = false, character_id: String = "", animations: Array = IDLE_ANIMATIONS + WALK_ANIMATIONS) -> void:
	for animation in animations:
		if not sprite_frames.has_animation(animation) or target_body_height <= 0.0:
			continue
		var head_widths: Array[float] = []
		if usagi or WALK_SCALE_PROFILES.has(character_id):
			for frame_index in range(sprite_frames.get_frame_count(animation)):
				var frame_image := sprite_frames.get_frame_texture(animation, frame_index).get_image()
				head_widths.append(_usagi_head_width(frame_image) if usagi else _walk_head_width(frame_image, character_id))
			head_widths.sort()
		for frame_index in range(sprite_frames.get_frame_count(animation)):
			var texture: Texture2D = sprite_frames.get_frame_texture(animation, frame_index)
			var source := texture.get_image()
			var source_size := source.get_width()
			var source_pivot := Vector2(FrameGeometry.FOOT_PIVOT) if source_size == FrameGeometry.FRAME_SIZE else FrameGeometry.RUNTIME_FOOT_PIVOT
			var character_height := float(FrameGeometry.body_height(source))
			if character_height <= 0.0:
				continue
			# Exclude ears, tails, manes and props; one head-based scale per animation avoids frame-to-frame pumping.
			var factor := target_body_height / character_height
			if usagi:
				factor = 55.0 / head_widths[head_widths.size() / 2]
			elif WALK_SCALE_PROFILES.has(character_id):
				var profile: Array = WALK_SCALE_PROFILES[character_id]
				factor = float(profile[0]) / float(profile[1]) / head_widths[head_widths.size() / 2]
			if usagi and absf(head_widths[head_widths.size() / 2] - 55.0) <= 1.0 and source_size == FrameGeometry.RUNTIME_FRAME_SIZE:
				continue
			if absf(factor - 1.0) <= 0.001 and source_size == FrameGeometry.RUNTIME_FRAME_SIZE:
				continue
			var image := source.duplicate()
			image.resize(roundi(source.get_width() * factor), roundi(source.get_height() * factor), Image.INTERPOLATE_LANCZOS)
			var normalized := Image.create(FrameGeometry.RUNTIME_FRAME_SIZE, FrameGeometry.RUNTIME_FRAME_SIZE, false, Image.FORMAT_RGBA8)
			var offset := Vector2i(roundi(FrameGeometry.RUNTIME_FOOT_PIVOT.x - source_pivot.x * factor), roundi(FrameGeometry.RUNTIME_FOOT_PIVOT.y - source_pivot.y * factor))
			if usagi:
				offset.y = roundi(FrameGeometry.RUNTIME_FOOT_PIVOT.y - source.get_used_rect().end.y * factor)
			normalized.blit_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), offset)
			if normalized.get_used_rect().end.y != int(FrameGeometry.RUNTIME_FOOT_PIVOT.y):
				# Lanczos adds faint edge pixels beyond the mathematical resize bounds; anchor the actual rendered alpha baseline.
				var grounded := Image.create(FrameGeometry.RUNTIME_FRAME_SIZE, FrameGeometry.RUNTIME_FRAME_SIZE, false, Image.FORMAT_RGBA8)
				grounded.blit_rect(normalized, Rect2i(Vector2i.ZERO, normalized.get_size()), Vector2i(0, int(FrameGeometry.RUNTIME_FOOT_PIVOT.y) - normalized.get_used_rect().end.y))
				normalized = grounded
			sprite_frames.set_frame(animation, frame_index, ImageTexture.create_from_image(normalized))


func _usagi_head_width(image: Image) -> float:
	var padding := 16 if image.get_width() == 160 else 0
	var widest := 0
	for y in range(48 + padding, 85 + padding):
		var left := image.get_width()
		var right := -1
		for x in range(26 + padding, 103 + padding):
			var color := image.get_pixel(x, y)
			if color.a > 0.5 and color.r8 > 220 and color.g8 > 210 and color.b8 > 150 and color.b8 < 221:
				left = mini(left, x)
				right = maxi(right, x)
		widest = maxi(widest, right - left + 1)
	return float(maxi(1, widest))


func _pad_all_sprite_frames(sprite_frames: SpriteFrames) -> void:
	for animation in sprite_frames.get_animation_names():
		for frame_index in range(sprite_frames.get_frame_count(animation)):
			var texture: Texture2D = sprite_frames.get_frame_texture(animation, frame_index)
			if texture.get_size() == Vector2(FrameGeometry.RUNTIME_FRAME_SIZE, FrameGeometry.RUNTIME_FRAME_SIZE):
				continue
			if texture.get_size() != Vector2(FrameGeometry.FRAME_SIZE, FrameGeometry.FRAME_SIZE):
				continue
			var padded := Image.create(FrameGeometry.RUNTIME_FRAME_SIZE, FrameGeometry.RUNTIME_FRAME_SIZE, false, Image.FORMAT_RGBA8)
			padded.blit_rect(texture.get_image(), Rect2i(Vector2i.ZERO, Vector2i(FrameGeometry.FRAME_SIZE, FrameGeometry.FRAME_SIZE)), Vector2i(16, 16))
			sprite_frames.set_frame(animation, frame_index, ImageTexture.create_from_image(padded))


func apply_codex_pet_walk_art(index: int) -> void:
	if codex_pet_manifest.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(CODEX_PET_PACK.path_join("manifest.json")))
		codex_pet_manifest = parsed.get("characters", {}) if parsed is Dictionary else {}
	var character_id := String(world.agents[index].behavior_profile.character_id)
	var character: Dictionary = codex_pet_manifest.get(character_id, {})
	var rows: Dictionary = character.get("rows", {})
	if rows.is_empty():
		return
	var usagi_side_manifest: Dictionary = {}
	if character_id == "usagi":
		var parsed_side = JSON.parse_string(FileAccess.get_file_as_string(USAGI_SIDE_SCALE_PACK.path_join("manifest.json")))
		usagi_side_manifest = parsed_side.get("rows", {}) if parsed_side is Dictionary else {}
	var strips := {}
	for row_name in ["idle", "running_right", "running_left"]:
		var row: Dictionary = rows.get(row_name, {})
		if row.is_empty():
			return
		var source_row: Dictionary = row
		var source_root := CODEX_PET_PACK
		if character_id == "usagi" and usagi_side_manifest.has(row_name):
			source_row = usagi_side_manifest[row_name]
			source_root = USAGI_SIDE_SCALE_PACK
		var frame_size := int(source_row.get("cell_size", 128))
		var path := source_root.path_join(String(source_row.get("file", "")))
		var sheet := Image.load_from_file(ProjectSettings.globalize_path(path))
		var frame_count := int(source_row.get("frames", 0))
		if sheet == null or frame_count <= 0 or sheet.get_size() != Vector2i(frame_count * frame_size, frame_size):
			return
		strips[row_name] = {"image": sheet, "frames": frame_count, "cell_size": frame_size}
	var sprite_frames: SpriteFrames = world.agents[index].sprite.sprite_frames.duplicate(true)
	world.agents[index].sprite.sprite_frames = sprite_frames
	_replace_animation_from_strip(sprite_frames, "idle_S", strips.idle, 6.0)
	for animation in ["walk_E", "walk_NE", "walk_SE"]:
		_replace_animation_from_strip(sprite_frames, animation, strips.running_right, 8.0)
	for animation in ["walk_W", "walk_NW", "walk_SW"]:
		_replace_animation_from_strip(sprite_frames, animation, strips.running_left, 8.0)
	for pair in [["idle_E", strips.running_right], ["idle_W", strips.running_left]]:
		var image: Image = pair[1].image
		if sprite_frames.has_animation(pair[0]) and sprite_frames.get_frame_count(pair[0]) > 0:
			var cell_size: int = int(pair[1].cell_size)
			sprite_frames.set_frame(pair[0], 0, ImageTexture.create_from_image(image.get_region(Rect2i(0, 0, cell_size, cell_size))))
	var idle_front: Texture2D = sprite_frames.get_frame_texture("idle_S", 0)
	if character_id == "momonga":
		_apply_momonga_ground_walk(sprite_frames, 77.0)
	var replaced := ["idle_S", "idle_E", "idle_W", "walk_E", "walk_NE", "walk_SE", "walk_W", "walk_NW", "walk_SW"]
	_normalize_walk_sizes(sprite_frames, float(FrameGeometry.body_height(idle_front.get_image())), character_id == "usagi", character_id, replaced)
	_apply_consistent_direction_art(sprite_frames, character_id)
	_match_idle_to_walk(sprite_frames)
	world.agents[index].display_scale = FrameGeometry.TARGET_BODY_HEIGHT / 68.0 if character_id == "usagi" else float(WALK_SCALE_PROFILES[character_id][1])


func _apply_consistent_direction_art(sprite_frames: SpriteFrames, character_id: String) -> void:
	var files := {}
	if character_id == "momonga":
		for direction in ["N", "S"]:
			var prefix := "back" if direction == "N" else "front"
			files[direction] = ["res://assets/candidates/momonga_front_back_walk_context_v1/%s_0.png" % prefix, "res://assets/candidates/momonga_front_back_walk_context_v1/%s_1.png" % prefix]
	elif character_id == "rakko":
		for direction in ["N", "S"]:
			files[direction] = ["res://assets/candidates/rakko_front_back_walk_context_v1/walk_%s_0.png" % direction, "res://assets/candidates/rakko_front_back_walk_context_v1/walk_%s_1.png" % direction]
	elif character_id == "shisa":
		var right: Array[String] = []
		for frame in range(4):
			right.append("res://assets/candidates/shisa_side_walk_context_v2/walk_E_%d.png" % frame)
		for direction in ["NE", "E", "SE", "SW", "W", "NW"]:
			files[direction] = right
	for direction in files:
		var sources: Array = files[direction]
		var sheet := Image.create(sources.size() * 160, 160, false, Image.FORMAT_RGBA8)
		for frame in range(sources.size()):
			var texture: Texture2D = load(sources[frame]) if ResourceLoader.exists(sources[frame]) else null
			var image: Image = texture.get_image() if texture != null else Image.load_from_file(ProjectSettings.globalize_path(sources[frame]))
			if image == null or image.get_size() != Vector2i(160, 160):
				return
			if character_id == "shisa" and direction in ["SW", "W", "NW"]:
				image.flip_x()
			sheet.blit_rect(image, Rect2i(0, 0, 160, 160), Vector2i(frame * 160, 0))
		_replace_animation_from_strip(sprite_frames, "walk_" + direction, {"image": sheet, "frames": sources.size(), "cell_size": 160}, 5.0)
	# These sheets already use the same whole-clip body scale and foot pivot.
	# In particular a real side face is narrower: do not widen it to a frontal face.


func _match_idle_to_walk(sprite_frames: SpriteFrames) -> void:
	# Matching the actual pose also matches height and width without stretching either axis.
	for suffix in ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]:
		var idle: String = "idle_" + suffix
		var walk: String = "walk_" + suffix
		if not sprite_frames.has_animation(idle) or not sprite_frames.has_animation(walk) or sprite_frames.get_frame_count(walk) == 0:
			continue
		var neutral := sprite_frames.get_frame_texture(walk, 0)
		for frame in range(sprite_frames.get_frame_count(idle)):
			sprite_frames.set_frame(idle, frame, neutral)


func _apply_momonga_ground_walk(sprite_frames: SpriteFrames, target_body_height: float) -> void:
	# The pet's running row is a flying pose. Keep the dedicated grounded side gait in both Live and Mock.
	var factor := target_body_height / 77.0
	for direction in ["right", "left"]:
		var sheet := Image.load_from_file(MOMONGA_GROUND_WALK_PACK.path_join(direction + ".png"))
		if sheet == null or sheet.get_size() != Vector2i(640, 160):
			return
		var normalized := Image.create(640, 160, false, Image.FORMAT_RGBA8)
		for frame in range(4):
			var image := sheet.get_region(Rect2i(frame * 160, 0, 160, 160))
			image.resize(roundi(160 * factor), roundi(160 * factor), Image.INTERPOLATE_LANCZOS)
			var offset := Vector2i(roundi(80 - 80 * factor), roundi(130 - 130 * factor))
			var cell := Image.create(160, 160, false, Image.FORMAT_RGBA8)
			cell.blit_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), offset)
			normalized.blit_rect(cell, Rect2i(0, 0, 160, 160), Vector2i(frame * 160, 0))
		var strip := {"image": normalized, "frames": 4, "cell_size": 160}
		for suffix in (["E", "NE", "SE"] if direction == "right" else ["W", "NW", "SW"]):
			_replace_animation_from_strip(sprite_frames, "walk_" + suffix, strip, 6.0)
		var idle := "idle_E" if direction == "right" else "idle_W"
		sprite_frames.set_frame(idle, 0, ImageTexture.create_from_image(normalized.get_region(Rect2i(0, 0, 160, 160))))


func _replace_animation_from_strip(sprite_frames: SpriteFrames, animation: String, strip: Dictionary, fps: float) -> void:
	if sprite_frames.has_animation(animation):
		sprite_frames.remove_animation(animation)
	sprite_frames.add_animation(animation)
	sprite_frames.set_animation_speed(animation, fps)
	sprite_frames.set_animation_loop(animation, true)
	var image: Image = strip.image
	var cell_size: int = int(strip.cell_size)
	for frame in range(int(strip.frames)):
		var region := image.get_region(Rect2i(frame * cell_size, 0, cell_size, cell_size))
		sprite_frames.add_frame(animation, ImageTexture.create_from_image(region))


func hide_unassigned_actors() -> void:
	for index in range(world.agents.size()):
		if not world.live_sessions.values().has(index) and not world.orca_slots.values().has(index):
			if world.registry.records.get(world.actor_keys[index], {}).get("provider") == "mock":
				world.registry.records.erase(world.actor_keys[index])
			world.actor_keys[index] = ""
			set_actor_presence(index, _is_fixed_protagonist(index))


func spawn_agent(index: int) -> void:
	var agent: CharacterBody2D = AGENT_SCENE.instantiate()
	var character: Dictionary = world.CHARACTER_CAST[index % world.CHARACTER_CAST.size()]
	agent.action_manifest = character.manifest
	agent.behavior_profile = character.profile
	var sprite_frames: SpriteFrames = character.walk.duplicate(true)
	agent.get_node("Sprite").sprite_frames = sprite_frames
	var idle_front: Texture2D = sprite_frames.get_frame_texture("idle_S", 0)
	var character_id := String(character.profile.character_id)
	if character_id == "momonga":
		_apply_momonga_ground_walk(sprite_frames, 77.0)
	_normalize_walk_sizes(sprite_frames, float(FrameGeometry.body_height(idle_front.get_image())), character_id == "usagi", character_id)
	_apply_consistent_direction_art(sprite_frames, character_id)
	_match_idle_to_walk(sprite_frames)
	agent.display_scale = FrameGeometry.TARGET_BODY_HEIGHT / 68.0 if character_id == "usagi" else float(WALK_SCALE_PROFILES[character_id][1])
	agent.name = "Agent%d" % (index + 1)
	agent.position = world.ZONES["central"] + Vector2(((index % 3) - 1) * 140, 36 + floori(float(index) / 3.0) * 96)
	agent.controlled = index == 0
	world.add_child(agent)
	# After _ready on purpose: placeholder action motion tracks bake the plain display_scale; the direction factor is walk/idle only.
	var direction_scales = JSON.parse_string(FileAccess.get_file_as_string(WALK_DIRECTION_SCALE_PATH))
	agent.direction_scale = direction_scales.get(character_id, {}) if direction_scales is Dictionary else {}
	agent.sprite.scale = agent._base_sprite_scale() # hidden actors skip physics, so refresh the _ready value now
	agent.sprite.position = agent._base_sprite_position()
	_pad_all_sprite_frames(agent.sprite.sprite_frames)
	agent.ground_motion.connect(world.movement_dust.record_motion)
	var name_label := Label.new()
	name_label.text = String(agent.behavior_profile.display_name)
	name_label.position = Vector2(-80, -158 if agent.behavior_profile.character_id == "usagi" else -125)
	name_label.size.x = 160.0
	# Project/task titles can be long; keep the label one centered line and trim the tail.
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 16)
	name_label.add_theme_color_override("font_color", Color("#2e4935"))
	name_label.add_theme_color_override("font_shadow_color", Color("#fff9e6"))
	name_label.add_theme_constant_override("shadow_offset_x", 1)
	name_label.add_theme_constant_override("shadow_offset_y", 1)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	agent.add_child(name_label)
	world.agent_labels.append(name_label)
	var badge := Label.new()
	badge.name = "TaskBadge"
	badge.position = name_label.position + Vector2(2, -55)
	badge.size.x = 156.0
	badge.size.y = 52.0
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_theme_font_size_override("font_size", 17)
	badge.add_theme_color_override("font_color", Color("#315940"))
	var badge_style := StyleBoxFlat.new()
	badge_style.bg_color = Color("#fff9e6", 0.94)
	badge_style.border_color = Color("#b1c6a4")
	badge_style.set_border_width_all(1)
	badge_style.set_corner_radius_all(8)
	badge.add_theme_stylebox_override("normal", badge_style)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	agent.add_child(badge)
	world.agent_badges.append(badge)
	var social_effect := Label.new()
	social_effect.name = "SocialEffect"
	social_effect.position = badge.position + Vector2(0, -33)
	social_effect.size.x = 156.0
	social_effect.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	social_effect.add_theme_font_size_override("font_size", 18)
	social_effect.add_theme_color_override("font_color", Color("#714d83"))
	social_effect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	agent.add_child(social_effect)
	world.social_effects.append(social_effect)
	world.agents.append(agent)
	world.actor_keys.append(world.registry.upsert_mock(index) if world.live_mode == 1 else "")
	if not world.actor_keys[-1].is_empty():
		world.registry.records[world.actor_keys[-1]]["characterName"] = "%s Agent %d" % [name_label.text, index + 1]
	name_label.text = AssignmentRules.label(name_label.text, {})
	var controller = BEHAVIOR_CONTROLLER.new()
	controller.name = "BehaviorController"
	agent.add_child(controller)
	controller.setup(index, agent)
	controller.assignment_cleared.connect(func() -> void:
		requested_manager_visits.erase(index)
		active_manager_visits.erase(index))
	agent.arrived.connect(func(_activity: String) -> void: _on_manager_arrived(index))
	agent.behavior_style = controller.style
	agent.move_speed = float(character.speed)
	controller.transition_requested.connect(func(activity: String) -> void: route_agent_state(index, activity))
	controller.next_action_requested.connect(func(activity: String) -> void: route_agent_state(index, activity, true))
	controller.activity_started.connect(func(activity: String, zone: String) -> void: world.staff_npcs.on_arrival(activity, zone, world.actor_keys[index]))
	controller.staged_event.connect(func(text: String) -> void: world.debug_overlay.log_staged(world.actor_keys[index], text))
	world.controllers.append(controller)


func assign_agent_state(agent_index: int, new_state: String, visit_manager: bool = false) -> void:
	if agent_index < 0 or agent_index >= world.agents.size() or not world.STATE_ZONES.has(new_state):
		return
	if world.world_events != null:
		world.world_events.cancel_actor(world.agents[agent_index], "activity_changed")
	if reward_greeting.get("index", -1) == agent_index:
		end_reward_greeting(false)
	world.venue_visits.release(agent_index)
	stop_waiting_roam(agent_index)
	if visit_manager and new_state in MANAGER_VISIT_ACTIVITIES and (world.controllers[agent_index].agent_activity != new_state or world.agents[agent_index].task_state == "idle"):
		requested_manager_visits[agent_index] = new_state
	if new_state not in ["idle", "unknown"] and world.social_director.social_scene.get("indices", []).has(agent_index):
		world.social_director.end_social()
	if world.guest_visitors.momonga_encounter.get("index", -1) == agent_index and new_state not in ["idle", "unknown"]:
		world.guest_visitors.end_momonga_encounter()
	if new_state != "idle":
		world.riverside.cancel_key(world.actor_keys[agent_index])
		world.district_rest.cancel_key(world.actor_keys[agent_index])
	world.controllers[agent_index].request_activity(new_state, true)


func request_manager_visit(agent_index: int, activity: String) -> void:
	if activity in MANAGER_VISIT_ACTIVITIES:
		requested_manager_visits[agent_index] = activity


func route_agent_state(agent_index: int, new_state: String, next_point: bool = false) -> void:
	if agent_index < 0 or agent_index >= world.agents.size() or not world.STATE_ZONES.has(new_state):
		return
	if world.world_events != null:
		world.world_events.cancel_actor(world.agents[agent_index], "activity_changed")
	active_manager_visits.erase(agent_index)
	var visit_requested: bool = requested_manager_visits.get(agent_index, "") == new_state
	requested_manager_visits.erase(agent_index)
	if visit_requested and not next_point and _begin_manager_visit(agent_index, new_state):
		return
	if new_state == "idle" and world.district_rest.owns(world.actor_keys[agent_index]) and world.district_rest.eligible(world.actor_keys[agent_index]):
		return
	if world.guest_visitors.momonga_encounter.get("index", -1) == agent_index:
		world.guest_visitors.end_momonga_encounter()
	world.riverside.cancel_key(world.actor_keys[agent_index])
	world.district_rest.cancel_key(world.actor_keys[agent_index])
	if new_state == "idle" and world.controllers[agent_index].foraged_items == 1 and world.district_rest._pantry_allowed(agent_index) and not world.district_rest.pantry_item:
		world.controllers[agent_index].clear_assignment()
		world.agents[agent_index].clear_reaction()
		if world.district_rest.start(world.actor_keys[agent_index]):
			return
	var agent: CharacterBody2D = world.agents[agent_index]
	var zone_name: String = world.STATE_ZONES[new_state]
	var action_point = find_action_point(zone_name, agent_index, new_state, next_point)
	if action_point == null:
		if zone_name in ["forest", "meadow", "battle"]:
			world.controllers[agent_index].clear_assignment()
			agent.task_state = new_state
			world.controllers[agent_index].waiting_for_resource = true
			return
		if not next_point:
			world.controllers[agent_index].pending_activity = new_state
			world.controllers[agent_index].aggregation_remaining = 0.5
		return
	action_point.visual_offset = Vector2.ZERO
	action_point.z_index = 0
	if action_point.kind == "Weed":
		var front_action: String = agent.action_animation_for("grass_pull", "S")
		if not front_action.is_empty() and agent.sprite.sprite_frames.has_animation(front_action):
			action_point.visual_offset = action_point.action_position + Vector2(10, 2) - action_point.global_position
			action_point.z_index = 2
		action_point.queue_redraw()
	var from_id: int = world.path_graph.get_closest_point(agent.position)
	var target_id: int = world.zone_ids[zone_name]
	var route: PackedVector2Array = world.path_graph.get_point_path(from_id, target_id)
	while not route.is_empty() and route[-1].distance_to(world.ZONES[zone_name]) <= 80.0:
		route.remove_at(route.size() - 1)
	if zone_name == "meadow":
		# Enter each work row from its outer edge so occupied slots do not block the shared center path.
		var bounds: Rect2 = world.ZONE_INFO[zone_name]["bounds"]
		var rows_mid: float = world.ZONES[zone_name].y
		var positions: Array = world.ZONE_INFO[zone_name].get("interactionPositions", [])
		if not positions.is_empty():
			rows_mid = positions.reduce(func(total: float, point: Vector2): return total + point.y, 0.0) / positions.size()
		var lane_y: float = action_point.action_position.y + (-60.0 if action_point.action_position.y < rows_mid else 60.0)
		route.append_array(PackedVector2Array([Vector2(bounds.end.x - 15.0, lane_y), Vector2(action_point.action_position.x, lane_y)]))
	route.append(action_point.action_position)
	var deliver_weeds: bool = next_point and new_state == "coding" and world.controllers[agent_index].weed_bundle_pending
	var collection_stand: Vector2 = world.ZONES["meadow"] + Vector2(55, -35)
	if deliver_weeds:
		# The painted collection counter is a real stop between completed weeds and the next patch.
		route = PackedVector2Array([collection_stand, action_point.action_position])
	world.controllers[agent_index].begin_navigation(new_state, zone_name, action_point, route)
	if deliver_weeds:
		agent.delivery_waypoint = collection_stand
	if world.mock_demo.mock_demo_phase.is_empty():
		world.status_label.text = "F1: 조작 안내 · H: 마을 보기 · 0: 배율 초기화\nAgent %d: %s → %s" % [agent_index + 1, new_state, world.ZONE_NAMES[zone_name]]


func start_reward_return(agent_index: int) -> Vector2:
	var controller = world.controllers[agent_index]
	var actor: CharacterBody2D = world.agents[agent_index]
	if controller.action_point == null or controller.action_point.animation_state != "reward_picked":
		return Vector2.INF
	var destination := walk_home(agent_index)
	actor.set_carry_kind("reward")
	return destination


# Proposal 4 (docs/IDLE_GAME_DIRECTOR_REVIEW_2026-11-01.md): a strolling or napping companion welcomes the
# reward carrier. The carrier leaves the counter at once, so they meet at its home spot (meet_at). The
# greeter waves with the social greet marker and goes back to roaming or its nap. Game-only staging.
func try_reward_greeting(recipient: int, meet_at: Vector2) -> bool:
	if not reward_greeting.is_empty() or meet_at == Vector2.INF:
		return false
	var now_s := Time.get_ticks_msec() / 1000.0
	var record: Dictionary = world.registry.records.get(world.actor_keys[recipient], {})
	var duration := RewardGreetingRules.task_ms(record, Time.get_unix_time_from_system() * 1000.0)
	if not RewardGreetingRules.should_greet(duration, now_s - reward_greeting_last_s, reward_greeting_random.randf()):
		return false
	var candidates := []
	for index in range(world.agents.size()):
		var actor: CharacterBody2D = world.agents[index]
		# A napper inside its home (venue home_sleep, seated) is hidden but still a nap candidate at its door,
		# unless the viewer hid it with V.
		var inside_home: bool = world.venue_visits.seated(index) and not world.actor_visibility.is_hidden(world.actor_keys[index])
		if index == recipient or (not actor.visible and not inside_home) or not _greeter_free(index):
			continue
		if waiting_roam.has(index) and actor.reaction_kind.is_empty() and not actor.sleeping:
			candidates.append({"index": index, "position": actor.global_position, "kind": "roam"})
		elif world.controllers[index].long_rest and actor.sleeping and actor.route.is_empty():
			var clip: String = actor.clips.animation_for("waking_up", actor.facing) if actor.clips != null else ""
			candidates.append({"index": index, "position": actor.global_position, "kind": "nap", "can_wake": not clip.is_empty() and actor.sprite.sprite_frames.has_animation(clip)})
	var greeter := RewardGreetingRules.pick_greeter(candidates, meet_at)
	if greeter < 0:
		return false
	var kind: String = candidates.filter(func(candidate): return candidate.index == greeter)[0].kind
	reward_greeting_last_s = now_s
	reward_greeting = {"index": greeter, "recipient": recipient, "kind": kind, "phase": "", "meet_at": meet_at, "remaining": 0.0, "timeout": 60.0}
	var greeter_actor: CharacterBody2D = world.agents[greeter]
	if kind == "nap":
		world.venue_visits.release(greeter) # out at the door first, then the waking_up clip
		greeter_actor.clear_reaction()
		greeter_actor.set_sleeping(false)
		greeter_actor.play_unique_action("waking_up")
		reward_greeting.phase = "wake"
		reward_greeting.remaining = minf(greeter_actor.unique_action_duration, 3.0)
	else:
		stop_waiting_roam(greeter)
		_reward_greeting_approach()
	world.debug_overlay.log_staged(world.actor_keys[greeter], "보수 받은 동료를 맞이하러 감 (게임 연출)")
	return true


func _greeter_free(index: int) -> bool:
	var key: String = world.actor_keys[index]
	if world.world_events != null and world.world_events.has_actor(world.agents[index]):
		return false
	if world.guest_visitors.momonga_encounter.get("index", -1) == index or world.social_director.social_scene.get("indices", []).has(index) or world.resident_manager.resident_greeting.get("index", -1) == index:
		return false
	return not world.riverside.owns(key) and not world.district_rest.owns(key) and world.controllers[index].agent_activity in ["idle", "unknown"]


func _reward_greeting_approach() -> void:
	var index: int = reward_greeting.index
	var actor: CharacterBody2D = world.agents[index]
	# HOME_OVERFLOW[0] beside a door is a spot the home tests already check as reachable; the other side when
	# that one is in a booth (the spot beside the last door would be the pochette counter).
	var stand: Vector2 = reward_greeting.meet_at + HOME_OVERFLOW[0]
	if world.ambient_villagers.in_booth(stand, 20.0):
		stand = reward_greeting.meet_at - HOME_OVERFLOW[0]
	var route := _home_route(actor.global_position, stand)
	world.controllers[index].clear_assignment()
	actor.assign_task("idle", route)
	reward_greeting.phase = "approach"


func _tick_reward_greeting(delta: float) -> void:
	if reward_greeting.is_empty():
		return
	var index: int = reward_greeting.index
	var actor: CharacterBody2D = world.agents[index]
	if not actor.visible or not _greeter_free(index) or (reward_greeting.kind == "nap" and not world.controllers[index].long_rest):
		end_reward_greeting(false)
		return
	reward_greeting.timeout -= delta
	if reward_greeting.timeout <= 0.0:
		end_reward_greeting(true)
		return
	reward_greeting.remaining -= delta
	match reward_greeting.phase:
		"wake":
			if reward_greeting.remaining <= 0.0:
				_reward_greeting_approach()
		"approach":
			if actor.route.is_empty():
				reward_greeting.phase = "wait"
				reward_greeting.remaining = 20.0
		"wait":
			var recipient: CharacterBody2D = world.agents[reward_greeting.recipient]
			if reward_greeting.remaining <= 0.0 or (recipient.visible and recipient.global_position.distance_to(actor.global_position) < 110.0):
				_reward_greeting_wave()
		"greet":
			if reward_greeting.remaining <= 0.0:
				end_reward_greeting(true)


func _reward_greeting_wave() -> void:
	var index: int = reward_greeting.index
	var actor: CharacterBody2D = world.agents[index]
	var recipient: CharacterBody2D = world.agents[reward_greeting.recipient]
	actor.face_toward(recipient.global_position if recipient.visible else reward_greeting.meet_at)
	actor.show_reaction("social_greet")
	reward_greeting.bubble = String(REWARD_GREET_LINES.get(String(actor.behavior_profile.character_id), REWARD_GREET_DEFAULT))
	world.social_effects[index].text = reward_greeting.bubble
	# Same lift hop as the social greet phase (social_director.gd), and Hachiware's cheer clip as in show_cheer.
	var style: String = world.controllers[index].style
	var tween: Tween = world.create_tween()
	tween.tween_property(actor, "social_lift", float(BehaviorStyles.value(style, "social_lift")), float(BehaviorStyles.value(style, "social_lift_seconds")))
	tween.tween_property(actor, "social_lift", 0.0, 0.25)
	reward_greeting.tween = tween
	if actor.behavior_profile != null and String(actor.behavior_profile.character_id) == "hachiware":
		actor.play_unique_action("hachiware_unique_02")
	reward_greeting.phase = "greet"
	reward_greeting.remaining = 1.8
	world.debug_overlay.log_staged(world.actor_keys[index], "보수 받은 동료를 반김 (게임 연출)")
	# The bubble has no tag, so F2's staged section keeps the mark even for a keyless free villager.
	world.debug_overlay.log_village_event("reward_greeting", "보수 받은 동료 맞이", [String(actor.behavior_profile.character_id), String(recipient.behavior_profile.character_id)], "반김")


# return_back: resume the stroll or walk home to the nap (tick_long_rest re-sleeps on arrival).
# false when a real state change, event or scene took the greeter over.
func end_reward_greeting(return_back: bool) -> void:
	if reward_greeting.is_empty():
		return
	var index: int = reward_greeting.index
	var kind: String = reward_greeting.kind
	var bubble: String = String(reward_greeting.get("bubble", ""))
	if reward_greeting.has("tween"):
		reward_greeting.tween.kill()
	reward_greeting.clear()
	var actor: CharacterBody2D = world.agents[index]
	actor.social_lift = 0.0
	if actor.reaction_kind == "social_greet":
		actor.clear_reaction()
	if bubble != "" and world.social_effects[index].text == bubble:
		world.social_effects[index].text = ""
	if not return_back:
		return
	if kind == "nap":
		walk_home(index)
	else:
		start_waiting_roam(index)


# The character's own hamlet home (also the reward return target); clears the assignment and walks there.
# Several sessions resting at once each get a distinct spot: own door first, then a free door, then
# beside/above a door (HOME_OVERFLOW), so naps never stack on one point.
func walk_home(agent_index: int) -> Vector2:
	var actor: CharacterBody2D = world.agents[agent_index]
	var homes: Array = world.ZONE_INFO.hamlet.interactionPositions
	var destination: Vector2 = homes[agent_index % homes.size()] + Vector2(0, -24)
	var taken: Array[Vector2] = []
	for other in home_spots:
		var other_actor: CharacterBody2D = world.agents[other]
		var spot: Vector2 = home_spots[other]
		if other != agent_index and ((not other_actor.route.is_empty() and other_actor.route[-1] == spot) or other_actor.global_position.distance_to(spot) < HOME_SPACING):
			taken.append(spot)
	var found := false
	for offset in [Vector2.ZERO] + HOME_OVERFLOW:
		for step in range(homes.size()):
			var candidate: Vector2 = homes[(agent_index + step) % homes.size()] + Vector2(0, -24) + offset
			if taken.all(func(point: Vector2) -> bool: return point.distance_to(candidate) >= HOME_SPACING):
				destination = candidate
				found = true
				break
		if found:
			break
	home_spots[agent_index] = destination
	world.controllers[agent_index].clear_assignment()
	actor.assign_task("idle", _home_route(actor.position, destination))
	return destination


# Road graph to the hamlet, then the door. From inside the hamlet the mesh path goes door to door directly:
# the closest road point is north of the houses, and the detour there and back stalled walkers.
func _home_route(from: Vector2, to: Vector2) -> PackedVector2Array:
	var route := PackedVector2Array()
	if not world.ZONE_INFO.hamlet.bounds.has_point(from):
		route = world.path_graph.get_point_path(world.path_graph.get_closest_point(from), world.path_graph.get_closest_point(to))
	route.append(to)
	return route


func _begin_manager_visit(agent_index: int, activity: String) -> bool:
	if not world.staff_npcs.figures.has("labor_armor") or not world.ZONE_INFO.central.has("requestBoard"):
		return false
	var actor: CharacterBody2D = world.agents[agent_index]
	var board: Vector2 = world.ZONE_INFO.central.requestBoard.position
	var stand_at := board + Vector2((agent_index % 3 - 1) * 40, 40)
	var route: PackedVector2Array = world.path_graph.get_point_path(world.path_graph.get_closest_point(actor.position), world.zone_ids.central)
	while not route.is_empty() and route[-1].distance_to(world.ZONES.central) <= 80.0:
		route.remove_at(route.size() - 1)
	route.append(stand_at)
	world.controllers[agent_index].begin_manager_visit(activity, route)
	active_manager_visits[agent_index] = activity
	world.debug_overlay.log_staged(world.actor_keys[agent_index], "노동 갑옷에게 가는 중 (게임 연출)")
	return true


func _on_manager_arrived(agent_index: int) -> void:
	if not active_manager_visits.has(agent_index):
		return
	var activity: String = active_manager_visits[agent_index]
	active_manager_visits.erase(agent_index)
	if world.controllers[agent_index].agent_activity != activity or world.agents[agent_index].task_state != activity:
		return
	world.agents[agent_index].face_toward(world.staff_npcs.figures.labor_armor.node.global_position)
	world.staff_npcs.gesture("labor_armor")
	world.debug_overlay.log_staged(world.actor_keys[agent_index], "노동 갑옷에게 작업표 받음 (게임 연출)")
	route_agent_state(agent_index, activity)


func find_action_point(zone_name: String, agent_index: int, activity: String, exclude_current: bool = false):
	var slots: Array = world.interactions[zone_name]
	if activity in ["waiting_approval", "completed"]:
		# Use the actual board/counter positions before overflowing to other central slots.
		var board_slots: Array = []
		var priority_slots: Array = world.ZONE_INFO[zone_name].get("requestBoard", {}).get("waitSlots", []) if activity == "waiting_approval" else world.ZONE_INFO[zone_name].get("rewardCounter", {}).get("receiveSlots", [])
		for slot_index in priority_slots:
			board_slots.append(slots[slot_index])
		for slot in slots:
			if not board_slots.has(slot):
				board_slots.append(slot)
		slots = board_slots
	if zone_name == "battle" and not exclude_current:
		# Prefer the same monster's two real positions before static training props.
		slots = [slots[0], slots[-1]] + slots.slice(1, slots.size() - 1)
	var current = world.controllers[agent_index].action_point
	if not exclude_current and current != null and slots.has(current) and current.supported_actions.has(activity) and current.reserved_by == agent_index and (current.regrow_seconds <= 0.0 or current.reservation_state == "occupied"):
		return current
	for offset in range(slots.size()):
		var slot = slots[offset if (zone_name == "battle" and not exclude_current) or activity in ["waiting_approval", "completed"] else (agent_index + offset) % slots.size()]
		if slot == current:
			continue
		if slot.reserve(agent_index, activity):
			return slot
	return null


func on_interaction_cycle(interaction_id: String) -> void:
	for controller in world.controllers:
		controller.on_interaction_cycle(interaction_id)
	for controller in world.controllers:
		if bool(BehaviorStyles.value(controller.style, "cheers_friends")) and controller.action_point != null:
			for other in world.controllers:
				if other != controller and other.action_point != null and other.action_point.interaction_id == interaction_id and controller.actor.global_position.distance_to(other.actor.global_position) < 150.0:
					controller.show_cheer()


func on_resource_available(_interaction_id: String) -> void:
	for index in range(world.controllers.size()):
		var controller = world.controllers[index]
		if controller.waiting_for_resource and controller.action_point == null and controller.agent_activity in ["coding", "researching", "debugging"] and controller.pending_activity.is_empty():
			route_agent_state(index, controller.agent_activity)


func show_turn_done(index: int) -> void:
	_play_brief_moment(index, TURN_DONE_LINES, "!", "턴 완료 한 박자 (게임 연출)")


func tap_agent(index: int) -> bool:
	if index < 0 or index >= world.agents.size():
		return false
	var actor: CharacterBody2D = world.agents[index]
	if not actor.visible or actor.sleeping:
		return false
	if world.world_events != null and not world.world_events.active.is_empty():
		for participant in world.world_events.active.get("participants", []):
			if participant.actor == actor:
				return false
	actor.face_toward(actor.global_position + Vector2(0, 32))
	if actor.task_state != "idle":
		world.debug_overlay.log_staged(world.actor_keys[index], "캐릭터 터치 시선 반응 (게임 연출)")
		return true
	return _play_brief_moment(index, TAP_REACT_LINES, "!", "캐릭터 터치 반응 (게임 연출)")


func _play_brief_moment(index: int, lines: Dictionary, default_line: String, staged_note: String) -> bool:
	if index < 0 or index >= world.agents.size() or index >= world.social_effects.size():
		return false
	var actor: CharacterBody2D = world.agents[index]
	if not actor.visible or actor.sleeping or not world.social_effects[index].text.is_empty():
		return false
	if world.world_events != null and not world.world_events.active.is_empty():
		for participant in world.world_events.active.get("participants", []):
			if participant.actor == actor:
				return false
	var character_id := String(actor.behavior_profile.character_id) if actor.behavior_profile != null else ""
	var line := String(lines.get(character_id, default_line))
	world.social_effects[index].text = line
	var style: String = world.controllers[index].style
	var tween: Tween = world.create_tween()
	tween.tween_property(actor, "social_lift", float(BehaviorStyles.value(style, "social_lift")), float(BehaviorStyles.value(style, "social_lift_seconds")))
	tween.tween_property(actor, "social_lift", 0.0, 0.25)
	tween.tween_interval(1.0)
	tween.tween_callback(func() -> void:
		if is_instance_valid(world) and index < world.social_effects.size() and world.social_effects[index].text == line:
			world.social_effects[index].text = "")
	world.debug_overlay.log_staged(world.actor_keys[index], staged_note)
	return true
