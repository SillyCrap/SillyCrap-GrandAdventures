extends SceneTree
func _initialize():run.call_deferred()
func run():
 var args=OS.get_cmdline_user_args()
 root.size=Vector2i(950,950)
 var d=GLTFDocument.new();var s=GLTFState.new()
 assert(d.append_from_file(args[0],s)==OK)
 var model=d.generate_scene(s)
 root.add_child(model)
 var b=AABB();var first=true;var tris=0;var meshes=0
 for mi:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
  meshes+=1
  var c=mi.global_transform*mi.get_aabb()
  b=c if first else b.merge(c);first=false
  for j in mi.mesh.get_surface_count():
   var a=mi.mesh.surface_get_arrays(j)
   tris+=a[Mesh.ARRAY_INDEX].size()/3
   var m=mi.get_active_material(j) as BaseMaterial3D
   assert(m and m.albedo_texture!=null and m.normal_texture!=null and m.roughness_texture!=null)
   assert(m.albedo_texture.get_width()==2048)
 print("PROP ",meshes," meshes, ",tris," triangles; bounds ",b)
 var w=WorldEnvironment.new();w.environment=Environment.new();w.environment.background_mode=Environment.BG_COLOR;w.environment.background_color=Color("#586879");w.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;w.environment.ambient_light_color=Color.WHITE;w.environment.ambient_light_energy=.6;root.add_child(w)
 for spec in [[Vector3(-30,-35,0),1.5],[Vector3(-25,145,0),.7]]:
  var l=DirectionalLight3D.new();l.rotation_degrees=spec[0];l.light_energy=spec[1];root.add_child(l)
 var cam=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=1.35;root.add_child(cam);cam.make_current()
 for i in 3:
  var q=[Vector3(1.6,1.05,2.0),Vector3(-1.6,1.1,-2.0),Vector3(1.3,2.2,1.5)][i]
  cam.look_at_from_position(b.get_center()+q,b.get_center())
  for f in 4:await process_frame
  await RenderingServer.frame_post_draw
  assert(root.get_texture().get_image().save_png(args[1]+"/native-"+str(i)+".png")==OK)
 quit()
