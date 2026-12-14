extends RefCounted

# Session-free visitor; only the caller owns the visual node and route.
var route := PackedVector2Array()
var speed := 95.0
var stay_seconds := 30.0
var phase := "idle"
var position := Vector2.ZERO
var direction := Vector2.DOWN
var route_index := 0
var remaining := 0.0


func configure(points: PackedVector2Array, walk_speed: float = 95.0, visit_seconds: float = 30.0) -> void:
	route = points.duplicate()
	speed = maxf(0.0, walk_speed)
	stay_seconds = maxf(0.0, visit_seconds)
	phase = "idle"
	position = route[0] if not route.is_empty() else Vector2.ZERO
	direction = Vector2.DOWN
	route_index = 0
	remaining = 0.0


func start() -> bool:
	if phase not in ["idle", "done"] or route.size() < 2 or speed <= 0.0:
		return false
	phase = "arriving"
	position = route[0]
	route_index = 1
	remaining = 0.0
	return true


func tick(delta: float, step_allowed := Callable()) -> void:
	var elapsed := maxf(delta, 0.0)
	while elapsed > 0.0 and phase in ["arriving", "visiting", "leaving"]:
		if phase == "visiting":
			var used := minf(remaining, elapsed)
			remaining -= used
			elapsed -= used
			if remaining <= 0.0:
				phase = "leaving"
				route_index = route.size() - 2
			continue
		var target := route[route_index]
		var offset := target - position
		var distance := offset.length()
		if distance > 0.0:
			direction = offset.normalized()
		var travel := minf(distance, speed * elapsed)
		var next := position + direction * travel
		if travel > 0.0 and step_allowed.is_valid() and not step_allowed.call(position, next):
			return
		position = next
		elapsed -= travel / speed
		if travel < distance:
			break
		position = target
		if phase == "arriving":
			route_index += 1
			if route_index >= route.size():
				phase = "visiting"
				remaining = stay_seconds
		else:
			route_index -= 1
			if route_index < 0:
				phase = "done"


func snapshot() -> Dictionary:
	return {"phase": phase, "position": position, "direction": direction,
		"visible": phase in ["arriving", "visiting", "leaving"]}
