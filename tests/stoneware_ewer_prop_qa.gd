extends SceneTree
## Native editor import and fresh GLTF source. Asset only, not a pouring simulation.
var passes:=0
var failures:=0
var points:=PackedVector3Array()
var tri:=PackedVector3Array()
var mesh_count:=0
var material_count:=0
var names:Array[String]=[]
func _initialize()->void: run.call_deferred()
func check(ok:bool,label:String)->void:
 if ok:passes+=1;print("PASS ",label)
 else:failures+=1;push_error(label)
func walk(n:Node3D)->void:
 if n is MeshInstance3D:
  mesh_count+=1;names.append(n.name)
  for s in n.mesh.get_surface_count():
   var a:Array=n.mesh.surface_get_arrays(s)
   var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
   var i:PackedInt32Array=a[Mesh.ARRAY_INDEX]
   var transformed:=PackedVector3Array()
   for p in v:transformed.append(n.global_transform*p)
   points.append_array(transformed)
   for k in i:tri.append(transformed[k])
   var m:=n.mesh.surface_get_material(s) as StandardMaterial3D
   if m and m.albedo_texture and m.normal_enabled and m.normal_texture and m.roughness_texture and m.albedo_texture.get_size()==Vector2(2048,2048):material_count+=1
 for c in n.get_children():
  if c is Node3D:walk(c)
func intersections(a:Vector3,b:Vector3)->int:
 var count:=0
 for k in range(0,tri.size(),3):
  var e1:=tri[k+1]-tri[k]
  var e2:=tri[k+2]-tri[k]
  var d:=b-a
  var h:=d.cross(e2)
  var det:=e1.dot(h)
  if absf(det)<1.e-12:continue
  var u:=(a-tri[k]).dot(h)/det
  if u<0.0 or u>1.0:continue
  var q:=(a-tri[k]).cross(e1)
  var v:=d.dot(q)/det
  if v<0.0 or u+v>1.0:continue
  var t:=e2.dot(q)/det
  if t>=0.0 and t<=1.0:count+=1
 return count
func run()->void:
 var path:="res://assets/shared/world_detail/bog_props/stoneware_ewer.glb"
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--source="):path=arg.trim_prefix("--source=")
 var packed:=load(path) as PackedScene
 check(packed!=null,"native editor-imported PackedScene")
 if packed:
  var p:=packed.instantiate();p.free()
 var d:=GLTFDocument.new();var st:=GLTFState.new()
 check(d.append_from_file(path,st)==OK,"fresh actual GLTFDocument source")
 var model:=d.generate_scene(st)
 if model==null:quit(1);return
 get_root().add_child(model);walk(model)
 print("components ",names,"; triangles ",tri.size()/3)
 check(mesh_count==4,"four distinct body / handle / lug / spout ceramic components")
 check(material_count==4,"full 2K glazed PBR color/normal/roughness on every component")
 check(tri.size()/3==32028,"all full-detail geometry triangles retained")
 var lo:=Vector3(INF,INF,INF);var hi:=Vector3(-INF,-INF,-INF)
 for p in points:lo=lo.min(p);hi=hi.max(p)
 print("bounds ",lo," to ",hi," / ",hi-lo)
 check(absf(lo.y)<.003 and absf((hi.y-lo.y)-.27)<.01,"native metre-scaled 27 cm vessel and foot at ground")
 check((hi.x-lo.x)>.19 and (hi.x-lo.x)<.21,"realistic 20 cm body width")
 var mouth:=intersections(Vector3(0,.30,0),Vector3(0,.04,0))
 var bottom:=intersections(Vector3(.012,.04,.007),Vector3(.012,-.01,.007))
 var spout:=intersections(Vector3(0,.232,.112),Vector3(0,.184,.055))
 var grip:=intersections(Vector3(-.04,.23,-.07),Vector3(.04,.23,-.07))
 print("mouth ",mouth," floor ",bottom," spout ",spout," rear grip ",grip)
 check(mouth==0 and bottom>0,"physically open flared mouth and actual interior bottom")
 check(spout==0,"geometric open communicating spout")
 check(grip==0,"open pulled handle with visible grip gap")
 model.queue_free()
 print("NATIVE STONEWARE QA ",passes,"/",passes+failures)
 quit(int(failures>0))
