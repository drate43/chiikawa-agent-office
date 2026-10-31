extends SceneTree
func _initialize() -> void:
 call_deferred("_run")
func _run() -> void:
 if DisplayServer.get_name()=="headless": quit(1);return
 root.size=Vector2i(1000,720)
 DisplayServer.window_set_size(root.size)
 var main=load("res://scenes/main.tscn").instantiate()
 root.add_child(main)
 var world=main.get_node("World")
 world.live_bridge.set_process(false)
 for frame in range(5): await physics_frame
 world.set_process(false)
 world.cast.set_process(false)
 for actor in world.agents: actor.set_physics_process(false)
 for controller in world.controllers: controller.set_process(false)
 world.cast.apply_codex_pet_walk_art(2)
 var actor=world.agents[2]
 main.visible=false
 var canvas=CanvasLayer.new();canvas.layer=100;root.add_child(canvas)
 var backdrop=ColorRect.new();backdrop.color=Color("#dceacb");backdrop.size=Vector2(1000,720);canvas.add_child(backdrop)
 var choices=["idle_S","walk_E","walk_W","walk_N","clip_grass_pull_S","clip_eating_S","clip_context_studying_S","clip_resting_S","clip_codex_surprised_S","clip_celebrating_S","clip_receive_reward_S","clip_context_sleeping_S"]
 for i in range(choices.size()):
  var animation=choices[i]
  actor.sprite.play(animation)
  var sprite=AnimatedSprite2D.new();sprite.sprite_frames=actor.sprite.sprite_frames;sprite.scale=actor._base_sprite_scale();sprite.position=Vector2(125+(i%4)*250,195+(i/4)*230)+actor._base_sprite_position();canvas.add_child(sprite);sprite.play(animation)
  var label=Label.new();label.text=String(animation).replace("clip_","");label.position=Vector2(35+(i%4)*250,205+(i/4)*230);label.add_theme_color_override("font_color",Color("#263426"));canvas.add_child(label)
 main.queue_free()
 for frame in range(120): await process_frame
 RenderingServer.force_draw()
 var path="res://../docs/images/captures/characters/usagi/usagi-scale-consistency-20261028.png"
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path).get_base_dir())
 root.get_texture().get_image().save_png(ProjectSettings.globalize_path(path))
 print("USAGI SCALE GUI PASS: 12 actual runtime poses played together")
 quit()
