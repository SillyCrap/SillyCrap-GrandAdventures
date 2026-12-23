extends SceneTree
func _initialize():run.call_deferred()
func run():
 var stage=Node3D.new();root.add_child(stage)
 var env=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("263344");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color("e1e7fa");env.environment.ambient_light_energy=.62;stage.add_child(env)
 for i in 3:
  var l=DirectionalLight3D.new();l.rotation_degrees=[Vector3(-27,-32,0),Vector3(-20,45,0),Vector3(-25,160,0)][i];l.light_color=[Color("fff0d4"),Color("c4deff"),Color("ffd8a3")][i];l.light_energy=[1.0,.45,.85][i];stage.add_child(l)
 var cam=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL;stage.add_child(cam);cam.make_current()
 var d=GLTFDocument.new();var st=GLTFState.new();if d.append_from_file(OS.get_environment("SOURCE"),st)!=OK:quit(1);return
 var a=d.generate_scene(st);stage.add_child(a)
 var sk:Skeleton3D=a.find_children("*","Skeleton3D",true,false)[0]
 var meshes=a.find_children("*","MeshInstance3D",true,false)
 var aps=a.find_children("*","AnimationPlayer",true,false)
 for mi:MeshInstance3D in meshes:
  print("mesh ",mi.name," AABB ",mi.get_aabb()," surfaces ",mi.mesh.get_surface_count()," blend shapes ",mi.mesh.get_blend_shape_count())
  for i in mi.mesh.get_surface_count():print("surface ",i," vertices ",mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX].size()," material ",mi.mesh.surface_get_material(i).resource_name)
  for i in mi.mesh.get_blend_shape_count():print("shape ",i," ",mi.mesh.get_blend_shape_name(i))
 for i in sk.get_bone_count():print("bone ",i," ",sk.get_bone_name(i)," ",sk.get_bone_global_rest(i).origin)
 for ap:AnimationPlayer in aps:print("animations ",ap.name," ",ap.get_animation_list())
 var bounds:Array=[]
 for mi:MeshInstance3D in meshes:
  var box=mi.global_transform*mi.get_aabb()
  if bounds.is_empty():bounds.append(box)
  else:bounds[0]=bounds[0].merge(box)
 var box:AABB=bounds[0];var center=box.get_center();print("world bounds ",box)
 cam.size=maxf(box.size.y,box.size.x)*1.20
 var prefix=OS.get_environment("PREFIX")
 var outdir=OS.get_environment("OUT_DIR")
 if outdir.is_empty():outdir="/tmp/queen-next"
 for pose in ["rest","sag","seat","spoon","jar","blink"]:
  sk.reset_bone_poses()
  for mi:MeshInstance3D in meshes:
   for i in mi.mesh.get_blend_shape_count():
    var nm=mi.mesh.get_blend_shape_name(i);mi.set_blend_shape_value(i,1. if (pose=="sag" and nm=="SoftSag") or (pose=="seat" and nm=="SeatedSpread") or (pose=="spoon" and nm=="SpoonAndGrip") or (pose=="jar" and nm=="JarAndGrip") or (pose=="blink" and nm=="QueenBlink") else 0.)
  sk.force_update_all_bone_transforms()
  for v in [0.,.9,2.0,3.14159,4.4]:
   a.rotation.y=v
   cam.look_at_from_position(center+Vector3(0,0,3),center)
   for n in 2:await process_frame;await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png(outdir.path_join("%s-%s-%s.png"%[prefix,pose,v]))
 quit()
