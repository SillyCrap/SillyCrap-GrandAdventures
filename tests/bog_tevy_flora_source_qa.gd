extends SceneTree
var errors:=0
func check(ok:bool,label:String)->void:
 print(("PASS " if ok else "FAIL ")+label)
 if not ok:errors+=1
func _initialize()->void:call_deferred("run")
func run()->void:
 var args=OS.get_cmdline_user_args()
 var res=args[0] if args.size()>0 else "res://assets/shared/world_detail/bog_plants/cattail_sparse/cattail_sparse.gltf"
 var expected=int(args[1]) if args.size()>1 else 2800
 var pack=load(res) as PackedScene
 check(pack!=null,"native source scene")
 if pack==null:quit(1);return
 var model=pack.instantiate();root.add_child(model)
 var meshes=model.find_children("*","MeshInstance3D",true,false)
 check(meshes.size()>0,"native geometry nodes")
 var count:=0;var bounds=AABB();var first=true
 for mesh in meshes:
  for s in mesh.mesh.get_surface_count():
   var a=mesh.mesh.surface_get_arrays(s);count+=a[Mesh.ARRAY_INDEX].size()/3
   check(a[Mesh.ARRAY_TEX_UV].size()==a[Mesh.ARRAY_VERTEX].size() and a[Mesh.ARRAY_COLOR].size()==a[Mesh.ARRAY_VERTEX].size(),"native exact UV and color attributes present")
   var m=mesh.mesh.surface_get_material(s) as StandardMaterial3D
   check(m!=null and m.albedo_texture!=null and m.normal_texture!=null,"original color and normal map present")
   check(m.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR and m.cull_mode==BaseMaterial3D.CULL_DISABLED,"original masked double-sided material")
   var img=m.albedo_texture.get_image()
   if img.is_compressed():img.decompress()
   var clear:=0;var opaque:=0
   for y in range(0,img.get_height(),8):
    for x in range(0,img.get_width(),8):
     var alpha=img.get_pixel(x,y).a
     if alpha<.05:clear+=1
     if alpha>.95:opaque+=1
   print("TEXTURE_NATIVE color ",img.get_size()," normal ",m.normal_texture.get_size()," alpha transparent/opaque ",clear,"/",opaque)
   check(clear>40 and opaque>40,"native real source alpha preserved")
   check(m.albedo_texture.get_height()>=1024 and m.normal_texture.get_height()>=512,"source highest mip retained")
  var box=mesh.global_transform*mesh.get_aabb()
  if first:first=false;bounds=box
  else:bounds=bounds.merge(box)
 check(count==expected,"all original triangles "+str(count))
 check(bounds.size.y>1.5 and (abs(bounds.end.y)<.08 if res.contains("moss") else abs(bounds.position.y)<.5),"meter-scale source placement origin "+str(bounds))
 if args.has("render"):
  var env=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#273447");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color.WHITE;env.environment.ambient_light_energy=.52;root.add_child(env)
  var sun=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-47,-30,0);sun.light_energy=1.8;root.add_child(sun)
  var cam=Camera3D.new();root.add_child(cam);var center=bounds.get_center();var r=bounds.size.length()
  cam.position=center+Vector3(1.2,.6,1.7).normalized()*r*1.7;cam.look_at(center);cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=r*.82;cam.current=true
  await process_frame;await process_frame;await RenderingServer.frame_post_draw
  check(root.get_texture().get_image().save_png("res://"+res.get_file().get_basename()+"-native.png")==OK,"actual native render")
 print("CATTAIL_NATIVE_QA failures=",errors);quit(0 if errors==0 else 1)
