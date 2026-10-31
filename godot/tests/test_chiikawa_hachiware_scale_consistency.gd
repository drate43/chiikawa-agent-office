extends SceneTree

const ActionClips = preload("res://scripts/action_clips.gd")

func _initialize() -> void:
 call_deferred("_run")

func _run() -> void:
 for character in ["chiikawa", "hachiware"]:
  var target := 74.0 if character == "chiikawa" else 77.0
  var clips = ActionClips.new(character)
  var index_path := "res://assets/candidates/%s_action_clips/index.json" % character
  var index = JSON.parse_string(FileAccess.get_file_as_string(index_path))
  var checked := 0
  for entry in index.clips:
   var path: String = index_path.get_base_dir().path_join(entry)
   var manifest = JSON.parse_string(FileAccess.get_file_as_string(path))
   var sheet_path: String = manifest.sheet_path
   if not sheet_path.begins_with("res://"):
    sheet_path = path.get_base_dir().path_join(sheet_path)
   if FileAccess.get_sha256(sheet_path) != manifest.sheet_sha256:
    push_error("Source hash mismatch: " + path); quit(1); return
   var animation_id: String = manifest.get("animation_id", manifest.action_id)
   if animation_id == "context_sleeping":
    if manifest.has("body_height"):
     push_error("Sleeping pose should retain its natural proportions: " + path); quit(1); return
    if character == "chiikawa":
     var image: Image = clips.frames.get_frame_texture("clip_context_sleeping_S", 0).get_image()
     var widest := 0
     for y in range(35, 71):
      var left := 128
      var right := -1
      for x in range(12, 87):
       if image.get_pixel(x, y).a > 0.5:
        left = mini(left, x); right = maxi(right, x)
      widest = maxi(widest, right - left + 1)
     if absf(widest * float(clips.display_scales["clip_context_sleeping_S"]) - 74.0) > 2.0:
      push_error("Chiikawa sleeping head width mismatch"); quit(1); return
    continue
   for direction in manifest.directions:
    var animation := "clip_%s_%s" % [animation_id, direction]
    if not clips.frames.has_animation(animation) or not clips.display_scales.has(animation):
     push_error("Missing normalized animation: " + animation); quit(1); return
    var scale: float = clips.display_scales[animation]
    var widths: Array[float] = []
    for frame in range(clips.frames.get_frame_count(animation)):
     var image: Image = clips.frames.get_frame_texture(animation, frame).get_image()
     var max_width := 0
     var end_y := 61 if character == "chiikawa" and animation_id == "receive_reward" else 71
     for y in range(35, end_y):
      var left := 128
      var right := -1
      for x in range(128):
       if image.get_pixel(x, y).a > 0.5:
        left = mini(left, x); right = maxi(right, x)
      max_width = maxi(max_width, right - left + 1)
     widths.append(max_width * scale)
    widths.sort()
    var median := widths[widths.size() / 2] if widths.size() % 2 == 1 else (widths[widths.size() / 2 - 1] + widths[widths.size() / 2]) / 2.0
    if absf(median - target) > 2.0:
     push_error("Head width mismatch: %s %s %.2f" % [character, animation, median]); quit(1); return
    checked += 1
  print("ACTION SCALE PASS: %s %d direction animations; source hashes verified" % [character, checked])
 var main = load("res://scenes/main.tscn").instantiate()
 root.add_child(main)
 var world = main.get_node("World")
 world.live_bridge.set_process(false)
 for frame in range(5): await physics_frame
 world.set_process(false)
 world.cast.set_process(false)
 for controller in world.controllers: controller.set_process(false)
 for actor_index in range(2):
  var actor = world.agents[actor_index]
  actor.set_physics_process(false)
  for live in [false, true]:
   if live: world.cast.apply_codex_pet_walk_art(actor_index)
   for animation in actor.clips.frames.get_animation_names():
    actor.sprite.play(animation)
    var scale: Vector2 = actor._base_sprite_scale()
    if not is_equal_approx(scale.x, scale.y):
     push_error("Non-uniform runtime scale: " + animation); quit(1); return
    if actor.clips.display_scales.has(animation):
     var expected: float = actor.clips.display_scales[animation]
     if not is_equal_approx(scale.x, expected):
      push_error("Runtime scale not applied: " + animation); quit(1); return
    elif animation == "clip_context_sleeping_S" and not is_equal_approx(scale.x, actor.display_scale):
     push_error("Sleeping pose unexpectedly forced to standing height"); quit(1); return
 print("ACTION RUNTIME SCALE PASS: both characters, startup and Live")
 quit()
