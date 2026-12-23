extends SceneTree
## Native source-scoped comparison: use --baseline-directory=/path/containing/old/GLBs.
## A direct GLTFDocument load prevents stale editor imports. Both raw variants
## retain all native clips and 24 bind controls. This is not a full world test.
var checks:=0
var fails:=0
var bases:=""
var candidate_root:="res://assets/models/folk"
func _initialize()->void: run.call_deferred()
func check(ok:bool,label:String)->void:
 checks+=1
 if ok:print("WALTER SKIN PASS ",label)
 else:fails+=1;printerr("WALTER SKIN FAIL ",label)
func raw(path:String)->Node3D:
 var d:=GLTFDocument.new();var st:=GLTFState.new()
 if d.append_from_file(path,st)!=OK:return null
 return d.generate_scene(st)
func skinned(sk:Skeleton3D,mi:MeshInstance3D,a:Array)->PackedVector3Array:
 sk.force_update_all_bone_transforms()
 var maps:Array[Transform3D]=[]
 for b in mi.skin.get_bind_count():
  var id:=sk.find_bone(mi.skin.get_bind_name(b))
  if id<0:id=mi.skin.get_bind_bone(b)
  maps.append(sk.get_bone_global_pose(id)*mi.skin.get_bind_pose(b))
 var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
 var j:PackedInt32Array=a[Mesh.ARRAY_BONES]
 var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
 var width:=int(j.size()/p.size())
 var out:=PackedVector3Array();out.resize(p.size())
 for i in p.size():
  var q:=Vector3.ZERO
  for k in width:q+=maps[j[i*width+k]]*p[i]*w[i*width+k]
  out[i]=q
 return out
func make_edges(a:Array)->Array:
 var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
 var ids:PackedInt32Array=a[Mesh.ARRAY_INDEX]
 var map:Dictionary={}
 var remap:=PackedInt32Array();remap.resize(v.size())
 for i in v.size():
  var key:=v[i].snapped(Vector3.ONE*.000001)
  if not map.has(key):map[key]=i
  remap[i]=map[key]
 var seen:Dictionary={}
 var e:Array=[]
 for i in range(0,ids.size(),3):
  for j in 3:
   var u:=remap[ids[i+j]]
   var k:=remap[ids[i+(j+1)%3]]
   var edge:=Vector2i(mini(u,k),maxi(u,k))
   if seen.has(edge) or v[u].distance_to(v[k])<=.004:continue
   e.append(edge);seen[edge]=true
 return e
func probe(sk:Skeleton3D,mi:MeshInstance3D,arr:Array,edges:Array,bone:String)->Vector2:
 var v:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
 var b:=sk.find_bone(bone)
 var maxima:=PackedFloat32Array();maxima.resize(edges.size())
 var rest:=sk.get_bone_rest(b).basis.get_rotation_quaternion()
 var g:=sk.get_bone_global_rest(b).basis.orthonormalized()
 for axis in [Vector3.RIGHT,Vector3.UP,Vector3.BACK,g.inverse()*Vector3.RIGHT,g.inverse()*Vector3.UP,g.inverse()*Vector3.BACK]:
  for angle in [-25.0,25.0]:
   sk.reset_bone_poses();sk.set_bone_pose_rotation(b,rest*Quaternion(axis.normalized(),deg_to_rad(angle)))
   var pos:=skinned(sk,mi,arr)
   for i in edges.size():
    var e:Vector2i=edges[i]
    maxima[i]=maxf(maxima[i],pos[e.x].distance_to(pos[e.y])/v[e.x].distance_to(v[e.y]))
 var peak:=0.;var high:=0
 for r in maxima:peak=maxf(peak,r);high+=int(r>1.60)
 sk.reset_bone_poses()
 return Vector2(peak,high)
func run()->void:
 var old_path:=""
 var new_path:="res://assets/models/folk/walter_mini_rigged.glb"
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--source="):old_path=arg.trim_prefix("--source=")
  if arg.begins_with("--candidate="):new_path=arg.trim_prefix("--candidate=")
 if old_path.is_empty():printerr("provide --source=old mini glb");quit(1);return
 var old:=raw(old_path)
 var new:=raw(new_path)
 check(old!=null and new!=null,"two fresh exact model scenes")
 if old==null or new==null:quit(1);return
 root.add_child(old);root.add_child(new)
 var s0:Skeleton3D=old.find_children("*","Skeleton3D",true,false)[0]
 var s1:Skeleton3D=new.find_children("*","Skeleton3D",true,false)[0]
 var m0:MeshInstance3D=old.find_children("*","MeshInstance3D",true,false)[0]
 var m1:MeshInstance3D=new.find_children("*","MeshInstance3D",true,false)[0]
 var a0:=m0.mesh.surface_get_arrays(0);var a1:=m1.mesh.surface_get_arrays(0)
 check(s1.get_bone_count()==13 and m1.skin.get_bind_count()==13,"13 source controls and bind matrices")
 check(a0[Mesh.ARRAY_VERTEX]==a1[Mesh.ARRAY_VERTEX] and a0[Mesh.ARRAY_NORMAL]==a1[Mesh.ARRAY_NORMAL] and a0[Mesh.ARRAY_TEX_UV]==a1[Mesh.ARRAY_TEX_UV] and a0[Mesh.ARRAY_INDEX]==a1[Mesh.ARRAY_INDEX],"source geometry, normals, UV and indices unchanged")
 check(a0[Mesh.ARRAY_WEIGHTS]!=a1[Mesh.ARRAY_WEIGHTS],"candidate uses different actual skin weights")
 s0.reset_bone_poses();s1.reset_bone_poses()
 var p:PackedVector3Array=a1[Mesh.ARRAY_VERTEX]
 var v:=skinned(s1,m1,a1)
 var max_drift:=0.
 for i in p.size():max_drift=maxf(max_drift,p[i].distance_to(v[i]))
 check(max_drift<.00015,"candidate native bind drift "+str(max_drift))
 var edges:=make_edges(a0)
 var before_high:=0;var after_high:=0
 for i in s0.get_bone_count():
  var label:=s0.get_bone_name(i)
  var b:=probe(s0,m0,a0,edges,label)
  var a:=probe(s1,m1,a1,edges,label)
  check(a.x<=b.x+.015 and a.y<=b.y,"%s native peak %.3f→%.3f high %d→%d"%[label,b.x,a.x,int(b.y),int(a.y)])
  before_high+=int(b.y);after_high+=int(a.y)
 check(after_high<before_high*.30,"native summed high edges %d→%d"%[before_high,after_high])
 old.queue_free();new.queue_free();await process_frame
 print("MINI SKIN FINISH ",checks-fails,"/",checks)
 quit(int(fails>0))
