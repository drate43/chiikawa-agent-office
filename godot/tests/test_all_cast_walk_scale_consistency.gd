extends SceneTree

func _initialize() -> void:
 call_deferred("_run")

func _run() -> void:
 var main = load("res://scenes/main.tscn").instantiate()
 root.add_child(main)
 var world = main.get_node("World")
 world.live_bridge.set_process(false)
 for frame in range(5): await physics_frame
 world.set_process(false)
 world.cast.set_process(false)
 for controller in world.controllers: controller.set_process(false)
 var targets := {"chiikawa": 74.0, "hachiware": 77.0, "usagi": 62.3, "momonga": 59.7, "kurimanju": 67.6, "rakko": 66.5, "shisa": 65.3, "kani": 57.8}
 var checked := 0
 for index in range(world.agents.size()):
  var actor = world.agents[index]
  actor.set_physics_process(false)
  var id := String(actor.behavior_profile.character_id)
  var starting_scale: float = actor.display_scale
  for live in [false, true]:
   if live: world.cast.apply_codex_pet_walk_art(index)
   if not is_equal_approx(actor.display_scale, starting_scale):
    push_error("Display scale changed on Live: " + id); quit(1); return
   for kind in ["idle", "walk"]:
    for direction in ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]:
     var animation: String = kind + "_" + direction
     if not actor.sprite.sprite_frames.has_animation(animation):
      push_error("Missing animation: %s %s" % [id, animation]); quit(1); return
     var widths: Array[float] = []
     for frame in range(actor.sprite.sprite_frames.get_frame_count(animation)):
      var image: Image = actor.sprite.sprite_frames.get_frame_texture(animation, frame).get_image()
      var width: float = world.cast._usagi_head_width(image) if id == "usagi" else world.cast._walk_head_width(image, id)
      widths.append(width * actor.display_scale)
     widths.sort()
     var median := widths[widths.size() / 2]
     var reference: float = targets[id]
     # Back-facing tail occlusion and a true side profile expose less face, not a smaller body.
     if id == "momonga" and direction == "N": reference = 39.5
     if id == "shisa" and direction in ["NE", "E", "SE", "SW", "W", "NW"]: reference = 55.2
     if absf(median - reference) > 8.0:
      push_error("Head width mismatch %s %s live=%s actual=%.1f target=%.1f" % [id, animation, live, median, reference]); quit(1); return
     if id == "shisa" and direction in ["NE", "E", "SE", "SW", "W", "NW"]:
      for frame in range(actor.sprite.sprite_frames.get_frame_count(animation)):
       var height: float = actor.sprite.sprite_frames.get_frame_texture(animation,frame).get_image().get_used_rect().size.y * actor.display_scale
       if height < 70.0 or height > 80.0:
        push_error("Shisa side body height changed: " + str(height)); quit(1); return
     checked += 1
 print("ALL CAST WALK SCALE PASS: %d startup/Live direction animations" % checked)
 quit()
