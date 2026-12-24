extends SceneTree
const P="res://assets/models/folk/snow_enemies/general_pom_kai/"
var pass_n:=0;var fail_n:=0
func check(ok:bool,msg:String):
 if ok:pass_n+=1
 else:fail_n+=1
 print(("PASS " if ok else "FAIL ")+msg)
func _initialize():call_deferred("run")
func knee(sk:Skeleton3D,side:String)->float:
 var p=sk.get_bone_global_pose(sk.find_bone("thigh."+side)).origin
 var q=sk.get_bone_global_pose(sk.find_bone("shin."+side)).origin
 var r=sk.get_bone_global_pose(sk.find_bone("foot."+side)).origin
 return rad_to_deg((q-p).angle_to(r-q))
func run():
 var node=(load(P+"general_pom_kai.gltf") as PackedScene).instantiate();root.add_child(node)
 var sk=node.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D;var ap=node.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer;var mi=node.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
 check(sk.get_bone_count()==67 and mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()/3==179809,"original sculpture and 67 controls")
 check((mi.mesh.surface_get_material(0) as StandardMaterial3D).albedo_texture.get_width()==2048,"original 2K texture")
 check(absf(ap.get_animation("attack").length-1.)<.00001,"existing 1 second attack timing")
 var h=sk.find_bone("hips");var c=sk.find_bone("chest");var rest_h=sk.get_bone_rest(h).origin;var rest_c=sk.get_bone_rest(c).basis.get_rotation_quaternion();var peak_dip:=0.;var peak_knee:=0.;var land_knee:=0.;var cape:=0.;var chest_pitch:=0.
 var capes:Array[int]=[]
 for nm in ["cape_middle","cape_middle_panel.L","cape_middle_panel.R","cape_hem","cape_hem_panel.L","cape_hem_panel.R"]:capes.append(sk.find_bone(nm))
 ap.play("attack");ap.pause()
 for i in range(61):
  var t=float(i)/60.;ap.seek(t,true);sk.force_update_all_bone_transforms()
  peak_dip=maxf(peak_dip,rest_h.y-sk.get_bone_pose_position(h).y)
  if t<.4:peak_knee=maxf(peak_knee,maxf(knee(sk,"L"),knee(sk,"R")))
  if t>.745 and t<.95:land_knee=maxf(land_knee,maxf(knee(sk,"L"),knee(sk,"R")))
  chest_pitch=maxf(chest_pitch,sk.get_bone_pose_rotation(c).angle_to(rest_c))
  for b in capes:cape=maxf(cape,sk.get_bone_pose_position(b).distance_to(sk.get_bone_rest(b).origin))
 check(peak_dip>.065 and peak_knee>70.,"native loaded pelvis "+str(peak_dip)+" / knee "+str(peak_knee))
 check(land_knee>55.,"native landing absorption "+str(land_knee))
 check(chest_pitch>.14,"native torso leans over loaded legs "+str(chest_pitch))
 check(cape>.09,"native physical cape controls independently follow through "+str(cape))
 ap.seek(.43,true);sk.force_update_all_bone_transforms();check(knee(sk,"L")<8 and knee(sk,"R")<12,"native loaded legs actually extend to push off")
 check(sk.get_bone_parent(sk.find_bone("staff"))==sk.find_bone("hand.R"),"original rigid staff follows actual grip")
 ap.seek(.28,true);sk.force_update_all_bone_transforms();var loaded=sk.get_bone_pose_position(h)
 ap.play("idle");ap.seek(0,true);ap.pause();sk.force_update_all_bone_transforms()
 check(sk.get_bone_pose_position(h).distance_to(rest_h)<.0001 and loaded.distance_to(sk.get_bone_pose_position(h))>.06,"loaded pelvis resets on ordinary role switch")
 var cap=sk.find_bone("cape_hem_panel.L")
 check(sk.get_bone_pose_position(cap).distance_to(sk.get_bone_rest(cap).origin)<.0001,"physical cape position resets when changing role")
 print("GENERAL_HEAVY_MOTION_QA ",pass_n,"/",pass_n+fail_n);quit(1 if fail_n else 0)
