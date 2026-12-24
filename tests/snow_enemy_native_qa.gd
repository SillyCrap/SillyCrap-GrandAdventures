extends SceneTree

var passed := 0
var failed := 0
func check(ok: bool, label: String) -> void:
 if ok:
  passed += 1
 else:
  failed += 1
 print(("PASS " if ok else "FAIL ") + label)

func _initialize() -> void:
 call_deferred("_run")
func _inspect(path:String, key:String) -> Dictionary:
 var ps:=load(path) as PackedScene
 check(ps!=null,key+" imported scene")
 if ps==null:return {}
 var instance:=ps.instantiate()
 root.add_child(instance)
 var sks:=instance.find_children("*","Skeleton3D",true,false)
 var meshes:=instance.find_children("*","MeshInstance3D",true,false)
 var players:=instance.find_children("*","AnimationPlayer",true,false)
 check(sks.size()==1,key+" one actual skeleton")
 check(meshes.size()==1,key+" one source-derived surface")
 check(players.size()>=1,key+" animation player")
 if sks.is_empty() or meshes.is_empty() or players.is_empty():
  instance.queue_free()
  return {}
 var sk:=sks[0] as Skeleton3D
 var bones:=PackedStringArray()
 for i in sk.get_bone_count():bones.append(sk.get_bone_name(i))
 var mi:=meshes[0] as MeshInstance3D
 var mesh:=mi.mesh as ArrayMesh
 check(mesh!=null and mi.skin!=null,key+" mesh and native skin")
 var arrays:=mesh.surface_get_arrays(0)
 var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
 var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
 var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
 var joints:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
 check(indices.size()>530000 and indices.size()<550000,key+" high-detail triangle count "+str(indices.size()/3))
 check(vertices.size()>70000 and weights.size()==vertices.size()*4 and joints.size()==vertices.size()*4,key+" skin array coverage")
 var max_weight_error:=0.0
 var nonfinite:=0
 for i in vertices.size():
  var sum:=0.0
  for k in 4:
   sum+=weights[i*4+k]
   if not is_finite(weights[i*4+k]) or joints[i*4+k]<0 or joints[i*4+k]>=sk.get_bone_count():nonfinite+=1
  max_weight_error=maxf(max_weight_error,absf(sum-1.0))
 check(max_weight_error<0.002 and nonfinite==0,key+" normalized finite skin weights")
 var mat:=mesh.surface_get_material(0) as StandardMaterial3D
 check(mat!=null and mat.albedo_texture!=null,key+" original source surface texture")
 var dims:=Vector2i(mat.albedo_texture.get_width(),mat.albedo_texture.get_height()) if mat!=null and mat.albedo_texture!=null else Vector2i.ZERO
 check(dims==Vector2i(2048,2048),key+" 2K texture intact")
 var ap:=players[0] as AnimationPlayer
 var clips:=Dictionary()
 for cl in ["idle","walk","run","attack","hit","defeated"]:
  check(ap.has_animation(cl),key+" clip "+cl)
  if not ap.has_animation(cl):continue
  var a:=ap.get_animation(cl)
  clips[cl]=[a.get_track_count(),a.length]
  ap.play(cl)
  ap.seek(0.0,true)
  sk.force_update_all_bone_transforms()
  var before:Array[Transform3D]=[]
  for i in sk.get_bone_count():before.append(sk.get_bone_global_pose(i))
  ap.seek(a.length*.26,true)
  sk.force_update_all_bone_transforms()
  var moved:=false
  for i in sk.get_bone_count():
   if not sk.get_bone_global_pose(i).is_equal_approx(before[i]):moved=true
  check(moved,key+" "+cl+" actually moves native joints")
 var result={"bones":bones,"verts":vertices,"indices":indices,"weights":weights,"joints":joints,"uv":arrays[Mesh.ARRAY_TEX_UV],"clips":clips,"dims":dims}
 instance.queue_free()
 return result
func _run() -> void:
 var pairs=[["pom_eye","PomEye",19],["general_pom_kai","PomKai",27]]
 for p in pairs:
  var base="res://assets/models/folk/snow_enemies/%s/%s.gltf"%[p[0],p[0]]
  var external=_inspect(base,p[0]+" external")
  check(not external.is_empty(),p[0]+" packaged model imports")
  if not external.is_empty():check(external.bones.size()==p[2],p[0]+" exact named joints")
  if "--binary-parity" not in OS.get_cmdline_user_args():continue
  var binary=_inspect("res://tests/"+p[1]+"_reference.glb",p[0]+" binary")
  check(not external.is_empty() and not binary.is_empty(),p[0]+" both assets import")
  if not external.is_empty() and not binary.is_empty():
   check(external.bones==binary.bones and external.clips==binary.clips,p[0]+" native skeleton/clip parity")
   check(external.verts==binary.verts and external.indices==binary.indices,p[0]+" native mesh parity")
   check(external.weights==binary.weights and external.joints==binary.joints and external.uv==binary.uv,p[0]+" native weight and UV parity")
 print("SNOW ENEMY NATIVE QA PASS=%d FAIL=%d"%[passed,failed])
 quit(1 if failed else 0)
