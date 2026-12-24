extends SceneTree
const P="res://assets/models/folk/snow_enemies/general_pom_kai/"
var pass_n:=0;var fail_n:=0
func check(ok:bool,msg:String):
 if ok:pass_n+=1
 else:fail_n+=1
 print(("PASS " if ok else "FAIL ")+msg)
func _initialize():call_deferred("run")
func source_marker(mi:MeshInstance3D,sk:Skeleton3D,points:Array)->Vector3:
 var a=mi.mesh.surface_get_arrays(0);var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var j:PackedInt32Array=a[Mesh.ARRAY_BONES];var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS];var stride=w.size()/v.size()
 var spans:Array[Transform3D]=[]
 for i in mi.skin.get_bind_count():
  var b=mi.skin.get_bind_bone(i)
  if b<0:b=sk.find_bone(mi.skin.get_bind_name(i))
  spans.append(sk.get_bone_global_pose(b)*mi.skin.get_bind_pose(i))
 var grid={}
 for i in v.size():
  var k=Vector3i(roundi(v[i].x*10000),roundi(v[i].y*10000),roundi(v[i].z*10000))
  if not grid.has(k):grid[k]=i
 var sum:=Vector3.ZERO;var n:=0
 for p in points:
  var k=Vector3i(roundi(p[0]*10000),roundi(p[1]*10000),roundi(p[2]*10000))
  if not grid.has(k):continue
  var i:int=grid[k];var q:=Vector3.ZERO
  for j0 in stride:
   if w[i*stride+j0]>.000001:q+=(spans[j[i*stride+j0]]*v[i])*w[i*stride+j0]
  sum+=q;n+=1
 return sum/float(n) if n>0 else Vector3.INF
func run():
 var new=(load(P+"general_pom_kai.gltf") as PackedScene).instantiate();var old=(load(P+"general_pom_kai_leg_reference.gltf") as PackedScene).instantiate();root.add_child(new);root.add_child(old)
 var s=new.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D;var o=old.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D;var a=new.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer;var b=old.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
 var mi=new.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D;var oi=old.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D;var fix=JSON.parse_string(FileAccess.get_file_as_string(P+"general_pom_kai_motion_contact.json"))
 check(s.get_bone_count()==67 and absf(a.get_animation("attack").length-1.)<.0001,"original source 67 controls and strike clip timing")
 check(mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]==oi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX],"source body positions exact")
 check(mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]==oi.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV],"source UV exact")
 a.play("attack");b.play("attack");a.pause();b.pause()
 var reach:=0.;var joint:=0.;var grip:=0.;var cue:=0.
 for t in [0.,.1,.2,.2333333,.3333333,.4,.55,.74,1.]:
  a.seek(t,true);b.seek(t,true);s.force_update_all_bone_transforms();o.force_update_all_bone_transforms()
  var h=source_marker(mi,s,fix.free_claw_points);var old_h=source_marker(oi,o,fix.free_claw_points);var dd=h.distance_to(old_h);reach=maxf(reach,dd)
  if absf(t-.74)<.0001:cue=dd
  for j in ["upper_arm.L","forearm.L","hand.L"]:joint=maxf(joint,s.get_bone_pose_rotation(s.find_bone(j)).angle_to(o.get_bone_pose_rotation(o.find_bone(j))))
  for j in ["hand.R","staff"]:grip=maxf(grip,s.get_bone_global_pose(s.find_bone(j)).origin.distance_to(o.get_bone_global_pose(o.find_bone(j)).origin))
  print(t," native extra free hand ",dd)
 check(reach>.18,"actual additional authored shoulder/elbow/claw reach "+str(reach))
 check(joint>.20,"actual independent original-bind arm joints rotate more "+str(joint))
 check(grip<.00001,"held staff and right grip source transforms unchanged "+str(grip))
 check(cue<.01,"original strike-contact pose remains aligned at .74 "+str(cue))
 print("GENERAL_ARM_REACH_NATIVE ",pass_n,"/",pass_n+fail_n);quit(1 if fail_n else 0)
