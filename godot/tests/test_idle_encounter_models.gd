extends SceneTree

const Adapter := preload("res://scripts/idle_game/idle_world_event_adapter.gd")
const Dream := preload("res://scripts/idle_game/idle_elephant_dream.gd")
const MemoryArt := preload("res://scripts/idle_game/idle_memory_art.gd")
const Pool := preload("res://scripts/idle_game/idle_event_creature_pool.gd")
const Village := preload("res://data/idle_game/village.json")
const DIRECTORY := "res://assets/candidates/v2_encounter_models/"
const GROUPS := {
	"moss_pebble": ["X13", "X25", "X28", "W03", "W06"],
	"wild_beast": ["V30"],
	"anoko": ["X14", "X27", "X30", "W01", "W05"],
	"bug": ["X22", "X26", "X29", "W02", "W04", "W16"],
	"dekatsuyo": ["X15", "W09"], "mask": ["X16", "W07"], "ode": ["X17", "W10"],
	"goblin_group": ["X18", "W11", "W17"], "star_trio": ["X19", "W12"], "kabuto": ["X20", "W08"],
	"yamanba": ["X21", "W13"], "kendama": ["X23", "W14"], "elephant": ["X24", "W15"],
}
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("ENCOUNTER MODELS FAIL: " + message)


func _run() -> void:
	var catalog := {"events": []}
	var by_id := {}
	for path: String in ["res://data/world_events.json", "res://data/idle_game/expanded_world_events.json",
			"res://data/idle_game/wildlife_world_events.json"]:
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		for event: Dictionary in data.events:
			if event.has("creature"):
				catalog.events.append(event)
				by_id[event.id] = event
	var pool := Pool.new()
	var host := Node2D.new()
	root.add_child(host)
	pool.configure(catalog, host)
	var events := 0
	for key: String in GROUPS:
		var path := DIRECTORY + key + ".png"
		var first: Dictionary = by_id[GROUPS[key][0]].creature.sheet
		for id: String in GROUPS[key]:
			var event: Dictionary = by_id[id]
			_check(event.creature.sheet == first and first.path == path, id + " uses the assigned sheet")
			_check(event.get("practice_only", false) == (key in ["moss_pebble", "wild_beast"]), id + " practice gate")
			events += 1
		var portrait := pool.portrait(GROUPS[key][0]) as AtlasTexture
		_check(portrait != null and portrait.region == Rect2(0, 0, 320, 320), key + " guide shows one frame")
		_check_frames(key, first)
	var chicken: Dictionary = by_id.X18.creature.sheet.duplicate(true)
	chicken.erase("walk_path")
	chicken.path = DIRECTORY + "goblin_chicken.png"
	_check_frames("goblin_chicken", chicken)
	_check(events == 36, "all encounter definitions")
	_check_album_and_dream()
	host.free()
	print("IDLE ENCOUNTER MODELS: %d models / %d events / %d failures" % [GROUPS.size(), events, failures])
	quit(1 if failures else 0)


func _check_frames(key: String, sheet: Dictionary) -> void:
	var actor := Adapter.new()._sheet(sheet)
	_check(actor != null and actor.is_playing(), key + " renders in the event adapter")
	if actor == null:
		return
	var frames := actor.sprite_frames
	_check(frames.get_frame_count("default") == 8 and frames.get_animation_speed("default") == 6,
		key + " eight-frame cycle at six frames per second")
	if key == "goblin_group":
		_check(frames.has_animation("walk") and frames.get_frame_count("walk") == 8, "quartet has a separate walk")
		_check_strip(key, frames, "walk", sheet)
	_check_strip(key, frames, "default", sheet)
	actor.free()


func _check_strip(key: String, frames: SpriteFrames, animation: String, sheet: Dictionary) -> void:
	var seen := {}
	for i in frames.get_frame_count(animation):
		var frame := frames.get_frame_texture(animation, i) as AtlasTexture
		_check(frame.region == Rect2(i * 320, 0, 320, 320), key + " atlas cell " + str(i))
		var pixels := frame.get_image()
		var bounds := pixels.get_used_rect()
		_check(bounds.has_area() and bounds.position.x > 0 and bounds.end.x < 320 and bounds.position.y > 0
			and absi(bounds.end.y - 1 - int(sheet.foot_pivot[1])) <= 2, key + " uncropped and grounded")
		seen[hash(pixels.get_data())] = true
	_check(seen.size() == 8, key + " distinct poses " + animation)


func _check_album_and_dream() -> void:
	var art := MemoryArt.new()
	art.show_scene("anoko_recall", [], {}, true)
	var found := false
	for layer: TextureRect in art.get_children():
		var frame := layer.texture as AtlasTexture
		if frame != null and frame.atlas.resource_path == DIRECTORY + "anoko.png":
			found = frame.region == Rect2(0, 0, 320, 320)
	_check(found, "the album crops the first Anoko frame")
	art.free()
	var dream := Dream.new()
	dream.texture = load(Village.data.visual_assets.nightmare_elephant)
	_check(dream.texture.resource_path == DIRECTORY + "elephant.png", "dream shares the visitor sheet")
	dream.tick(0.0, true, true)
	for i in 9:
		_check(dream.frame_region() == Rect2(i % 8 * 320, 0, 320, 320), "dream animation frame " + str(i))
		dream.tick(0.17, true, true)
	dream.tick(Dream.DURATION, true, true)
	_check(not dream.visible, "dream fades out at its own deadline")
	dream.free()
