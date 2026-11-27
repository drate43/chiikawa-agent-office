extends "res://scripts/idle_game/idle_background_mob.gd"

# Short local walks on the verge leave facility entrances and job plots available.
const WALKS := [
	{"points": [Vector2(355, 377), Vector2(384, 392), Vector2(370, 355)], "pause": 3.0,
		"speed": 24.0, "style": {"visual_variant": "satchel", "accent_color": "#a17854"}},
	{"points": [Vector2(258, 720), Vector2(262, 757), Vector2(293, 743)], "pause": 4.5,
		"speed": 28.0, "style": {"visual_variant": "hat", "accent_color": "#d8b96b"}},
]

var stops: Array
var next_stop := 1
var dwell := 0.0
var dwell_seconds := 0.0


func begin(path_graph: AStar2D, walk: Dictionary) -> bool:
	stops = walk.points
	if not configure(path_graph, path_graph.get_closest_point(stops[0]), walk.style):
		return false
	position = stops[0]
	travel_speed = float(walk.speed)
	dwell_seconds = float(walk.pause)
	dwell = dwell_seconds
	return true


func tick_walk(delta: float, walkers: Array, allowed: Callable) -> void:
	if route.is_empty():
		dwell -= delta
		if dwell > 0.0:
			return
		var target: Vector2 = stops[next_stop]
		next_stop = (next_stop + 1) % stops.size()
		dwell = dwell_seconds
		if not allowed.call(position, target):
			return
		route = PackedVector2Array([target])
		route_index = 0
		patrol_wait = 0.0
	tick(delta, walkers, allowed)
