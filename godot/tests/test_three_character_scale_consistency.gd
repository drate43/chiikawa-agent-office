extends SceneTree

const TARGETS := {"rakko": 70.0 * 77.0 / 81.0, "shisa": 78.0 * 77.0 / 92.0, "kani": 63.0 * 77.0 / 84.0}

func _initialize() -> void:
 call_deferred("_run")

func _head_width(image: Image, animation: String, character: String) -> float:
 var maximum := 0
 var hunt_kani := character == "kani" and animation.contains("context_hunting")
 for y in range(51 if hunt_kani else 36, 96 if hunt_kani else 101):
  var first := 160
  var last := -1
  for x in range(21, 111 if hunt_kani else 139):
   var p := image.get_pixel(x, y)
   if p.a > 0.5 and p.r > 210.0 / 255.0 and p.g > 175.0 / 255.0 and p.b > 145.0 / 255.0 and maxf(p.r, maxf(p.g, p.b)) - minf(p.r, minf(p.g, p.b)) < 90.0 / 255.0:
    first = mini(first, x)
    last = maxi(last, x)
  if last >= first: maximum = maxi(maximum, last - first + 1)
 return maximum

func _run() -> void:
 var main = load("res://scenes/main.tscn").instantiate()
 root.add_child(main)
 var world = main.get_node("World")
 world.live_bridge.set_process(false)
 for i in range(5): await physics_frame
 world.set_process(false)
 world.cast.set_process(false)
 for controller in world.controllers: controller.set_process(false)
 var checked := 0
 for index in [5, 6, 7]:
  var actor = world.agents[index]
  actor.set_physics_process(false)
  var character := String(actor.behavior_profile.character_id)
  for animation in actor.clips.frames.get_animation_names():
   if String(animation).contains("context_sleeping"): continue
   var widths: Array[float] = []
   actor.sprite.play(animation)
   var scale: Vector2 = actor._base_sprite_scale()
   if not is_equal_approx(scale.x, scale.y):
    push_error("nonuniform scale: " + String(animation)); quit(1); return
   for frame in range(actor.sprite.sprite_frames.get_frame_count(animation)):
    var image: Image = actor.sprite.sprite_frames.get_frame_texture(animation, frame).get_image()
    widths.append(_head_width(image, String(animation), character) * scale.x)
   widths.sort()
   var median: float = widths[widths.size() / 2]
   if absf(median - TARGETS[character]) > 5.0:
    push_error("%s %s width %f target %f" % [character, animation, median, TARGETS[character]]); quit(1); return
   checked += 1
  actor.sprite.play("clip_context_sleeping_S")
  var sleeping_scale: Vector2 = actor._base_sprite_scale()
  if not is_equal_approx(sleeping_scale.x, sleeping_scale.y):
   push_error("sleep scale is nonuniform: " + character); quit(1); return
  var image: Image = actor.sprite.sprite_frames.get_frame_texture("clip_context_sleeping_S", 0).get_image()
  var regions := {"rakko": Rect2i(28, 63, 67, 37), "shisa": Rect2i(36, 76, 55, 25), "kani": Rect2i(46, 71, 65, 31)}
  var region: Rect2i = regions[character]
  var max_width := 0
  for y in range(region.position.y, region.end.y):
   var first := 160
   var last := -1
   for x in range(region.position.x, region.end.x):
    var pixel := image.get_pixel(x, y)
    if pixel.a > 0.5 and pixel.r > 210.0 / 255.0 and pixel.g > 175.0 / 255.0 and pixel.b > 145.0 / 255.0 and maxf(pixel.r, maxf(pixel.g, pixel.b)) - minf(pixel.r, minf(pixel.g, pixel.b)) < 90.0 / 255.0:
     first = mini(first, x)
     last = maxi(last, x)
   if last >= first: max_width = maxi(max_width, last - first + 1)
  if absf(float(max_width) * sleeping_scale.x - TARGETS[character]) > 3.0:
   push_error("sleep head mismatch: " + character); quit(1); return
 print("THREE CHARACTER SCALE PASS: %d actual action animations; 3 sleeping head widths" % checked)
 quit()
