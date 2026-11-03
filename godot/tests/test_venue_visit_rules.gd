extends SceneTree

# Scene-free unit tests for scripts/rules/venue_visit_rules.gd with the ramen entry of data/venues.json
# (same expectations as the former test_ramen_visit_rules.gd) and the definition checks.
const Rules := preload("res://scripts/rules/venue_visit_rules.gd")
var failures := 0


func _eq(label: String, got: Variant, want: Variant) -> void:
	if got != want:
		failures += 1
		push_error("VENUE RULES FAIL %s: got %s want %s" % [label, str(got), str(want)])


func _initialize() -> void:
	var venues: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/venues.json")).venues
	_eq("game data venues", venues.map(func(venue): return venue.id), ["ramen", "pochette", "home_sleep"])
	var ramen: Dictionary = venues[0]
	# Ramen numbers (were constants of ramen_visit_rules.gd).
	_eq("ramen cap", ramen.max_guests, 3.0)
	_eq("ramen check", ramen.check_seconds, 5.0)
	_eq("ramen chance", ramen.chance, 0.25)
	_eq("ramen gap", ramen.depart_gap_seconds, 30.0)
	_eq("ramen cooldown", ramen.actor_cooldown_seconds, 120.0)
	_eq("ramen walk timeout", ramen.walk_timeout_seconds, 45.0)
	_eq("ramen seats", ramen.interior.seats.size(), 8)
	_eq("room below cap", Rules.has_room(ramen, 2, 8), true)
	_eq("cap 3", Rules.has_room(ramen, 3, 8), false)
	_eq("seats bound the cap", Rules.has_room(ramen, 1, 1), false)
	_eq("depart ok", Rules.should_depart(ramen, ramen.depart_gap_seconds, INF, 0.0), true)
	_eq("depart gap", Rules.should_depart(ramen, ramen.depart_gap_seconds - 0.1, INF, 0.0), false)
	_eq("actor cooldown", Rules.should_depart(ramen, INF, ramen.actor_cooldown_seconds - 0.1, 0.0), false)
	_eq("chance miss", Rules.should_depart(ramen, INF, INF, ramen.chance), false)
	_eq("seat first free", Rules.pick_seat([0, 1], 3, 0.0), 2)
	_eq("seat skips taken", Rules.pick_seat([1], 3, 0.99), 2)
	_eq("seat full", Rules.pick_seat([0, 1, 2], 3, 0.5), -1)
	_eq("guest never visited first", Rules.pick_guest([{"index": 4, "last_visit_s": 10.0}, {"index": 2, "last_visit_s": -INF}]), 2)
	_eq("guest least recent", Rules.pick_guest([{"index": 4, "last_visit_s": 10.0}, {"index": 2, "last_visit_s": 50.0}]), 4)
	_eq("guest none", Rules.pick_guest([]), -1)
	_eq("stay min", Rules.stay_seconds(ramen, 0.0), 20.0)
	_eq("stay max", Rules.stay_seconds(ramen, 1.0), 40.0)
	# Definition checks: ramen runs; unimplemented or broken definitions are named.
	_eq("ramen valid", Rules.validate(ramen), "")
	var browse := ramen.duplicate(true)
	browse.mode = "browse"
	_eq("browse implemented", Rules.validate(browse), "")
	# Browse (pochette): no interior needed, the cap is its spot count, its own stay range.
	var pochette: Dictionary = venues[1]
	_eq("pochette valid", Rules.validate(pochette), "")
	_eq("pochette is browse without interior", [pochette.mode, pochette.has("interior")], ["browse", false])
	_eq("browse spots = cap", Rules.spots(pochette), 1)
	_eq("enter spots = seats", Rules.spots(ramen), 8)
	_eq("browse cap 1", Rules.has_room(pochette, 1, Rules.spots(pochette)), false)
	_eq("browse room", Rules.has_room(pochette, 0, Rules.spots(pochette)), true)
	_eq("browse stay min", Rules.stay_seconds(pochette, 0.0), 8.0)
	_eq("browse stay max", Rules.stay_seconds(pochette, 1.0), 15.0)
	var no_room := ramen.duplicate(true)
	no_room.erase("interior")
	_eq("enter needs interior", Rules.validate(no_room), "missing field interior")
	var nap := ramen.duplicate(true)
	nap.trigger = "long_rest"
	# long_rest (home_sleep): a fixed door, an interior or a mode other than enter is refused; the game entry runs.
	_eq("long_rest needs character_home", Rules.validate(nap), "trigger long_rest needs entrance character_home")
	nap.entrance = "character_home"
	_eq("long_rest has no interior yet", Rules.validate(nap), "trigger long_rest has no interior yet")
	var home: Dictionary = venues[2]
	_eq("home_sleep game entry runs", Rules.validate(home), "")
	var browse_home := home.duplicate(true)
	browse_home.mode = "browse"
	_eq("long_rest needs enter", Rules.validate(browse_home), "trigger long_rest needs mode enter")
	var no_entrance := home.duplicate(true)
	no_entrance.erase("entrance")
	_eq("long_rest needs entrance", Rules.validate(no_entrance), "missing field entrance")
	var named_roam := ramen.duplicate(true)
	named_roam.entrance = "character_home"
	_eq("roam needs a fixed door", Rules.validate(named_roam), "entrance and stay_seconds need two numbers")
	var odd := ramen.duplicate(true)
	odd.mode = "teleport"
	_eq("unknown mode", Rules.validate(odd), "unknown mode teleport")
	var missing := ramen.duplicate(true)
	missing.erase("chance")
	_eq("missing field", Rules.validate(missing), "missing field chance")
	var no_seats := ramen.duplicate(true)
	no_seats.interior.seats = []
	_eq("no seats", Rules.validate(no_seats).is_empty(), false)
	# Each venue uses its own numbers: a second definition does not change ramen's.
	var other := ramen.duplicate(true)
	other.max_guests = 1
	other.chance = 1.0
	_eq("other cap 1", Rules.has_room(other, 1, 8), false)
	_eq("ramen cap unchanged", Rules.has_room(ramen, 1, 8), true)
	_eq("other always rolls", Rules.should_depart(other, INF, INF, 0.99), true)
	_eq("ramen chance unchanged", Rules.should_depart(ramen, INF, INF, 0.99), false)
	# Mob guests (guest_kinds "mob"): own cap 1 inside the venue cap, cast first, own roll and cooldowns.
	_eq("ramen and pochette take mobs", [Rules.guest_kinds(ramen), Rules.guest_kinds(pochette), Rules.guest_kinds(home)], [["cast", "mob"], ["cast", "mob"], ["cast"]])
	_eq("mob room when empty", Rules.has_mob_room(ramen, 0, 0, 8), true)
	_eq("mob cap 1", Rules.has_mob_room(ramen, 0, 1, 8), false)
	_eq("mob fills what the cast leaves", Rules.has_mob_room(ramen, 2, 0, 8), true)
	_eq("cast + mob within the venue cap", Rules.has_mob_room(ramen, 3, 0, 8), false)
	_eq("seats bound mobs too", Rules.has_mob_room(ramen, 1, 0, 1), false)
	_eq("pochette mob only without a cast guest", [Rules.has_mob_room(pochette, 0, 0, Rules.spots(pochette)), Rules.has_mob_room(pochette, 1, 0, Rules.spots(pochette))], [true, false])
	_eq("no mob kind, no mob room", Rules.has_mob_room(home, 0, 0, 8), false)
	_eq("mob depart ok", Rules.should_mob_depart(ramen, ramen.mob_gap_seconds, INF, 0.0), true)
	_eq("mob gap", Rules.should_mob_depart(ramen, ramen.mob_gap_seconds - 0.1, INF, 0.0), false)
	_eq("mob cooldown", Rules.should_mob_depart(ramen, INF, ramen.mob_cooldown_seconds - 0.1, 0.0), false)
	_eq("mob chance miss", Rules.should_mob_depart(ramen, INF, INF, ramen.mob_chance), false)
	var mob_broken := ramen.duplicate(true)
	mob_broken.erase("mob_entrances")
	_eq("mob needs its spots", Rules.validate(mob_broken), "missing field mob_entrances")
	mob_broken = ramen.duplicate(true)
	mob_broken.max_mob_guests = 4
	_eq("mob cap inside venue cap", Rules.validate(mob_broken), "max_mob_guests must be 1..max_guests")
	mob_broken.max_mob_guests = 2
	_eq("one spot per mob", Rules.validate(mob_broken), "mob_entrances needs one [x, y] per mob guest")
	mob_broken = ramen.duplicate(true)
	mob_broken.guest_kinds = ["cast", "ghost"]
	_eq("unknown guest kind", Rules.validate(mob_broken).begins_with("guest_kinds"), true)
	var cast_only := ramen.duplicate(true)
	cast_only.erase("guest_kinds")
	for key in Rules.REQUIRED_MOB:
		cast_only.erase(key)
	_eq("cast only needs no mob fields", Rules.validate(cast_only), "")
	# mob_clip names an animation of the default resident art; its frames are 160 px cells with feet on the shared
	# pivot row (bottom of the gray idle frame), so the eating mob neither jumps nor shrinks against idle.
	var art: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/ambient_villagers.json")).art
	_eq("ramen mob clip", ramen.get("mob_clip", ""), "eat_S")
	_eq("pochette has no mob clip", venues[1].has("mob_clip"), false)
	var idle := Image.new()
	idle.load_png_from_buffer(FileAccess.get_file_as_bytes(String(art.animations.idle_S[0])))
	for path in art.animations.get(String(ramen.get("mob_clip", "")), []):
		var frame := Image.new()
		_eq("eat frame loads %s" % path, frame.load_png_from_buffer(FileAccess.get_file_as_bytes(String(path))), OK)
		_eq("eat frame size %s" % path, frame.get_size(), Vector2i(160, 160))
		_eq("eat frame feet %s" % path, frame.get_used_rect().end.y, idle.get_used_rect().end.y)
	_eq("eat clip frames", art.animations.get("eat_S", []).size() >= 4, true)
	if failures > 0:
		quit(1)
		return
	print("VENUE VISIT RULES PASS")
	quit(0)
