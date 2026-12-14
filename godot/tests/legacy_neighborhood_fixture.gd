extends RefCounted

# Explicit opt-in for legacy movement regressions. The V2 scene never instantiates these.
const Neighbor := preload("res://scripts/idle_game/idle_v2_neighborhood_actor.gd")


static func attach(world: Node) -> void:
	assert(world.background_mobs.is_empty() and world.neighborhood_passers.is_empty())
	for route: Dictionary in Neighbor.ROAD_ROLES + Neighbor.WALKS:
		var actor := Neighbor.new()
		world.add_child(actor)
		var started := actor.begin(world.path_graph, route)
		assert(started)
		if route.has("start"):
			world.background_mobs.append(actor)
		else:
			world.neighborhood_passers.append(actor)
		world.move_child(actor, world.street.get_index())
	world._configure_world_event_adapter()
