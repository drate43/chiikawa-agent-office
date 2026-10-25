extends Node2D

# One ground drawing node, no per-puff nodes/textures or actor animation input.
const MAX_PUFFS := 96
const LIFETIME := 3.0
const STEP_DISTANCE := 18.0
const STEP_SECONDS := 0.18
var puffs: Array[Dictionary] = []
var strides := {}


func _ready() -> void:
	z_index = -1


func record_motion(actor: Node2D, before: Vector2, after: Vector2, delta: float) -> void:
	var id := actor.get_instance_id()
	var distance := before.distance_to(after)
	if actor.is_queued_for_deletion():
		clear_actor(id)
		return
	# Sampling only inside the movement operation excludes external placement/teleports.
	# Long jumps/large frame gaps are not a footfall, and never produce a dotted line.
	if distance < 0.01 or distance > 32.0 or delta > 0.25:
		strides.erase(id)
		return
	var stride: Dictionary = strides.get(id, {"actor": weakref(actor), "distance": 0.0, "seconds": 0.0})
	stride.distance += distance
	stride.seconds += delta
	strides[id] = stride
	if stride.distance < STEP_DISTANCE or stride.seconds < STEP_SECONDS:
		return
	stride.distance = 0.0
	stride.seconds = 0.0
	if puffs.size() >= MAX_PUFFS:
		puffs.pop_front()
	# Both cast collision feet and resident shadow are centered on their Node2D pivot.
	puffs.append({"owner": id, "actor": weakref(actor), "point": to_local(after), "age": 0.0})
	queue_redraw()


func clear_actor(id: int) -> void:
	strides.erase(id)
	for index in range(puffs.size() - 1, -1, -1):
		if puffs[index].owner == id:
			puffs.remove_at(index)
	queue_redraw()


func _process(delta: float) -> void:
	var had_puffs := not puffs.is_empty()
	for id in strides.keys():
		var actor = strides[id].actor.get_ref()
		if not is_instance_valid(actor) or actor.is_queued_for_deletion():
			clear_actor(id)
	for index in range(puffs.size() - 1, -1, -1):
		var puff: Dictionary = puffs[index]
		puff.age += delta
		var actor = puff.actor.get_ref()
		if puff.age >= LIFETIME or not is_instance_valid(actor) or actor.is_queued_for_deletion():
			puffs.remove_at(index)
	if had_puffs:
		queue_redraw()


# Puffs of hidden actors (actor_visibility.gd) are kept but not drawn.
func drawn_puffs() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for puff in puffs:
		var puff_actor = puff.actor.get_ref()
		if puff_actor == null or puff_actor.visible:
			result.append(puff)
	return result


func _draw() -> void:
	for puff in drawn_puffs():
		var progress: float = puff.age / LIFETIME
		var color := Color(0.77, 0.73, 0.63, 0.30 * (1.0 - progress))
		var radius := 2.3 + progress * 2.0
		draw_set_transform(puff.point + Vector2(0, -progress * 2.0), 0.0, Vector2(1.0, 0.55))
		draw_circle(Vector2(-3, 0), radius, color)
		draw_circle(Vector2(2, -1), radius * 0.8, color)
	draw_set_transform(Vector2.ZERO)
