extends SceneTree
const SRC="res://assets/models/characters/narrator_son/narrator_son_motion.gltf"
const STATIC="res://assets/models/characters/narrator_son/narrator_son.gltf"
var good:=0
var bad:=0
func check(ok:bool,msg:String):
 if ok:good+=1;print("PASS "+msg)
 else:bad+=1;push_error(msg)
func _initialize():run.call_deferred()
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
 check(sk.get_bone_count()==52,"52 fitted original source controls")
 check(mesh.skin!=null and mesh.skin.get_bind_count()==52,"all 52 native skin bindings present")
 var neutral=(load(STATIC) as PackedScene).instantiate()
 var sm=neutral.find_children("*","MeshInstance3D",true,false)
 var base=neutral as MeshInstance3D if neutral is MeshInstance3D else sm[0] as MeshInstance3D
 var a=mesh.mesh.surface_get_arrays(0);var b=base.mesh.surface_get_arrays(0)
 check((a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()==(b[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(),"original geometry source vertex count preserved")
 check(mesh.mesh.get_aabb().size.is_equal_approx(base.mesh.get_aabb().size) and (a[Mesh.ARRAY_TEX_UV] as PackedVector2Array).size()==(b[Mesh.ARRAY_TEX_UV] as PackedVector2Array).size(),"native same source dimensions and complete UVs")
 check((a[Mesh.ARRAY_INDEX] as PackedInt32Array).size()==(b[Mesh.ARRAY_INDEX] as PackedInt32Array).size(),"source exact triangle count; Godot may reorder native vertex/index arrays")
 var folder=SRC.get_base_dir()
 check(FileAccess.get_sha256(folder+"/narrator_son_source_0.bin")=="38940949ef9ac607d05f427ac7e12a94dca7b56603efc5c2052061adb53fbb82" and FileAccess.get_sha256(folder+"/narrator_son_source_1.bin")=="fc50b4d946ea1a4e298c4d7c1b5ca011a35a6bd89c110e4734a06870548f4b71" and FileAccess.get_sha256(folder+"/narrator_son_source_2.bin")=="8ca02830e933b17ae8fad2d4bf24830bbdcc867a1ca772619b3957e9a28477c0" and FileAccess.get_sha256(folder+"/narrator_son_source_3.bin")=="9a200b33cd9cfab189192883b62e03d8bbb881ad664eb21920ab4dc661a2aa5f","exact source position, normal, UV and index buffer hashes")
 check(FileAccess.get_sha256(folder+"/Meshy_AI_Xiao_Bao_the_Feral_Mountain_Brat_20261224_texture.png")=="4b0f11fe2095627fd544cfb2fb20d95db0df6c081052e38581aacb902b5e3c0a","exact source original PNG bytes")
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
 check(worst<.0002 and counts.size()>=45,"native normalized anatomical weights count "+str(counts.size())+" error "+str(worst))
 var qnames:Array=[];for i in sk.get_bone_count():qnames.append(sk.get_bone_name(i))
 check(sk.find_bone("upper_arm.R")>=0 and sk.find_bone("finger_middle_tip.R")>=0 and sk.find_bone("hip_pickaxe.R")>=0,"actual shoulder fingers and hip pickaxe controls")
 for clip in ["idle","walk","salute","shadow_react"]:
  check(ap.has_animation(clip),"authentic native clip "+clip)
  if not ap.has_animation(clip):continue
  var anim=ap.get_animation(clip)
  check(anim.get_track_count()>=35 and anim.length>.9,"real native animated source tracks "+clip+" "+str(anim.length)+" tracks "+str(anim.get_track_count()))
 ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 ap.play("salute");ap.seek(0.0,true);sk.force_update_all_bone_transforms();var start=sk.get_bone_global_pose(sk.find_bone("hand.R")).origin
 ap.seek(.85,true);sk.force_update_all_bone_transforms();var salute=sk.get_bone_global_pose(sk.find_bone("hand.R")).origin
 check(salute.y-start.y>.4 and salute.z>.10,"actual salute hand rises to brow from rest "+str(start)+" → "+str(salute))
 ap.play("walk");ap.seek(.0,true);sk.force_update_all_bone_transforms();var foot0=sk.get_bone_global_pose(sk.find_bone("foot.L")).origin
 ap.seek(.55,true);sk.force_update_all_bone_transforms();var foot1=sk.get_bone_global_pose(sk.find_bone("foot.L")).origin
 check(foot0.z-foot1.z>.4,"actual planted foot travels during gait "+str(foot0)+" → "+str(foot1))
 neutral.free()
 print("NARRATOR_SON_RIG_NATIVE ",good,"/",good+bad);quit(1 if bad else 0)
