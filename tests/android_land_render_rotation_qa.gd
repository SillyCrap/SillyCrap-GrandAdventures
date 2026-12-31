extends SceneTree
## Run with a real Compatibility display. Captures identical authored terrain
## geometry, sky/light, textures and camera pose before/after candidate routing.
var camera:Camera3D
var view:SubViewport
var center:Vector3
var files:=0

func _initialize()->void:
 call_deferred("_go")

func _capture(label:String,shot:int)->void:
 var a:=TAU*float(shot%6)/6.0
 camera.position=center+Vector3(cos(a)*16.0,8.0,sin(a)*16.0)
 camera.look_at(center)
 await process_frame
 await RenderingServer.frame_post_draw
 var im:=view.get_texture().get_image()
 var out:=OS.get_environment("DOT_LAND_QA_OUT")
 var dest:=out.path_join("%s-%d.png"%[label,shot])
 if im!=null and im.save_png(dest)==OK:files+=1
 print("CAPTURE ",label," ",shot," ",view.get_texture().get_size())

func _go()->void:
 if RenderingServer.get_current_rendering_method()!=&"gl_compatibility" or DisplayServer.get_name()=="headless":quit(2);return
 var ROOT:=Node3D.new()
 view=SubViewport.new()
 view.size=Vector2i(320,240)
 view.own_world_3d=true
 view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 view.msaa_3d=Viewport.MSAA_DISABLED
 root.add_child(view)
 view.add_child(ROOT)
 var maker=load("res://scripts/land/land_maker.gd")
 var land=maker.plan({"seed":4,"form":"cliff","size":Vector2(72,72),"high":28.0,"place":"snowfield","with":[{"add":"road","through":[Vector2(-26,10),Vector2(26,10)]}]})
 var SKIN=load("res://scripts/land/skin.gd")
 SKIN.cover(land,ROOT)
 center=Vector3(0,land.g.height(0,0)+1.5,0)
 var ROCKS=load("res://scripts/land/rocks.gd")
 for i in 8:
  var a=TAU*i/8
  var x=cos(a)*5.0
  var z=sin(a)*5.0
  var rock=ROCKS.one(ROCKS.crag(i+4),{"snow":0.85,"wet":0.2,"green":0.1})
  rock.position=Vector3(x,land.g.height(x,z),z)
  ROOT.add_child(rock)
  var snow=ROCKS.one(ROCKS.heap(i+4),{"snow":0.9})
  snow.material_override=ROCKS.white()
  snow.position=Vector3(x*0.7,land.g.height(x*0.7,z*0.7),z*0.7)
  ROOT.add_child(snow)
 var light:=DirectionalLight3D.new()
 light.rotation_degrees=Vector3(-54,-34,0)
 light.light_energy=1.1
 light.shadow_enabled=true
 light.directional_shadow_max_distance=42
 ROOT.add_child(light)
 var world_env:=WorldEnvironment.new()
 world_env.environment=Environment.new()
 world_env.environment.background_mode=Environment.BG_COLOR
 world_env.environment.background_color=Color(0.24,0.43,0.57)
 world_env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 world_env.environment.ambient_light_color=Color(0.67,0.74,0.86)
 world_env.environment.ambient_light_energy=0.42
 ROOT.add_child(world_env)
 camera=Camera3D.new()
 camera.current=true
 camera.fov=65
 ROOT.add_child(camera)
 for i in 6:await _capture("before",i)
 var router=load("res://scripts/visual/android_land_shader_safety.gd").new()
 if not router.connect_tree(self,true,&"gl_compatibility"):quit(3);return
 var changed:=0
 for n in ROOT.get_children():
  if n is MeshInstance3D or n is MultiMeshInstance3D:
   if router.route_material(n.material_override):changed+=1
 print("ROUTED MATERIAL FAMILIES ",changed)
 for i in 6:await _capture("after",i)
 for i in 6:await _capture("repeat",i)
 # Also exercise supported saved 2x MSAA, separately from safe startup default.
 view.msaa_3d=Viewport.MSAA_2X
 for i in [0,2,4]:await _capture("msaa2",i)
 print("ROTATION QA ",files,"/21; changed=",changed)
 quit(0 if files==21 and changed==3 else 4)
