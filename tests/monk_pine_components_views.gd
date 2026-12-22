extends SceneTree
## Actual native A/B mesh comparison, neutral same-camera daylight.
var cam:Camera3D
func _initialize()->void:run.call_deferred()
func run()->void:
 var args:=OS.get_cmdline_user_args()
 if args.is_empty() or DisplayServer.get_name()=="headless":quit(1);return
 root.size=Vector2i(1360,900);root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
 var world:=Node3D.new();root.add_child(world)
 var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#a6bac7")
 env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_energy=.58;env.environment.ambient_light_color=Color("#c7dbef");world.add_child(env)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-36,-37,0);sun.light_energy=1.1;sun.light_color=Color("#fff3dc");sun.shadow_enabled=true;world.add_child(sun)
 var floor_:=MeshInstance3D.new()
 var slab:=PlaneMesh.new();slab.size=Vector2(44,44);floor_.mesh=slab
 var snow:=StandardMaterial3D.new();snow.albedo_color=Color("#d0dfea");snow.roughness=.91;floor_.material_override=snow;world.add_child(floor_)
 var baseline:Array=load("res://scripts/terrain.gd").kit_mesh("pines")
 var plugin=load("res://scripts/monk_pine_components.gd")
 var inst:=MeshInstance3D.new();inst.mesh=baseline[0]
 var a:=inst.mesh.get_aabb();var s:=6.7/a.size.y
 inst.scale=Vector3.ONE*s;inst.position=Vector3(-4.5,-a.position.y*s,0.);world.add_child(inst)
 var parts:Array=plugin.parts("pines")
 for i in parts.size():
  var part=parts[i]
  var p:=MeshInstance3D.new();p.mesh=plugin.detailed("pines",i) if i<2 else part.mesh
  p.scale=Vector3.ONE*s
  var center:Vector3=part.center
  p.position=Vector3(4.5+center.x*s,0,center.z*s)
  world.add_child(p)
 for i in 2:
  var l:=Label3D.new();l.text=["Original cluster root","Individual grounded roots + sprigs"][i];l.font_size=64;l.pixel_size=.006;l.outline_size=5;l.position=Vector3(-4.5+9.*i,.48,3.3);l.billboard=BaseMaterial3D.BILLBOARD_ENABLED;world.add_child(l)
 cam=Camera3D.new();world.add_child(cam);cam.make_current();cam.fov=50
 await shot(args[0],"native-grounded-pine-compare.png",Vector3(0,4.4,22.),Vector3(0,3.1,0))
 await shot(args[0],"native-grounded-pine-close.png",Vector3(5.0,2.65,7.3),Vector3(4.5,3.1,0))
 quit()
func shot(out:String,file:String,eye:Vector3,aim:Vector3)->void:
 cam.look_at_from_position(eye,aim)
 for i in 5:await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(out.path_join(file))
