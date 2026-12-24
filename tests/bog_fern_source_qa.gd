extends SceneTree
var failures:=0
func check(ok:bool,msg:String)->void:
 print(("PASS " if ok else "FAIL ")+msg)
 if not ok:failures+=1
func _initialize()->void:call_deferred("run")
func run()->void:
 var pack=load("res://assets/shared/world_detail/bog_plants/fern_02/fern_02.gltf") as PackedScene
 check(pack!=null,"native PackedScene")
 if pack==null:quit(1);return
 var model=pack.instantiate();root.add_child(model)
 var meshes=model.find_children("*","MeshInstance3D",true,false);check(meshes.size()==4,"four original independent fern variants")
 var tris:=0;var bounds:=AABB();var first=true
 for mesh in meshes:
  var a=mesh.mesh.surface_get_arrays(0);tris+=a[Mesh.ARRAY_INDEX].size()/3
  var m=mesh.mesh.surface_get_material(0) as StandardMaterial3D
  check(m!=null and m.albedo_texture!=null and m.normal_texture!=null and m.roughness_texture!=null and m.ao_texture!=null,"original PBR maps "+mesh.name)
  check(m.albedo_texture.get_size()==Vector2(2048,2048) and m.normal_texture.get_size()==Vector2(2048,2048),"2K diffuse+alpha and normal "+mesh.name)
  check(m.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR and m.cull_mode==BaseMaterial3D.CULL_DISABLED,"cutout and double-sided "+mesh.name)
  var box=mesh.global_transform*mesh.get_aabb()
  if first:bounds=box;first=false
  else:bounds=bounds.merge(box)
  print("VARIANT ",mesh.name," ",box)
 check(tris==6232,"all original triangles "+str(tris))
 var img=meshes[0].mesh.surface_get_material(0).albedo_texture.get_image()
 var transparent=0;var opaque=0
 for y in range(0,img.get_height(),16):
  for x in range(0,img.get_width(),16):
   var alpha=img.get_pixel(x,y).a
   if alpha<.05:transparent+=1
   if alpha>.95:opaque+=1
 check(transparent>100 and opaque>100,"real source cutout alpha pixels "+str(transparent)+"/"+str(opaque))
 print("BOUNDS ",bounds)
 if OS.get_cmdline_user_args().has("render"):
  var env=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#273447");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color.WHITE;env.environment.ambient_light_energy=.55;root.add_child(env)
  var sun=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-45,-40,0);sun.light_energy=1.8;root.add_child(sun)
  var camera=Camera3D.new();root.add_child(camera);var center=bounds.get_center();var r=bounds.size.length()
  camera.position=center+Vector3(1.2,.9,1.7).normalized()*r*1.5;camera.look_at(center);camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=r*1.1;camera.current=true
  await process_frame;await process_frame;await RenderingServer.frame_post_draw
  check(root.get_texture().get_image().save_png("res://fern-native.png")==OK,"actual native fern render")
 print("FERN_QA failures=",failures);quit(0 if failures==0 else 1)
