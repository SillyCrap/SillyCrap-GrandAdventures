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
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--baseline-directory="):bases=arg.trim_prefix("--baseline-directory=")
  if arg.begins_with("--candidate-directory="):candidate_root=arg.trim_prefix("--candidate-directory=")
 if bases.is_empty():printerr("provide baseline directory");quit(1);return
 for leaf in ["walter_playable.glb","walter.glb"]:
  var old:=raw(bases.path_join(leaf));var new:=raw(candidate_root.path_join(leaf))
  check(old!=null and new!=null,leaf+" two fresh scenes")
  if old==null or new==null:continue
  root.add_child(old);root.add_child(new)
  var s0:Skeleton3D=old.find_children("*","Skeleton3D",true,false)[0]
  var s1:Skeleton3D=new.find_children("*","Skeleton3D",true,false)[0]
  var mi0:MeshInstance3D=old.find_children("*","MeshInstance3D",true,false)[0]
  var mi1:MeshInstance3D=new.find_children("*","MeshInstance3D",true,false)[0]
  var a0:=mi0.mesh.surface_get_arrays(0);var a1:=mi1.mesh.surface_get_arrays(0)
  check(s1.get_bone_count()==24 and mi1.skin.get_bind_count()==24,leaf+" 24 source controls/binds")
  check(a0[Mesh.ARRAY_VERTEX]==a1[Mesh.ARRAY_VERTEX] and a0[Mesh.ARRAY_NORMAL]==a1[Mesh.ARRAY_NORMAL] and a0[Mesh.ARRAY_TEX_UV]==a1[Mesh.ARRAY_TEX_UV] and a0[Mesh.ARRAY_INDEX]==a1[Mesh.ARRAY_INDEX],leaf+" authentic source surface identical")
  var ap0:AnimationPlayer=old.find_children("*","AnimationPlayer",true,false)[0]
  var ap1:AnimationPlayer=new.find_children("*","AnimationPlayer",true,false)[0]
  check(ap0.get_animation_list()==ap1.get_animation_list(),leaf+" original clip list preserved")
  ap0.stop();ap1.stop();s0.reset_bone_poses();s1.reset_bone_poses()
  var unposed:=skinned(s1,mi1,a1);var pos:PackedVector3Array=a1[Mesh.ARRAY_VERTEX]
  var max_drift:=0.
  for i in pos.size():max_drift=maxf(max_drift,unposed[i].distance_to(pos[i]))
  check(max_drift<.00015,leaf+" bind drift "+str(max_drift))
  var edges:=make_edges(a0)
  for bone in ["spine","chest","upperarm.L","upperarm.R","thigh.L","thigh.R","shin.L","shin.R","foot.R","tail"]:
   var before:=probe(s0,mi0,a0,edges,bone);var after:=probe(s1,mi1,a1,edges,bone)
   check(after.x <= before.x + .005 and after.y <= before.y, "%s %s native max %.3f→%.3f, high %d→%d" % [leaf,bone,before.x,after.x,int(before.y),int(after.y)])
  old.queue_free();new.queue_free();await process_frame
 print("WALTER SKIN FINISH ",checks-fails,"/",checks)
 quit(1 if fails else 0)
