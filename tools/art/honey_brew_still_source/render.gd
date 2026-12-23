extends SceneTree
func _initialize():run.call_deferred()
func run():
 var args=OS.get_cmdline_user_args()
 root.size=Vector2i(1240,920)
 var doc:=GLTFDocument.new()
 var state:=GLTFState.new()
 assert(doc.append_from_file(args[0],state)==OK)
 var model=doc.generate_scene(state)
 root.add_child(model)
 var bounds:=AABB()
 var first:=true
 var triangles:=0
 var mats:={}
 var names:=[]
 for mi:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
  names.append(mi.name)
  var b=mi.global_transform*mi.get_aabb()
  bounds=b if first else bounds.merge(b)
  first=false
  for j in mi.mesh.get_surface_count():
   var a=mi.mesh.surface_get_arrays(j)
   triangles+=a[Mesh.ARRAY_INDEX].size()/3
   var m:=mi.get_active_material(j) as BaseMaterial3D
   assert(m and m.albedo_texture and m.normal_texture and m.normal_enabled and m.roughness_texture)
   mats[m.resource_name]=true
 assert(names.size()==4 and mats.size()==4 and triangles>15000)
 assert(absf(bounds.position.y)<0.009 and bounds.size.y>1.2 and bounds.size.y<1.4)
 assert(model.find_children("*","CollisionObject3D",true,false).is_empty())
 print("STILL_NATIVE ",names," ",triangles," triangles ",mats.keys()," bounds ",bounds)
 var env:=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("#525c5b")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("#e6eae3")
 env.ambient_light_energy=.55
 var sky:=Sky.new()
 var sky_mat:=ProceduralSkyMaterial.new()
 sky_mat.sky_energy_multiplier=.70
 sky_mat.ground_energy_multiplier=.57
 sky.sky_material=sky_mat
 env.sky=sky
 var world:=WorldEnvironment.new()
 world.environment=env
 root.add_child(world)
 var floor_mesh=PlaneMesh.new()
 floor_mesh.size=Vector2(40,40)
 var mat=StandardMaterial3D.new()
 mat.albedo_color=Color("#575951")
 mat.roughness=.96
 var mi_floor:=MeshInstance3D.new()
 mi_floor.mesh=floor_mesh
 mi_floor.material_override=mat
 mi_floor.position.y=-.003
 root.add_child(mi_floor)
 for spec in [[Vector3(-40,-35,0),1.29,Color("#ffe2ba")],[Vector3(-24,133,0),.82,Color("#c8e2e4")],[Vector3(-22,35,0),.42,Color("#ebeddb")]]:
  var light:=DirectionalLight3D.new()
  light.rotation_degrees=spec[0]
  light.light_energy=spec[1]
  light.light_color=spec[2]
  light.shadow_enabled=spec[1]>1.0
  root.add_child(light)
 var cam:=Camera3D.new()
 cam.projection=Camera3D.PROJECTION_ORTHOGONAL
 root.add_child(cam)
 cam.make_current()
 for i in 4:
  var view=[Vector3(1.1,.59,3),Vector3(-1.12,.41,-3),Vector3(1.0,1.35,3.1),Vector3(.72,.6,2.5)][i]
  var target=bounds.get_center()
  cam.size=2.10
  if i==3:
   target=Vector3(.04,1.02,-.04)
   cam.size=1.13
  cam.look_at_from_position(target+view,target)
  for f in 4: await process_frame
  await RenderingServer.frame_post_draw
  assert(root.get_texture().get_image().save_jpg(args[1]+"/native-"+str(i)+".jpg",.95)==OK)
  print("STILL_CAPTURE ",i)
 quit()

