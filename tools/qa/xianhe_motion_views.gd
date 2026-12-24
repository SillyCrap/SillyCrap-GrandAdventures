extends SceneTree
func _initialize():call_deferred("run")
func run():
 var id="shadow_wing_crane_xianhe"
 var path="res://assets/models/dimension_capture/beasts/"+id+"/rig/"+id+"_motion.gltf"
 var actor=(load(path) as PackedScene).instantiate()
 root.add_child(actor)
 var mesh=actor.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
 var ap=actor.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
 var b=mesh.global_transform*mesh.get_aabb()
 var center=b.get_center();var radius=b.size.length()
 var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#293744");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color.WHITE;env.environment.ambient_light_energy=.6;root.add_child(env)
 var light:=DirectionalLight3D.new();light.rotation_degrees=Vector3(-35,-35,0);light.light_energy=1.5;root.add_child(light)
 var light2:=DirectionalLight3D.new();light2.rotation_degrees=Vector3(-45,160,0);light2.light_energy=0.65;root.add_child(light2)
 var camera:=Camera3D.new();root.add_child(camera);camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=radius*.92;camera.current=true
 var failure=0
 for clip in ["Xianhe — Suspended Wingbeat","Xianhe — Watchful Neck Scan"]:
  for fraction in [.25,.75]:
   ap.play(clip);ap.seek(ap.get_animation(clip).length*fraction,true);ap.pause()
   for view in ["side","rear"]:
    var direction=Vector3(-1.8,.15,.2) if view=="side" else Vector3(-.9,.5,-1.8)
    camera.position=center+direction.normalized()*radius*1.65;camera.look_at(center)
    await process_frame;await process_frame;await RenderingServer.frame_post_draw
    var f="res://"+id+"_"+clip.replace(" ","_")+"_"+str(fraction)+"_"+view+".png"
    if root.get_texture().get_image().save_png(f)!=OK:failure+=1
    print("NATIVE VIEW ",f)
 quit(failure)
