extends "res://scripts/idle_game/idle_background_mob.gd"

const WALK_FPS := 7.0
const ATLAS_SIZE := Vector2i(88, 88)
const NEIGHBOR_RESIDENT_CLEARANCE := Vector2(48.0, 64.0)
const ATLAS_PATHS := {
	"acorn_post": "res://assets/candidates/v2_neighborhood_mobs/round_v3/acorn_post.png",
	"shell_tinker": "res://assets/candidates/v2_neighborhood_mobs/round_v3/shell_tinker.png",
	"folded_book": "res://assets/candidates/v2_neighborhood_mobs/round_v3/folded_book.png",
	"reed_keeper": "res://assets/candidates/v2_neighborhood_mobs/round_v3/reed_keeper.png",
}

# The two event roles retain their original anchors and event ownership.
# Other stops are outside the reserved shop, labor and temporary-role approaches.
const ROAD_ROLES := [
	# Keep the routine west of the through-road shared by visitors and workers.
	{"art": "acorn_post", "start": 54, "origin": Vector2(510, 600), "delay": 5.0, "speed": 43.0, "stops": [
		{"point": Vector2(553, 612), "pause": 7.0, "look": Vector2(572, 628), "pose": "inspect"},
		{"point": Vector2(528, 578), "pause": 4.0, "look": Vector2(511, 590), "pose": "inspect"},
		{"point": Vector2(510, 600), "pause": 5.5, "look": Vector2(531, 604), "pose": "look"},
	]},
	# North of the market, away from the 78–80 access shared by work and visits.
	{"art": "shell_tinker", "start": 62, "origin": Vector2(1248, 169), "delay": 12.0, "speed": 38.0, "stops": [
		{"point": Vector2(1237, 190), "pause": 8.5, "look": Vector2(1172, 200), "pose": "inspect"},
		{"point": Vector2(1258, 173), "pause": 6.0, "look": Vector2(1232, 203), "pose": "look"},
		{"point": Vector2(1222, 144), "pause": 5.0, "look": Vector2(1220, 168), "pose": "inspect"},
	]},
]
const WALKS := [
	{"art": "folded_book", "delay": 2.0, "speed": 26.0, "stops": [
		{"point": Vector2(636, 232), "pause": 3.0, "look": Vector2(626, 256), "pose": "read"},
		{"point": Vector2(676, 280), "pause": 4.5, "look": Vector2(691, 289), "pose": "read"},
		{"point": Vector2(718, 208), "pause": 2.5, "look": Vector2(893, 215), "pose": "look"},
	]},
	{"art": "reed_keeper", "delay": 4.0, "speed": 29.0, "stops": [
		{"point": Vector2(64, 707), "pause": 4.0, "look": Vector2(96, 672), "pose": "inspect"},
		{"point": Vector2(91, 763), "pause": 5.5, "look": Vector2(139, 763), "pose": "inspect"},
		{"point": Vector2(45, 782), "pause": 3.0, "look": Vector2(63, 744), "pose": "look"},
	]},
]

var role: Dictionary
var stops: Array[Vector2] = []
var next_stop := 0
var active_stop := -1
var dwell := 0.0
var routine_pose := ""


func begin(path_graph: AStar2D, definition: Dictionary) -> bool:
	role = definition
	var start := int(role.get("start", -1))
	if start < 0:
		for stop: Dictionary in role.stops:
			stops.append(stop.point)
		start = path_graph.get_closest_point(stops[0])
		next_stop = 1
	if not configure(path_graph, start):
		return false
	var image := Image.new()
	if image.load_png_from_buffer(FileAccess.get_file_as_bytes(ATLAS_PATHS[role.art])) != OK:
		return false
	if image.get_size() != ATLAS_SIZE * Vector2i(DIRECTIONS.size(),9):
		return false
	var atlas := ImageTexture.create_from_image(image)
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for column in DIRECTIONS.size():
		var direction: String = DIRECTIONS[column]
		frames.add_animation("idle_" + direction)
		frames.add_animation("walk_" + direction)
		frames.set_animation_speed("walk_" + direction, WALK_FPS)
		frames.add_frame("idle_" + direction, _cell(atlas, column, 0))
		for row in range(1, 5):
			frames.add_frame("walk_" + direction, _cell(atlas, column, row))
		if direction in ["E","SE","S","SW","W"]:
			var activity := "routine_" + direction
			frames.add_animation(activity)
			frames.set_animation_speed(activity, 4.0)
			for row in range(5,9):
				frames.add_frame(activity, _cell(atlas, column, row), 4.0 if row==5 else 1.0)
	configure_art({"frames": frames, "foot_pivot": [44, 82], "status": "original_local_candidate"})
	position = role.get("origin", position)
	if not stops.is_empty():
		position = stops[0]
		face_toward(role.stops[0].look)
		routine_pose = role.stops[0].pose
	travel_speed = float(role.speed)
	dwell = float(role.delay)
	cue.position.y = -108.0
	update_visual()
	return true


