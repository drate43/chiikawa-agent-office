extends SceneTree
## Run with a graphical display and an absolute output directory after --.
const Resident := preload("res://scripts/idle_game/idle_resident.gd")
const Catalog := preload("res://scripts/idle_game/idle_resident_habit_catalog.gd")
const Habits := preload("res://scripts/idle_game/idle_resident_habits.gd")
const DIRECTIONS := [Vector2.UP, Vector2(1,-1), Vector2.RIGHT, Vector2.ONE, Vector2.DOWN,
	Vector2(-1,1), Vector2.LEFT, Vector2(-1,-1)]
var actors: Array = []
var habits: Array = []
var viewport := SubViewport.new()

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		push_error("Pass an output directory after -- and use a graphical renderer.")
		quit(2)
		return
	var out := args[0]
	var playback := args.has("playback")
	DirAccess.make_dir_recursive_absolute(out)
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/village.json"))
	var extra: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/roster_additions.json"))
	viewport.size = Vector2i(1152, 576)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var camera := Camera2D.new()
	camera.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	camera.zoom = Vector2.ONE * 1.85
	viewport.add_child(camera)
	var metadata := []
	for definition: Dictionary in base.residents + extra.residents:
		var actor := Resident.new()
		viewport.add_child(actor)
		actor.configure(definition.id, definition.name, definition.walk,
			base.action_clip_ids + definition.action_clip_ids, definition.get("side_walk", {}))
		var n := actors.size()
		actor.position = Vector2(80 + 160 * (n % 4), 145 + 160 * floori(n / 4.0))
		actors.append(actor)
		habits.append(Habits.new())
	for state in ["idle", "N","NE","E","SE","S","SW","W","NW","sleep","work","work_hard","habit","labor_scout","idle_return"]:
		for i in actors.size():
			var actor = actors[i]
			if state == "habit":
				habits[i]._start(actor, {"id":actor.character_id,"phase":"act","action":"rest","goal_id":0},
					Catalog.HABITS[actor.character_id], 0.0)
			else:
				habits[i].cancel(actor.character_id)
				var d := ["N","NE","E","SE","S","SW","W","NW"].find(state)
				var action: String = "idle" if state == "idle_return" else state
				actor.play_action("walk" if d >= 0 else action, DIRECTIONS[d] if d >= 0 else Vector2.DOWN)
			var anim: String = actor.sprite.animation
			metadata.append([state, actor.character_id, anim, actor.sprite.sprite_frames.get_frame_count(anim)])
		var elapsed := 0.0
		for sample in (16 if playback else 4):
			for i in actors.size():
				var actor = actors[i]
				if state == "habit":
					var beats: Array = Catalog.HABITS[actor.character_id].beats
					var beat := floori(sample * beats.size() / 4.0)
					if playback:
						beat = 0
						var start := 0.0
						while beat < beats.size() - 1 and start + float(beats[beat][2]) <= elapsed:
							start += float(beats[beat][2])
							beat += 1
					habits[i]._present(beat)
				elif not playback:
					var sprite: AnimatedSprite2D = actor.sprite
					sprite.set_frame_and_progress(floori(sample * sprite.sprite_frames.get_frame_count(sprite.animation) / 4.0), 0.0)
			for tick in (4 if playback else 2):
				await process_frame
				elapsed += root.get_process_delta_time()
			RenderingServer.force_draw(false)
			var rendered := viewport.get_texture().get_image()
			if rendered.save_png(out.path_join("%s_%d.png" % [state,sample])) != OK:
				quit(1)
				return
	FileAccess.open(out.path_join("clips.json"),FileAccess.WRITE).store_string(JSON.stringify(metadata,"  "))
	quit()
