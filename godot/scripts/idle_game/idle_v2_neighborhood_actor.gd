extends "res://scripts/idle_game/idle_background_mob.gd"

const ATLAS_SIZE := Vector2i(88, 88)
const NEIGHBOR_RESIDENT_CLEARANCE := Vector2(48.0, 64.0)
const ATLAS_PATHS := {
	"acorn_post": "res://assets/candidates/v2_neighborhood_mobs/daily_life_v2/acorn_post.png",
	"shell_tinker": "res://assets/candidates/v2_neighborhood_mobs/daily_life_v2/shell_tinker.png",
	"folded_book": "res://assets/candidates/v2_neighborhood_mobs/daily_life_v2/folded_book.png",
	"reed_keeper": "res://assets/candidates/v2_neighborhood_mobs/daily_life_v2/reed_keeper.png",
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
	{"art": "shell_tinker", "start": 62, "origin": Vector2(1192, 177), "delay": 12.0, "speed": 38.0, "stops": [
		{"point": Vector2(1186, 184), "pause": 8.5, "look": Vector2(1172, 200), "pose": "inspect"},
		{"point": Vector2(1216, 187), "pause": 6.0, "look": Vector2(1232, 203), "pose": "look"},
		{"point": Vector2(1204, 158), "pause": 5.0, "look": Vector2(1220, 168), "pose": "inspect"},
	]},
]
const WALKS := [
	{"art": "folded_book", "delay": 2.0, "speed": 26.0, "stops": [
		{"point": Vector2(636, 232), "pause": 3.0, "look": Vector2(626, 256), "pose": "read"},
		{"point": Vector2(656, 243), "pause": 6.0, "look": Vector2(674, 251), "pose": "read"},
		{"point": Vector2(634, 251), "pause": 4.0, "look": Vector2(603, 267), "pose": "look"},
	]},
	{"art": "reed_keeper", "delay": 4.0, "speed": 29.0, "stops": [
		{"point": Vector2(252, 717), "pause": 4.0, "look": Vector2(234, 733), "pose": "inspect"},
		{"point": Vector2(266, 769), "pause": 5.5, "look": Vector2(259, 789), "pose": "inspect"},
		{"point": Vector2(305, 765), "pause": 3.0, "look": Vector2(331, 789), "pose": "look"},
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
	var atlas := ImageTexture.create_from_image(image)
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for column in DIRECTIONS.size():
		var direction: String = DIRECTIONS[column]
		frames.add_animation("idle_" + direction)
		frames.add_animation("walk_" + direction)
		frames.set_animation_speed("walk_" + direction, 7.0)
		frames.add_frame("idle_" + direction, _cell(atlas, column, 0))
		for row in range(1, 5):
			frames.add_frame("walk_" + direction, _cell(atlas, column, row))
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
	super.update_visual()
	if claimed or interacting or routine_pose.is_empty() or not route.is_empty():
		return
	var tilt := 0.055 if routine_pose == "read" else 0.09 if routine_pose == "inspect" else -0.035
	if facing in ["W", "SW", "NW"]:
		tilt = -tilt
	sprite.rotation = tilt
	# Rotate around the feet so a stationary inspection never slides.
	sprite.position = sprite_base_position.rotated(tilt)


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
