extends SceneTree
var fails:=0
func ck(v:bool,msg:String)->void:
 print(("PASS " if v else "FAIL ")+msg)
 if not v:fails+=1
func _initialize()->void:call_deferred("run")
func hits(m:MeshInstance3D,origin:Vector3,direction:Vector3)->Array[float]:
 var result:Array[float]=[]
 for s in m.mesh.get_surface_count():
  var a=m.mesh.surface_get_arrays(s);var vs:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var ix:PackedInt32Array=a[Mesh.ARRAY_INDEX]
  for k in range(0,ix.size(),3):
   # Explicit double-sided Moller-Trumbore on imported actual triangles; Godot's built-in epsilon rejects small millimetre triangles.
   var p0:Vector3=m.global_transform*vs[ix[k]]
   var p1:Vector3=m.global_transform*vs[ix[k+1]]
   var p2:Vector3=m.global_transform*vs[ix[k+2]]
   var e1:=p1-p0;var e2:=p2-p0;var perp:=direction.cross(e2);var det:=e1.dot(perp)
   if absf(det)<1e-12:continue
   var inv:=1.0/det;var t:=origin-p0;var u:=t.dot(perp)*inv
   if u<0 or u>1:continue
   var q:=t.cross(e1);var v:=direction.dot(q)*inv
   if v<0 or u+v>1:continue
   var d:=e2.dot(q)*inv
   if d>0 and not result.any(func(v):return absf(v-d)<.00005):result.append(d)
 result.sort();return result
func run()->void:
 var a:=load("res://assets/shared/world_detail/bog_props/stoneware_storage_jug/stoneware_storage_jug.gltf") as PackedScene
 ck(a!=null,"storage jug actual native PackedScene")
 if a==null:quit(1);return
 var obj:=a.instantiate();root.add_child(obj)
 var meshes:=obj.find_children("*","MeshInstance3D",true,false);ck(meshes.size()==5,"one hollow shell and four independent lug meshes")
 var body:MeshInstance3D;var lugs:Array[MeshInstance3D]=[];var face_count:=0;var materials:=true;var bounds:=AABB();var first:=true
 for mesh in meshes:
  var m:=mesh as MeshInstance3D
  if str(m.name).to_lower().contains("shell"):body=m
  elif str(m.name).to_lower().contains("lug"):lugs.append(m)
  var bb:=m.global_transform*m.get_aabb();bounds=bb if first else bounds.merge(bb);first=false
  for s in m.mesh.get_surface_count():
   var arr:=m.mesh.surface_get_arrays(s);face_count+=arr[Mesh.ARRAY_INDEX].size()/3
   var mat:=m.mesh.surface_get_material(s) as StandardMaterial3D
   if mat==null or mat.albedo_texture==null or mat.normal_texture==null or mat.roughness_texture==null:materials=false
   elif mat.albedo_texture.get_width()!=2048 or mat.normal_texture.get_width()!=2048 or mat.roughness_texture.get_width()!=2048:materials=false
 ck(face_count==93600,"all authored full-detail triangles "+str(face_count))
 ck(materials,"all three source-grain and authored PBR maps imported at 2048²")
 ck(bounds.size.y>.35 and bounds.size.y<.38 and absf(bounds.position.y)<.002,"metric grounded height "+str(bounds))
 ck(body!=null and lugs.size()==4,"actual hollow shell and 4 named lugs")
 if body:
  var top_hits:=hits(body,Vector3(.010,.50,.017),Vector3.DOWN)
  var bot_hits:=hits(body,Vector3(.010,-.1,.017),Vector3.UP)
  print("BODY TOP INTERSECTIONS ",top_hits," BOTTOM ",bot_hits)
  ck(top_hits.size()==2 and absf(top_hits[0]-.481)<.002,"open mouth to cavity floor plus underside; no cap")
  ck(bot_hits.size()==2 and absf(bot_hits[0]-.106)<.002,"solid ceramic underside and internal floor")
 for i in range(lugs.size()):
  var phi:=PI/2+i*PI/2
  var radial:=Vector3(cos(phi),0,-sin(phi));var tangent:=Vector3(-sin(phi),0,-cos(phi))
  var min_r:=INF
  for surf in lugs[i].mesh.get_surface_count():
   for raw in lugs[i].mesh.surface_get_arrays(surf)[Mesh.ARRAY_VERTEX]:
    var q:Vector3=lugs[i].global_transform*raw
    min_r=minf(min_r,radial.dot(q))
  ck(min_r>=.0884,"embedded lug endpoints do not reach inner wall "+str(i+1)+" min radial "+str(min_r))
  var o:=radial*.107+Vector3.UP*.313-tangent*.1
  var void_hits:=hits(lugs[i],o,tangent)
  var solid_hits:=hits(lugs[i],radial*.098+Vector3.UP*.336-tangent*.1,tangent)
  print("LUG ",i," cavity ",void_hits," solid ",solid_hits)
  ck(void_hits.is_empty() and solid_hits.size()>=2,"actual open rope passage and thick lug "+str(i+1))
 ck(obj.find_children("*","CollisionObject3D",true,false).is_empty(),"static manual scenery only, no collision")
 if OS.get_cmdline_user_args().has("render"):
  var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#293744");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color.WHITE;env.environment.ambient_light_energy=.75;root.add_child(env)
  var light:=DirectionalLight3D.new();light.rotation_degrees=Vector3(-40,-30,0);light.light_energy=1.5;root.add_child(light)
  var fill:=DirectionalLight3D.new();fill.rotation_degrees=Vector3(-20,140,0);fill.light_energy=.45;root.add_child(fill)
  var cam:=Camera3D.new();root.add_child(cam);cam.current=true;cam.projection=Camera3D.PROJECTION_ORTHOGONAL
  var center:=bounds.get_center()
  for shot in [["front",Vector3(0,.2,1),center,.44],["three-quarter",Vector3(.7,.55,1),center,.44],["top",Vector3(0,1,.10),Vector3(0,.24,0),.32],["rim",Vector3(.65,.6,1),Vector3(0,.32,0),.22]]:
   cam.position=shot[2]+shot[1].normalized()*1.0;cam.look_at(shot[2]);cam.size=shot[3]
   await process_frame;await process_frame;await RenderingServer.frame_post_draw
   ck(root.get_texture().get_image().save_png("user://storage-jug-"+shot[0]+".png")==OK,"actual native "+shot[0]+" render")
 print("STORAGE_JUG_QA fails=",fails);quit(fails)
