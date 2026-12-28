extends SceneTree
func _initialize():call_deferred("run")
func run():
 var d=load("res://dungeons/cauldron_of_reincarnation.tscn").instantiate();root.add_child(d)
 var camera=Camera3D.new();root.add_child(camera);camera.current=true;camera.fov=78
 var folder=OS.get_cmdline_user_args()[0]
 # Unsolved real native entry. No interaction shortcuts, grants or receipt.
 camera.position=Vector3(0,1.85,2.2);camera.look_at(Vector3(0,2.55,14))
 for i in range(20):await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(folder+"/cauldron-native-player.png")
 # Explicit solved visual snapshot for art, independent of gameplay QA.
 for c in d._channels:c.show()
 d._gate.position.y=4.5
 camera.position=Vector3(0,7.0,-1.5);camera.look_at(Vector3(0,3.6,14))
 for i in range(20):await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(folder+"/cauldron-native-overview.png")
 camera.position=Vector3(-9.,3.0,8.5);camera.look_at(Vector3(0.,2.5,14.0));camera.fov=70
 for i in range(20):await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(folder+"/cauldron-native-side.png")
 print("Native screenshot capture complete: exact current authoring scene; solved view is explicit review state, no receipt.")
 d.queue_free();camera.queue_free()
 for i in range(3):await process_frame
 quit()
