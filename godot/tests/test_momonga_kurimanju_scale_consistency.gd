extends SceneTree

func _initialize() -> void:
 call_deferred("_run")

# The white face excludes Momonga's blue tail; Kurimanju uses its cream face.
func _head_width(image: Image, momonga: bool) -> int:
 var widest := 0
 for y in range(48, 105):
  var run := 0
  for x in range(30, 130):
   var p := image.get_pixel(x, y)
   var face := p.a > 0.5 and (p.r > 225.0/255.0 and p.g > 225.0/255.0 and p.b > 225.0/255.0 and absf(p.r-p.b) < 12.0/255.0 if momonga else p.r > 185.0/255.0 and p.g > 125.0/255.0 and p.r-p.b > 15.0/255.0)
   run = run + 1 if face else 0
   widest = maxi(widest, run)
 return widest

func _run() -> void:
 var main = load("res://scenes/main.tscn").instantiate()
 root.add_child(main)
 var world = main.get_node("World")
 world.live_bridge.set_process(false)
 for frame in range(5): await physics_frame
 world.set_process(false)
 world.cast.set_process(false)
 for controller in world.controllers: controller.set_process(false)
 var checked := 0
 for i in [3, 4]:
  var actor = world.agents[i]
  actor.set_physics_process(false)
  for live in [false, true]:
   if live: world.cast.apply_codex_pet_walk_art(i)
   for animation in actor.sprite.sprite_frames.get_animation_names():
    if not animation.begins_with("clip_"): continue
    actor.sprite.play(animation)
    var scale: Vector2 = actor._base_sprite_scale()
    if not is_equal_approx(scale.x, scale.y):
     push_error("Nonuniform scale: %s" % animation); quit(1); return
    if animation.contains("sleep") or animation.contains("signature_reaction") and i == 3:
     var fixed_scale := 77.0 / (80.0 if i == 3 else 82.0)
     if not is_equal_approx(scale.x, fixed_scale):
      push_error("Compressed or side pose scale changed: %s" % animation); quit(1); return
     continue
    var widths: Array[float] = []
    for frame in actor.sprite.sprite_frames.get_frame_count(animation):
     var image: Image = actor.sprite.sprite_frames.get_frame_texture(animation, frame).get_image()
     widths.append(float(_head_width(image, i == 3)) * scale.x)
    widths.sort()
    var middle := widths.size() / 2
    var median := widths[middle] if widths.size() % 2 else (widths[middle-1] + widths[middle]) / 2.0
    var target := 59.675 if i == 3 else 67.61
    if absf(median - target) > 0.6:
     push_error("Head width %s live=%s measured=%.2f target=%.2f" % [animation, live, median, target]); quit(1); return
    checked += 1
 # 90 since 2026-11-03: momonga sticker_work and qualification_exam use their own clips, so context_studying/sticker.json and exam.json left index.json.
 if checked != 90:
  push_error("Unexpected action clip coverage: %d" % checked); quit(1); return
 print("MOMONGA/KURIMANJU ACTION SCALE PASS: %d startup/live clips, all rendered frames, uniform clip scales" % checked)
 quit()
