extends SceneTree

# Authored game examples, sampled independently of the player's saves and work.
const Rules := preload("res://scripts/rules/idle_qwen_rules.gd")
const Relationships := preload("res://scripts/idle_game/idle_relationships.gd")
const Passer := preload("res://scripts/idle_game/idle_market_neighbor.gd")
const INTERESTS := {
	"chiikawa": ["meadow_rest", "friend", "explore_walk", "work"],
	"hachiware": ["friend", "river_lookout", "explore_walk", "labor_scout"],
	"usagi": ["field_roam", "labor_scout", "friend", "event_walk", "explore_walk"],
	"momonga": ["friend", "east_walk", "field_roam", "event_walk"],
	"kani": ["east_walk", "friend", "meadow_rest", "work"],
	"kurimanju": ["river_lookout", "meadow_rest", "friend", "southeast_rest", "east_walk"],
	"rakko": ["labor_scout", "forest_observe", "friend", "event_walk", "east_walk"],
	"shisa": ["work", "river_lookout", "explore_walk", "friend"],
}
const FAVORED_STOPS := [[5404, 84, 95], [11, 52, 14, 56], [5212, 5215, 20, 4]]


func _resident(id: String, i: int, peer: String) -> Dictionary:
	var favored: Array = INTERESTS[id]
	var target: String = favored[i % favored.size()]
	var meal := i % 9 == 4
	var tired := i % 9 == 7
	if meal:
		target = "eat"
	elif tired:
		target = ["meadow_rest", "southeast_rest", "rest", "home", "river_lookout"].pick_random()
	var actions: Array[String] = [target]
	var pool := Rules.LABELS.keys()
	pool.shuffle()
	var count := randi_range(3, 5)
	for option: String in pool:
		if option == target or (id == "kurimanju" and option == "labor_scout"):
			continue
		if option == "eat" and not meal or option in Rules.REST_SPOTS and target in Rules.REST_SPOTS:
			continue
		if option in favored and favored.find(option) < favored.find(target):
			continue
		actions.append(option)
		if actions.size() == count:
			break
	actions.shuffle()
	var prev := ["east_walk", "work", "field_roam", "explore_walk", "event_walk"]
	prev = prev.filter(func(action): return action not in actions)
	var state := {"id": id, "action": prev.front() if prev else "study", "recent": prev.slice(0, 2),
		"last_meal_at": 300.0 - (randf_range(140, 160) if meal else randf_range(0, 95)),
		"last_rest_at": 300.0 - (randf_range(181, 210) if tired else randf_range(4, 126))}
	var prompt := Rules.prompt(state, actions, ["day", "morning"].pick_random(), peer, i % 7, 300)
	return {"role": id, "prompt": prompt, "actions": actions, "answer": target}


func _passer(index: int, i: int) -> Dictionary:
	var mob := Passer.new()
	mob.role = "mob/%d" % (index + 1)
	mob.model = Passer.MODELS[index]
	var favored: Array = FAVORED_STOPS[index]
	var target: int = favored[i % favored.size()]
	var roads := Passer.PLACES.keys()
	roads.shuffle()
	var options: Array[Dictionary] = [{"id": target, "nearby": 0, "distance": randf_range(130, 370)}]
	var count := randi_range(3, 5)
	for stop in roads:
		if stop not in favored:
			options.append({"id": stop, "nearby": randi_range(0, 2), "distance": randf_range(120, 490)})
		if options.size() == count:
			break
	options.shuffle()
	var prompt := mob._prompt(options, {"period":"day", "raining":false}, [])
	var example := {"role": mob.role, "prompt":prompt, "actions":options.map(func(o): return str(o.id)), "answer":str(target)}
	mob.sprite.free()
	mob.free()
	return example


# An occasional outing after a break. Otherwise these four roles see the
# ticket only as a negative example. The same cooldown still applies in play.
func _after_break(id: String) -> Dictionary:
	var state := {"id": id, "action": "meadow_rest", "recent": ["meadow_rest", "friend"],
		"last_meal_at": 300.0 - randf_range(15, 68), "last_rest_at": 300.0}
	var actions: Array[String] = ["labor_scout", "work", "event_walk", "explore_walk", "east_walk"]
	actions.shuffle()
	var prompt := Rules.prompt(state, actions, ["day", "morning"].pick_random(), "", 0, 300)
	return {"role":id, "prompt":prompt, "actions":actions, "answer":"labor_scout", "split":"train"}


func _initialize() -> void:
	var relationships := Relationships.new()
	var companions := {}
	for id: String in INTERESTS:
		companions[id] = INTERESTS.keys().filter(func(other): return relationships.can_invite(id, other, "friend"))
		if companions[id].is_empty():
			push_error("No eligible companion for " + id)
			quit(1)
			return
	var output := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	for split in ["train", "test"]:
		seed(9872 if split == "train" else 34823)
		var visits := {}
		for i in (40 if split == "train" else 12):
			for id in INTERESTS:
				# A meal or a nap can replace a visit. Rotate only after a
				# positive example so no permitted companion gets skipped.
				var peers: Array = companions[id]
				var count: int = visits.get(id, 0)
				var item := _resident(id, i, peers[count % peers.size()])
				if item.answer == "friend":
					visits[id] = count + 1
				item.split = split
				output.store_line(JSON.stringify(item))
			for n in Passer.MODELS.size():
				var item := _passer(n, i)
				item.split = split
				output.store_line(JSON.stringify(item))
	seed(92194)
	for id in ["chiikawa", "shisa", "kani", "momonga"]:
		for i in (5 if id == "chiikawa" else 3):
			output.store_line(JSON.stringify(_after_break(id)))
	output.close()
	quit()
