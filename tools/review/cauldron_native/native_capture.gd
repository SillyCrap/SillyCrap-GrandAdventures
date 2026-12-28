extends SceneTree
func _initialize():call_deferred("run")
func run():
 var d=load("res://dungeons/cauldron_of_reincarnation.tscn").instantiate();root.add_child(d)
 var camera=Camera3D.new();root.add_child(camera);camera.current=true;camera.fov=78;camera.environment=d.get_dungeon_camera_environment()
 var folder=OS.get_cmdline_user_args()[0]
 # Unsolved real native entry. No interaction shortcuts, grants or receipt.
 d.set_dungeon_breath(.7,0.)
 camera.position=Vector3(0,1.85,2.2);camera.look_at(Vector3(0,2.55,14))
 for i in range(5):
  RenderingServer.global_shader_parameter_set("liquid_now",float(i)*.24+3.8)
  await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(folder+"/cauldron-native-player.png")
 # Explicit solved visual snapshot for art, independent of gameplay QA.
 for c in d._channels:c.show()
 d._gate.position.y=4.5
 d.set_dungeon_breath(1.0,0.)
 camera.position=Vector3(0,7.0,-1.5);camera.look_at(Vector3(0,3.6,14))
 for i in range(5):
  RenderingServer.global_shader_parameter_set("liquid_now",float(i)*.24+8.0)
  await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(folder+"/cauldron-native-overview.png")
 d.set_dungeon_breath(.3,1.)
 camera.position=Vector3(-9.,3.0,8.5);camera.look_at(Vector3(0.,2.5,14.0));camera.fov=70
 for i in range(5):
  RenderingServer.global_shader_parameter_set("liquid_now",float(i)*.24+14.0)
  await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(folder+"/cauldron-native-side.png")
 print("Native screenshot capture complete: exact current authoring scene; solved view is explicit review state, no receipt.")
 d.queue_free();camera.queue_free()
 for i in range(3):await process_frame
 quit()
