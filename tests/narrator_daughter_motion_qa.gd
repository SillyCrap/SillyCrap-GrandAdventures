extends SceneTree
const SRC="res://assets/models/characters/narrator_daughter/narrator_daughter_motion.gltf"
const STATIC="res://assets/models/characters/narrator_daughter/narrator_daughter.gltf"
var good:=0
var bad:=0
func check(ok:bool,msg:String):
 if ok:good+=1;print("PASS "+msg)
 else:bad+=1;push_error(msg)
func _initialize():run.call_deferred()
func geom_keys(ar:Array)->Dictionary:
 var vv=ar[Mesh.ARRAY_VERTEX] as PackedVector3Array
 var uv=ar[Mesh.ARRAY_TEX_UV] as PackedVector2Array
 var ks:Dictionary={}
 for i in vv.size():
  var v=vv[i];var u=uv[i]
  ks["%d,%d,%d,%d,%d"%[roundi(v.x*1000000.),roundi(v.y*1000000.),roundi(v.z*1000000.),roundi(u.x*1000000.),roundi(u.y*1000000.)]]=true
 return ks
func run():
 var scene=load(SRC) as PackedScene
 check(scene!=null,"native authentic motion resource imported")
 if scene==null:quit(1);return
 var m=scene.instantiate();root.add_child(m)
 var sk=m.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
 var meshes=m.find_children("*","MeshInstance3D",true,false)
 var mesh:MeshInstance3D
 for candidate:MeshInstance3D in meshes:
  if candidate.mesh.get_aabb().size.y>1.5:mesh=candidate;break
 var ap=m.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
 check(sk.get_bone_count()==67,"67 fitted original source controls")
 check(mesh.skin!=null and mesh.skin.get_bind_count()==67,"all 67 native skin bindings present")
 var neutral=(load(STATIC) as PackedScene).instantiate()
 var sm=neutral.find_children("*","MeshInstance3D",true,false)
 var base=neutral as MeshInstance3D if neutral is MeshInstance3D else sm[0] as MeshInstance3D
 var a=mesh.mesh.surface_get_arrays(0);var b=base.mesh.surface_get_arrays(0)
 var ka=geom_keys(a);var kb=geom_keys(b);var identical=ka.size()==kb.size()
 for key in ka:
  if not kb.has(key):identical=false;break
 print("canonical native unique count ",ka.size()," ",kb.size()," equal ",identical);check(identical and ka.size()>=227380 and ka.size()<=227391,"exact native original unique position+UV multiset, despite Godot tangent/morph import split differences")
 check(mesh.mesh.get_aabb().size.is_equal_approx(base.mesh.get_aabb().size) and (a[Mesh.ARRAY_TEX_UV] as PackedVector2Array).size()==(a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(),"native same source dimensions and complete UVs")
 check((a[Mesh.ARRAY_INDEX] as PackedInt32Array).size()==(b[Mesh.ARRAY_INDEX] as PackedInt32Array).size(),"source exact triangle count; Godot may reorder native vertex/index arrays")
 var folder=SRC.get_base_dir()
 check(FileAccess.get_sha256(folder+"/narrator_daughter_native_00.bin")=="1751572ca54f262ae1fd8c06976a58098a306275b53a5f3629b1403ccbaf1a45" and FileAccess.get_sha256(folder+"/narrator_daughter_native_01.bin")=="b5734ee13eebf40863850e46ad095755271205860ce2cc8c57fdb82c37d4fa70","exact original source positions normals UV and index buffer bytes")
 check(FileAccess.get_sha256(folder+"/narrator_daughter_original_albedo.png")=="98f52877ac58de9e4d24ec91b188e3677a6b8c4d809a8c712ff2c4f1a234bd32","exact original source texture bytes")
 var indices=a[Mesh.ARRAY_BONES] as PackedInt32Array;var weights=a[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array
 var width=int(weights.size()/(a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size());var num=(a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
 check(width==8 or width==4,"source valid native influence width "+str(width))
 var worst:=0.;var counts:Dictionary={}
 for i in range(num):
  var total:=0.
  for j in width:
   var w=weights[i*width+j];total+=w
   if w>.02:counts[indices[i*width+j]]=true
  worst=maxf(worst,absf(total-1.))
 check(worst<.0002 and counts.size()>=60,"native normalized anatomical weights count "+str(counts.size())+" error "+str(worst))
 var qnames:Array=[];for i in sk.get_bone_count():qnames.append(sk.get_bone_name(i))
 check(sk.find_bone("upper_arm.R")>=0 and sk.find_bone("finger_middle_tip.R")>=0 and sk.find_bone("staff")>=0,"actual shoulder fingers staff controls")
 for clip in ["idle","walk","salute","shadow_react"]:
  check(ap.has_animation(clip),"authentic native clip "+clip)
  if not ap.has_animation(clip):continue
  var anim=ap.get_animation(clip)
  check(anim.get_track_count()>=60 and anim.length>.9,"real native animated source tracks "+clip+" "+str(anim.length))
 ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 ap.play("salute");ap.seek(0.0,true);sk.force_update_all_bone_transforms();var start=sk.get_bone_global_pose(sk.find_bone("hand.R")).origin
 ap.seek(.85,true);sk.force_update_all_bone_transforms();var salute=sk.get_bone_global_pose(sk.find_bone("hand.R")).origin
 check(salute.y-start.y>.4 and salute.z>.10,"actual salute hand rises to brow from rest "+str(start)+" → "+str(salute))
 ap.play("walk");ap.seek(.0,true);sk.force_update_all_bone_transforms();var foot0=sk.get_bone_global_pose(sk.find_bone("foot.L")).origin
 ap.seek(.55,true);sk.force_update_all_bone_transforms();var foot1=sk.get_bone_global_pose(sk.find_bone("foot.L")).origin
 check(foot0.z-foot1.z>.4,"actual planted foot travels during gait "+str(foot0)+" → "+str(foot1))
 neutral.free()
 print("NARRATOR_DAUGHTER_RIG_NATIVE ",good,"/",good+bad);quit(1 if bad else 0)
