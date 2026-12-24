extends SceneTree
var failed:=0
func chk(ok:bool,lab:String)->void:
 print(("PASS " if ok else "FAIL ")+lab)
 if not ok:failed+=1
func _initialize()->void:call_deferred("run")
func run()->void:
 var args=OS.get_cmdline_user_args();var id=args[0] if args.size()>0 else "lotus_bloom"
 var pack=load("res://assets/shared/world_detail/bog_plants/lotus/"+id+".gltf") as PackedScene
 chk(pack!=null,"source-native PackedScene")
 if pack==null:quit(1);return
 var m=pack.instantiate();root.add_child(m);var meshes=m.find_children("*","MeshInstance3D",true,false)
 var petals=0;var leaves=0;var seeds=0;var tri=0;var tex=0;var bounds=AABB();var first=true;var cap:MeshInstance3D
 for ob in meshes:
  if ob.name.begins_with("Bloom_petal") or ob.name.begins_with("Bloom petal"):petals+=1
  if ob.name.begins_with("Peltate_emergent_blade") or ob.name.begins_with("Peltate emergent blade"):
   if not str(ob.name).contains("vein"):leaves+=1
  if ob.name.begins_with("Lotus_nut_in_cavity") or ob.name.begins_with("Lotus nut in cavity"):seeds+=1
  if str(ob.name).contains("Mature_receptacle") or str(ob.name).contains("Mature receptacle"):cap=ob
  for s in ob.mesh.get_surface_count():
   var a=ob.mesh.surface_get_arrays(s);tri+=a[Mesh.ARRAY_INDEX].size()/3
   var mat=ob.mesh.surface_get_material(s) as StandardMaterial3D
   if mat!=null and mat.albedo_texture!=null:
    tex+=1
    chk(a[Mesh.ARRAY_TEX_UV].size()==a[Mesh.ARRAY_VERTEX].size(),"source-photo material UV "+str(ob.name))
  var box=ob.global_transform*ob.get_aabb()
  if first:first=false;bounds=box
  else:bounds=bounds.merge(box)
 chk(leaves==2,"two independently formed peltate blades")
 chk(bounds.position.y>-.02 and bounds.position.y<.02,"ground origin and stems")
 chk(bounds.size.y>.75 and bounds.size.y<1.1,"botanical meter-scale height "+str(bounds))
 chk(tri>30000 and tex>2,"detailed native geometry and source-photo texture use")
 print("NATIVE_MESHES ",meshes.size()," triangles ",tri," photo_mat_surfaces ",tex," bounds ",bounds)
 if id=="lotus_bloom":chk(petals==23,"23 individual curved solid petal meshes")
 else:
  chk(cap!=null and seeds==14,"one mature pod and 14 individual nuts")
  if cap!=null:
   var holes=[[423,172],[532,183],[354,250],[461,256],[552,286],[642,262],[394,321],[482,369],[593,370],[681,370],[309,359],[387,417],[350,492],[466,478],[560,460],[650,482],[431,555],[537,555]]
   var hits=0
   for q in holes:
    var x=.055+(q[0]-496)*.105/580.0
    var z=-.045+(q[1]-360)*.105/580.0
    var ray=Vector3(x,.88,z);var top=-10.0
    for s in cap.mesh.get_surface_count():
     var a=cap.mesh.surface_get_arrays(s);var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var idx:PackedInt32Array=a[Mesh.ARRAY_INDEX]
     for i in range(0,idx.size(),3):
      var r=Geometry3D.ray_intersects_triangle(ray,Vector3.DOWN,cap.global_transform*v[idx[i]],cap.global_transform*v[idx[i+1]],cap.global_transform*v[idx[i+2]])
      if r!=null:top=maxf(top,r.y)
    print("RECESS FLOOR ",q," y=",top)
    if top>.799 and top<.817:hits+=1
   chk(hits==18,"all 18 actual recessed cavity ray floors, not flat image "+str(hits))
 if args.has("render"):
  var env=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#273744");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color.WHITE;env.environment.ambient_light_energy=.6;root.add_child(env)
  var sun=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-45,-30,0);sun.light_energy=1.7;root.add_child(sun)
  var camera=Camera3D.new();root.add_child(camera);var center=bounds.get_center();var r=bounds.size.length()
  camera.position=center+Vector3(1,.55,1.5).normalized()*r*1.7;camera.look_at(center);camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=r*.89;camera.current=true
  await process_frame;await process_frame;await RenderingServer.frame_post_draw
  chk(root.get_texture().get_image().save_png("user://"+id+"-overall.png")==OK,"actual native overall render")
  center=Vector3(.055,.94 if id=="lotus_bloom" else .82,-.045)
  camera.position=center+Vector3(1,.9,1.7).normalized()*.42;camera.look_at(center);camera.size=.28 if id=="lotus_bloom" else .14
  await process_frame;await process_frame;await RenderingServer.frame_post_draw
  chk(root.get_texture().get_image().save_png("user://"+id+"-close.png")==OK,"actual native flower/pod close-up")
 print("LOTUS_NATIVE_QA FAIL=",failed);quit(1 if failed else 0)
