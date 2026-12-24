extends SceneTree
const Helper=preload("res://scripts/general_secondary_motion.gd")
const P="res://assets/models/folk/snow_enemies/general_pom_kai/general_pom_kai.gltf"
var pass_n:=0;var fail_n:=0
func check(ok:bool,msg:String):
 if ok:pass_n+=1
 else:fail_n+=1
 print(("PASS " if ok else "FAIL ")+msg)
func _initialize():call_deferred("run")
func quat(q:Quaternion)->Array:return [q.x,q.y,q.z,q.w]
func v3(p:Vector3)->Array:return [p.x,p.y,p.z]
func setup()->Array:
 var a=CharacterBody3D.new();root.add_child(a);var m=(load(P) as PackedScene).instantiate();a.add_child(m)
 var sk=m.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D;var ap=m.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
 var h=Helper.attach(m,a,ap);return [a,m,sk,ap,h]
func run():
 var row=setup();var actor=row[0] as CharacterBody3D;var model=row[1] as Node3D;var sk=row[2] as Skeleton3D;var ap=row[3] as AnimationPlayer;var h=row[4]
 check(h!=null and h.cloth!=null and h.capes.size()==9,"actual source cloth modifier installs with nine existing controls")
 if h==null or h.cloth==null:quit(1);return
 check(Helper.attach(model,actor,ap)==h,"runtime helper attach idempotent")
 check(sk.get_bone_count()==67,"original source rig count untouched")
 h.active=false # deterministic explicit modifier samples; actual automatic callback exercised below separately.
 var names:Array=[];for j in sk.get_bone_count():names.append(sk.get_bone_name(j))
 var frames:Array=[];var peak:=0.;var armor_peak:=0.;var role_peaks={}
 for clip in ["idle","walk","run","hit"]:
  h._primed=false
  ap.play(clip)
  var role_peak:=0.
  for f in range(90):
   var t=float(f)/60.;var len=ap.get_animation(clip).length;sk.reset_bone_poses();ap.seek(fmod(t,len),true);sk.force_update_all_bone_transforms()
   var vel=Vector3.ZERO
   if clip=="walk":vel=Vector3(.65*sin(t*TAU*.75),0.,2.1*smoothstep(0.,.25,t))
   elif clip=="run":vel=Vector3(1.2*sin(t*TAU*.75),0.,3.5*smoothstep(0.,.2,t))
   elif clip=="hit":vel=Vector3(-1.3*exp(-4*t),.4*sin(t*TAU*2.)*exp(-3*t),-3.*exp(-4*t))
   actor.velocity=vel;actor.position+=vel/60.
   var before_q:Array=[];var before_t:Array=[]
   for j in sk.get_bone_count():before_q.append(quat(sk.get_bone_pose_rotation(j)));before_t.append(v3(sk.get_bone_pose_position(j)))
   h._process_modification_with_delta(1./60.);sk.force_update_all_bone_transforms()
   peak=maxf(peak,h.max_displacement);role_peak=maxf(role_peak,h.max_displacement);armor_peak=maxf(armor_peak,h._armor.length())
   if f%5==0:
    var q:Array=[];var tr:Array=[]
    for j in sk.get_bone_count():q.append(quat(sk.get_bone_pose_rotation(j)));tr.append(v3(sk.get_bone_pose_position(j)))
    frames.append({"role":clip,"t":t,"q":q,"tr":tr,"old_q":before_q,"old_tr":before_t,"cape":h.max_displacement,"armor":h._armor.length()})
  role_peaks[clip]=role_peak
  print(clip," actual cape max ",role_peak)
 check(peak>.03 and peak<=.1251,"actual runtime cape motion bounded and visible "+str(peak))
 check(armor_peak>.012 and armor_peak<=.131,"actual runtime spring follows movement and recoil "+str(armor_peak))
 for clip in ["attack","emerge","defeated"]:
  sk.reset_bone_poses();ap.play(clip);ap.seek(.25,true);sk.force_update_all_bone_transforms()
  var pos=sk.get_bone_pose_position(sk.find_bone("cape_hem_panel.L"));var rot=sk.get_bone_pose_rotation(sk.find_bone("pauldron.L"))
  h._process_modification_with_delta(1./60.);sk.force_update_all_bone_transforms()
  check(not h.active_motion and sk.get_bone_pose_position(sk.find_bone("cape_hem_panel.L")).is_equal_approx(pos) and sk.get_bone_pose_rotation(sk.find_bone("pauldron.L")).is_equal_approx(rot),clip+" unchanged, no duplicate runtime simulation")
 # Actual engine SkeletonModifier callback on a separate instance, no manual update.
 var other=setup();var oa=other[0] as CharacterBody3D;var op=other[3] as AnimationPlayer;var oh=other[4];op.play("walk")
 for i in range(25):
  oa.velocity=Vector3(0,0,2.2);oa.position+=oa.velocity/60.
  await process_frame
 check(oh!=h and oh.active_motion and oh.max_displacement>.001,"actual automatic SkeletonModifier callback active on separate actor")
 actor.queue_free();await process_frame;await process_frame
 check(not is_instance_valid(h) and is_instance_valid(oh),"per-actor cleanup, no shared state")
 var file=FileAccess.open("res://live_native_samples.json",FileAccess.WRITE);file.store_string(JSON.stringify({"names":names,"frames":frames,"role_peaks":role_peaks}));file.close()
 print("GENERAL_RUNTIME_SECONDARY_NATIVE ",pass_n,"/",pass_n+fail_n);quit(1 if fail_n else 0)
