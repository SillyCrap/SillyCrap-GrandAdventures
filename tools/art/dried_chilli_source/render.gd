extends SceneTree
func _initialize():run.call_deferred()
func run():
 var args=OS.get_cmdline_user_args()
 root.size=Vector2i(960,980)
 var d=GLTFDocument.new();var s=GLTFState.new()
 assert(d.append_from_file(args[0],s)==OK)
 var model=d.generate_scene(s);root.add_child(model)
 var b=AABB();var first=true;var triangles=0;var clusters=0;var cordinates=[]
 for mi:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
  var c=mi.global_transform*mi.get_aabb()
  b=c if first else b.merge(c);first=false
  if mi.name.begins_with("Chilli_Cluster"):
   clusters+=1
   cordinates.append(mi.global_position.y)
   assert(mi.mesh.get_surface_count()==2)
  for j in mi.mesh.get_surface_count():
   var a=mi.mesh.surface_get_arrays(j)
   triangles+=a[Mesh.ARRAY_INDEX].size()/3
   var m=mi.get_active_material(j) as BaseMaterial3D
   assert(m and m.albedo_texture and m.normal_enabled and m.normal_texture and m.roughness_texture)
 var anchor=model.find_child("Top_Mount_Loop_Central_Cord_and_Ties",true,false) as MeshInstance3D
 assert(anchor and clusters==6 and b.size.y>.7 and b.size.y<1.1 and model.find_children("*","CollisionObject3D",true,false).is_empty())
 print("CHILLI_NATIVE ",clusters," clusters, ",triangles," triangles, ",b," mount=",anchor.global_position," ties=",cordinates)
 var e=Environment.new()
 e.background_mode=Environment.BG_COLOR;e.background_color=Color("#647071")
 e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("#e1edec");e.ambient_light_energy=.53
 var w=WorldEnvironment.new();w.environment=e;root.add_child(w)
 for spec in [[Vector3(-32,-36,0),1.32],[Vector3(-26,135,0),.73],[Vector3(-16,180,0),.36]]:
  var l=DirectionalLight3D.new();l.rotation_degrees=spec[0];l.light_energy=spec[1];root.add_child(l)
 var cam=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=b.size.y*1.13;root.add_child(cam);cam.make_current()
 for i in 4:
  var view=[Vector3(.17,.02,2),Vector3(1.48,.23,-1.7),Vector3(1.22,-.6,1.8),Vector3(.42,.10,1.6)][i]
  var target=b.get_center()
  if i==3:
   target=Vector3(0,.58,0)
   cam.size=.36
  cam.look_at_from_position(target+view,target)
  for f in 3:await process_frame
  await RenderingServer.frame_post_draw
  assert(root.get_texture().get_image().save_jpg(args[1]+"/native-"+str(i)+".jpg",.94)==OK)
  print("CHILLI_CAPTURE ",i)
 quit()
