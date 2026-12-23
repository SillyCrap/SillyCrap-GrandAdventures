extends SceneTree
func _initialize():run.call_deferred()
func run():
 var args=OS.get_cmdline_user_args()
 root.size=Vector2i(1024,1000)
 var d=GLTFDocument.new()
 var s=GLTFState.new()
 assert(d.append_from_file(args[0],s)==OK)
 var model=d.generate_scene(s)
 root.add_child(model)
 var b=AABB()
 var first=true
 var tris=0
 var bars:Array[MeshInstance3D]=[]
 for mi:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
  var c=mi.global_transform*mi.get_aabb()
  b=c if first else b.merge(c)
  first=false
  if mi.name.begins_with("Chime_"):
   bars.append(mi)
   assert(mi.get_child_count()==1 and String(mi.get_child(0).name).begins_with("Cord_"))
   print("BAR ",mi.name," pivot=",mi.global_position," cord=",mi.get_child(0).global_transform*mi.get_child(0).get_aabb())
  for j in mi.mesh.get_surface_count():
   var a=mi.mesh.surface_get_arrays(j)
   tris+=a[Mesh.ARRAY_INDEX].size()/3
   var m=mi.get_active_material(j) as BaseMaterial3D
   assert(m and m.albedo_texture and m.normal_enabled and m.normal_texture and m.roughness_texture)
 assert(bars.size()==6 and b.size.y>0.79 and b.size.y<0.95 and b.size.x<0.72)
 assert(model.find_children("*","CollisionObject3D",true,false).is_empty())
 var loop=model.find_child("Mounting_Loop_Bridles_and_Ties",true,false)
 assert(loop and model.find_child("Central_Driftwood_Striker",true,false) and model.find_child("Hand_Shaped_Driftwood_Wind_Sail",true,false))
 print("CHIME_MOUNT ",loop.global_position," TRI_COUNT ",tris," Bounds ",b)
 var w=WorldEnvironment.new()
 w.environment=Environment.new()
 w.environment.background_mode=Environment.BG_COLOR
 w.environment.background_color=Color("#627077")
 w.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 w.environment.ambient_light_color=Color("#e3ebec")
 w.environment.ambient_light_energy=.41
 root.add_child(w)
 for spec in [[Vector3(-32,-36,0),1.05],[Vector3(-26,135,0),.62],[Vector3(-16,180,0),.24]]:
  var l=DirectionalLight3D.new()
  l.rotation_degrees=spec[0]
  l.light_energy=spec[1]
  root.add_child(l)
 var cam=Camera3D.new()
 cam.projection=Camera3D.PROJECTION_ORTHOGONAL
 cam.size=b.size.y*1.15
 root.add_child(cam)
 cam.make_current()
 for i in 5:
  var q=[Vector3(.21,.02,2),Vector3(1.52,.25,-1.48),Vector3(1.22,-.60,1.8),Vector3(.16,.12,1.24),Vector3(.25,-.68,1.6)][i]
  var target=b.get_center()
  if i==3:
   target=Vector3(-.01,.697,.015)
   cam.size=.420
  elif i==4:
   target=Vector3(0.02,.24,0)
   cam.size=.49
  cam.look_at_from_position(target+q,target)
  for f in 3:await process_frame
  await RenderingServer.frame_post_draw
  assert(root.get_texture().get_image().save_jpg(args[1]+"/native-"+str(i)+".jpg",.96)==OK)
  print("CHIME_CAPTURE ",i)
 quit()