func tick_walk(delta: float, walkers: Array, allowed: Callable) -> void:
	if not is_visible_in_tree():
		return
	tick(delta, walkers, allowed)
	tick_routine(delta, graph, walkers, allowed)


func tick(delta: float, walkers: Array = [], allowed := Callable()) -> void:
	if not claimed and not interacting and route_index < route.size() and allowed.is_valid():
		var target := route[route_index]
		var next := position.move_toward(target, travel_speed * delta)
		if next != position and not _step_clear(next, walkers):
			_plan_passing_step(target, walkers, allowed)
	super.tick(delta, walkers, allowed)


func _plan_passing_step(target: Vector2, walkers: Array, allowed: Callable) -> void:
	if not _segment_clear(target, target, walkers):
		return
	var forward := position.direction_to(target)
	var side := forward.orthogonal()
	for width: float in [54.0, 64.0, 78.0, 96.0]:
		for direction: float in [1.0, -1.0]:
			var offset := side * width * direction
			var entry := position.lerp(target, 0.3) + offset
			if not _segment_clear(position, entry, walkers) or not allowed.call(position, entry):
				continue
			for exit_width: float in [0.85, 1.0, 1.15]:
				var exit := target + forward * 10.0 + offset * exit_width
				if _segment_clear(entry, exit, walkers) and _segment_clear(exit, target, walkers) \
						and allowed.call(entry, exit) and allowed.call(exit, target):
					route.insert(route_index, exit)
					route.insert(route_index, entry)
					return


func _step_clear(destination: Vector2, walkers: Array) -> bool:
	return _segment_clear(position, destination, walkers)


func _segment_clear(from: Vector2, to: Vector2, walkers: Array) -> bool:
	for actor: Node2D in walkers:
		if actor != self and actor.is_visible_in_tree():
			var foot := CharacterEngine.foot_position(actor)
			var radius := NEIGHBOR_RESIDENT_CLEARANCE if actor is Resident else Vector2.ONE * WALK_CLEARANCE
			if not CharacterEngine.clears_foot((from - foot) / radius, (to - foot) / radius, Vector2.ZERO, 1.0):
				return false
	return true


# Road routines are scheduled after the bush visit and yield to existing event
# claims. After an interrupted leg, evaluate it again from the current feet.
func tick_routine(delta: float, path_graph: AStar2D, walkers: Array, allowed: Callable) -> void:
	if claimed or interacting or not is_visible_in_tree() or not route.is_empty():
		return
	graph = path_graph
	if active_stop >= 0:
		var arrival: Dictionary = role.stops[active_stop]
		var goal: Vector2 = _stop_position(arrival)
		if position.distance_squared_to(goal) <= 0.25:
			face_toward(arrival.look)
			dwell = float(arrival.pause)
			routine_pose = arrival.pose
			next_stop = (active_stop + 1) % role.stops.size()
			update_visual()
		else:
			dwell = 2.5
		active_stop = -1
		return
	dwell = maxf(0.0, dwell - delta)
	if dwell > 0.0:
		return
	var stop: Dictionary = role.stops[next_stop]
	var target := _stop_position(stop)
	if target == Vector2.INF:
		next_stop = (next_stop + 1) % role.stops.size()
		return
	# Keep the pull-off clear of paused residents and let core cast walk first.
	if not _segment_clear(target, target, walkers):
		dwell = 2.5
		return
	var points := PackedVector2Array([target])
	if stop.has("node"):
		points = graph.get_point_path(graph.get_closest_point(position), int(stop.node))
	var previous := position
	for point: Vector2 in points:
		if point.distance_squared_to(previous) > 0.01 and not allowed.call(previous, point):
			dwell = 2.5
			next_stop = (next_stop + 1) % role.stops.size()
			return
		previous = point
	if points.is_empty():
		dwell = 2.5
		return
	active_stop = next_stop
	routine_pose = ""
	patrol_wait = 0.0
	assign_route(points)


func update_visual() -> void:
	# Let the inherited player choose once so an inspection isn't restarted every tick.
	var previous := pose_animation
	if previous.is_empty() and not claimed and not interacting and route.is_empty() \
			and routine_pose in ["read","inspect"] and sprite.sprite_frames.has_animation("routine_" + facing):
		pose_animation = "routine_" + facing
	var last_animation := sprite.animation
	var phase := sprite.frame + sprite.frame_progress
	super.update_visual()
	if last_animation != sprite.animation and String(last_animation).begins_with("walk_") and String(sprite.animation).begins_with("walk_"):
		sprite.set_frame_and_progress(floori(phase), fposmod(phase, 1.0))
	pose_animation = previous


func _draw() -> void:
	pass


func _stop_position(stop: Dictionary) -> Vector2:
	if stop.has("point"):
		return stop.point
	return graph.get_point_position(int(stop.node)) if graph.has_point(int(stop.node)) else Vector2.INF


static func _cell(atlas: Texture2D, column: int, row: int) -> AtlasTexture:
	var frame := AtlasTexture.new()
	frame.atlas = atlas
	frame.region = Rect2(Vector2i(column, row) * ATLAS_SIZE, ATLAS_SIZE)
	frame.filter_clip = true
	return frame
