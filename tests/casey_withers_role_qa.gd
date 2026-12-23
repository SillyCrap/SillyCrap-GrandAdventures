extends SceneTree
## Real Pet, existing CaseyOverdrive modifier, two independent actors on a
## scoped no-world fixture. Manual animation clock is deliberate: no map,
## collision or controller changes are under test.
var passed:=0
var failed:=0
func _initialize()->void: run.call_deferred()
func check(ok:bool,label:String)->void:
 if ok:passed+=1;print("PASS ",label)
 else:failed+=1;push_error(label)
func make_casey(seat:String,x:float):
 var d:Dictionary={}
 for c:Dictionary in Characters.ALL:
  if c.model=="casey":d=c;break
 var p=load("res://scripts/pet.gd").new()
 p.setup(d,seat)
 p.process_mode=Node.PROCESS_MODE_DISABLED
 root.add_child(p);p.position.x=x
 return p
func run()->void:
 var p=make_casey("p1_",-2.0);var q=make_casey("p2_",2.0)
 await process_frame
 var s:Skeleton3D=p._casey_overdrive.get_skeleton()
 var t:Skeleton3D=q._casey_overdrive.get_skeleton()
 var m=p._casey_overdrive;var other=q._casey_overdrive
 check(s.get_bone_count()==75 and t.get_bone_count()==75,"both real Pet rigs retain 75 source controls")
 check(m._locks.size()==9 and other._locks.size()==9,"nine rooted real spring locks in each actor")
 var native=s.find_bone("casey_saddle_bottle")
 check(native>=0 and s.get_bone_parent(native)==s.find_bone("hips") and m._native_bottle==native,"authentic original hips-mounted jug")
 var corrected:=0;var maps:=0
 for mi:MeshInstance3D in p.model.find_children("*","MeshInstance3D",true,false):
  if mi.skin==null:continue
  for surf in mi.mesh.get_surface_count():
   var ar:Array=mi.mesh.surface_get_arrays(surf)
   if ar[Mesh.ARRAY_BONES]==null:continue
   var stride:=int(ar[Mesh.ARRAY_BONES].size()/ar[Mesh.ARRAY_VERTEX].size())
   if stride==8:corrected+=1
   var mat=mi.get_active_material(surf)
   if mat is ShaderMaterial or (mat is StandardMaterial3D and mat.albedo_texture!=null):maps+=1
 check(corrected>=2 and maps>0,"actual playable imported eight-slot surface and materials")
 var j=load("res://scripts/props/booze.gd").new().build(p)
 j.scripted=true;j.keep_after_drink=true;j.saddle_mount=true;j.native_saddle_shell=true
 p.add_child(j);j.process_mode=Node.PROCESS_MODE_DISABLED
 m.attached_bottle=j;m.bottle_anchor=Vector3(0.028,0.36,0.0)
 j.bottle.visible=true
 j.bottle.global_position=Vector3(-.8,.77,.22)
 p.anim.play("run");q.anim.play("idle")
 var max_face:=0.;var max_lock:=0.;var max_anchor:=0.;var max_hat:=0.
 var scalp_error:=0.;var other_error:=0.
 var lock_base:=s.find_bone("casey_lock_2_0");var lock_tip:=s.find_bone("casey_lock_2_2");var head:=s.find_bone("head")
 var head_bind:=s.get_bone_global_rest(head).affine_inverse()
 var static_root:=head_bind*s.get_bone_global_rest(lock_base).origin
 var static_tip:=head_bind*s.get_bone_global_rest(lock_tip).origin
 var hat:=s.find_bone("casey_hat")
 m.drive=1.;other.drive=0.
 for k in 120:
  s.reset_bone_poses();t.reset_bone_poses()
  p.anim.seek(fposmod(float(k)/60.,p.anim.get_animation("run").length),true)
  q.anim.seek(fposmod(float(k)/60.,q.anim.get_animation("idle").length),true)
  s.force_update_all_bone_transforms();t.force_update_all_bone_transforms()
  m._process_modification_with_delta(1./60.);other._process_modification_with_delta(1./60.)
  s.force_update_all_bone_transforms()
  max_face=maxf(max_face,m.face_plant)
  var ht:=s.get_bone_global_pose(head)
  scalp_error=maxf(scalp_error,s.get_bone_global_pose(lock_base).origin.distance_to(ht*static_root))
  max_lock=maxf(max_lock,s.get_bone_global_pose(lock_tip).origin.distance_to(ht*static_tip))
  max_anchor=maxf(max_anchor,(s.global_transform*s.get_bone_global_pose(native).origin).distance_to(j.bottle.global_transform*Vector3(0.028,0.36,0.0)))
  max_hat=maxf(max_hat,s.get_bone_pose_position(hat).distance_to(s.get_bone_rest(hat).origin))
  other_error=maxf(other_error,other.blend+other.tail_stream+other.hat_trail+other.bottle_trail)
 print("ROLE: skid=",max_face," hair=",max_lock," scalp=",scalp_error," bottle anchor=",max_anchor," hat=",max_hat," seat drift=",other_error)
 check(max_face>.95 and max_hat>.32,"original head-low muzzle skid and loose hat motion")
 check(max_lock>.025 and scalp_error<.004,"actual swinging hair tip and rooted scalp")
 check(max_anchor<.002,"actual original bottle follows proxy tie")
 check(other_error==0.,"second local actor stays independent")
 m.drive=0.
 for k in 72:
  s.reset_bone_poses();m._process_modification_with_delta(1./60.)
 check(m.blend==0. and m.hat_trail==0. and m.bottle_trail==0. and m.tail_lag<.05,"all local trailing props settle on release")
 p.free();q.free()
 print("CASEY SCOPED ROLE QA: ",passed," passed, ",failed," failed")
 quit(0 if failed==0 and passed==9 else 1)
