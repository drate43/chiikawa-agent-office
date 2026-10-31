extends SceneTree

func _initialize() -> void:
 call_deferred("_run")

func _head_width(image: Image) -> float:
 var widest := 0
 for y in range(64, 101):
  var width := 0
  for x in range(35, 125):
   if image.get_pixel(x,y).a > 0.5: width += 1
  widest = maxi(widest,width)
 return widest

func _run() -> void:
 var main=load("res://scenes/main.tscn").instantiate()
 root.add_child(main)
 var world=main.get_node("World")
 world.live_bridge.set_process(false)
 for frame in range(5): await physics_frame
 world.set_process(false)
 world.cast.set_process(false)
 for controller in world.controllers: controller.set_process(false)
 var actor=world.agents[2]
 actor.set_physics_process(false)
 for live in [false,true]:
  if live: world.cast.apply_codex_pet_walk_art(2)
  for animation in ["idle_S","idle_E","idle_W","idle_N","walk_S","walk_E","walk_W","walk_N","walk_NE","walk_NW","walk_SE","walk_SW","clip_grass_pull_S","clip_resting_S","clip_context_studying_S"]:
   var widths: Array[float]=[]
   actor.sprite.play(animation)
   for frame in range(actor.sprite.sprite_frames.get_frame_count(animation)):
    var image=actor.sprite.sprite_frames.get_frame_texture(animation,frame).get_image()
    widths.append(_head_width(image)*actor._base_sprite_scale().x)
   widths.sort()
   var median: float=widths[widths.size()/2]
   if median < 64.0 or median > 74.0:
    push_error("USAGI SCALE FAIL: %s live=%s head width=%f" %[animation,live,median]);quit(1);return
   if actor._base_sprite_scale().x != actor._base_sprite_scale().y:
    push_error("USAGI SCALE FAIL: anisotropic scale");quit(1);return
  actor.sprite.play("clip_context_sleeping_S")
  if not actor._base_sprite_scale().is_equal_approx(Vector2.ONE*actor.display_scale):
   push_error("USAGI SCALE FAIL: sleeping pose was forced to standing height");quit(1);return
 print("USAGI SCALE CONSISTENCY PASS: startup/Live direction groups and work poses retain outlined head widths 64-74px, uniform scales, sleeping unchanged")
 quit()
