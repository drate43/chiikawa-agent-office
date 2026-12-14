extends SceneTree

const Roster := preload("res://scripts/idle_game/idle_roster.gd")
var failures := 0

func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)

func _initialize() -> void:
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/village.json"))
	var additions: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/roster_additions.json"))
	var roster := Roster.new()
	check(additions.residents.size() == 5, "five additions")
	check(not roster.available(["momonga", "kurimanju"]).has("momonga") and not roster.available(["momonga", "kurimanju"]).has("kurimanju"), "visitors excluded")
	var nodes := {}
	for node in base.paths.nodes:
		nodes[int(node.id)] = node.point
	var reached := {int(base.residents[0].home_node): true}
	var changed := true
	while changed:
		changed = false
		for edge in base.paths.edges:
			if reached.has(int(edge[0])) and not reached.has(int(edge[1])):
				reached[int(edge[1])] = true
				changed = true
			if reached.has(int(edge[1])) and not reached.has(int(edge[0])):
				reached[int(edge[0])] = true
				changed = true
	var used_nodes := {}
	var walks := roster.catalog()
	for resident in base.residents:
		check(walks.get(resident.id) == resident.walk, resident.id + " walk")
		used_nodes[int(resident.home_node)] = true
	for resident in additions.residents:
		var id: String = resident.id
		var home_node := int(resident.home_node)
		check(walks.get(id) == resident.walk and FileAccess.file_exists(resident.walk), id + " walk")
		check(nodes.has(home_node) and reached.has(home_node) and not used_nodes.has(home_node) and nodes.get(home_node) == resident.home, id + " reachable distinct graph point")
		used_nodes[home_node] = true
		check(resident.home[0] >= 0 and resident.home[0] < 1440 and resident.home[1] >= 0 and resident.home[1] < 810, id + " in world bounds")
		check(additions.visual_assets.has(resident.home_visual.asset) and FileAccess.file_exists(additions.visual_assets[resident.home_visual.asset]), id + " resting spot")
		check(resident.speed > 0 and resident.preference in ["work", "rest", "eat"], id + " speed and preference")
		var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(resident.action_index))
		for clip in resident.action_clip_ids:
			var path := "%s/action.json" % clip
			check(index.clips.has(path) and FileAccess.file_exists(resident.action_index.get_base_dir().path_join(path)), id + " clip " + String(clip))
		check(not roster.available().has(id) and not roster.admit(id, id), id + " defaults to one resident")
	check(roster.available().is_empty(), "all cast already resident")
	print("IDLE ROSTER ADDITIONS: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
