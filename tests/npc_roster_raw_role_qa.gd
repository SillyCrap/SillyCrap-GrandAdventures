extends SceneTree
## Scoped actual Npc.setup + animation driver, fresh raw GLTF scene resources.
## Not a substitute for AI navigation, complete world installation or device testing.
var source_root := "res://"
var cache: Dictionary = {}
var failures := 0
var checks := 0
const SPECS = [
 ["Carl","carl","carl",18],["Belton","belton","belton",26],["Alf","alf","alf",22],
 ["Casey","casey","casey",25],["Cheeks","cheeks","cheeks",18],
 ["Gomez","gomez","gomez",27],["Walter","walter","walter",24],
 ["Granny Ram","ram","ram",23],["Rusty","rat","rat",27],["Pip","ratkid","ratkid",27],
 ["Ralph","ralph","ralph",23],["Medusa","medusa","medusa",70],
 ["Officer Brock","cop","badger",24],["Moo Shu","yak","yak",18],
 ["The Bear","bear","bear",22],["Queen Bee","queenbee","queenbee",43],
 ["Baby Cheeks","camp_chick","chick",21],["Chef Whiskers","cat","cat_frantic",28],
 ["Honey Thief","local","cat_honey",27],["Ja-Wu","herder","jui_herder",26],
 ["Brother Hush","goat","goat",31],["Larry kin","local","llama",32]
]
func _initialize()->void: run.call_deferred()
func check(ok:bool,label:String)->void:
 checks += 1
 if not ok:
  failures += 1
  push_error(label)
func load_raw(path:String)->bool:
 var doc := GLTFDocument.new()
 var st := GLTFState.new()
 if doc.append_from_file(source_root.path_join(path),st)!=OK: return false
 var node := doc.generate_scene(st)
 if node==null:return false
 var scene := PackedScene.new()
 var ok := scene.pack(node)==OK
 node.free()
 if not ok:return false
 scene.take_over_path("res://"+path)
 cache[path]=scene
 return ResourceLoader.load("res://"+path)==scene
func rig(n)->Skeleton3D:
 var nodes:Array=n.model.find_children("*","Skeleton3D",true,false)
 return nodes[0] if not nodes.is_empty() else null
func angles(sk:Skeleton3D)->Array[Quaternion]:
 var result:Array[Quaternion]=[]
 for i in sk.get_bone_count():result.append(sk.get_bone_pose_rotation(i))
 return result
func distance(a:Array[Quaternion],b:Array[Quaternion])->float:
 var v:=0.
 for i in mini(a.size(),b.size()):v=maxf(v,a[i].angle_to(b[i]))
 return v
func exact_delta(a:Array[Quaternion],b:Array[Quaternion])->float:
 var v:=0.
 for i in mini(a.size(),b.size()):
  v=maxf(v,minf((a[i]-b[i]).length(),(a[i]+b[i]).length()))
 return v
func sample_motion(n,sk:Skeleton3D,flat:float)->float:
 # Actual animation driver, with observed frames from the genuine native rig.
 n._drive_anim(flat,1./60.)
 n.anim.advance(0.0)
 var original:=angles(sk)
 var largest:=0.
 for i in 90:
  n._drive_anim(flat,1./60.)
  n.anim.advance(1./60.)
  largest=maxf(largest,distance(original,angles(sk)))
 return largest
func actor(npc_script:Script,spec:Array,ordinal:int):
 var d:Dictionary={"name":spec[0],"role":spec[1],"model":spec[2],"height":1.0}
 # Original named CAST height, gait and speed (other forms use scoped test defaults).
 var cast={
  "Carl":[1.35,"walk",1.6],"Belton":[1.55,"walk",1.5],"Alf":[1.45,"walk",1.1],
  "Casey":[1.75,"stagger",1.4],"Cheeks":[.8,"waddle",1.3],"Gomez":[1.25,"walk",1.4],
  "Walter":[.85,"waddle",.9],"Granny Ram":[1.15,"walk",.7],"Rusty":[.95,"walk",1.3],
  "Pip":[.55,"hop",1.4],"Ralph":[.9,"hop",1.5],"Medusa":[1.6,"walk",.5],
  "Officer Brock":[1.2,"walk",.9],"Moo Shu":[1.9,"walk",1.7],
  "The Bear":[3.0,"walk",1.4],"Queen Bee":[.38,"hover",.8]
 }
 if cast.has(spec[0]):
  var entry:Array=cast[spec[0]]
  d.height=entry[0];d.gait=entry[1];d.speed=entry[2]
 d.name=spec[0]+" QA "+str(ordinal)
 d.at=Vector3(ordinal*4.,0.,0.)
 d.vary=false
 var npc=npc_script.new().setup(d,null)
 npc.process_mode=Node.PROCESS_MODE_DISABLED
 root.add_child(npc)
 return npc
func run()->void:
 seed(1874)
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--source-root="):source_root=arg.trim_prefix("--source-root=")
 for s in SPECS:
  var p: String = "assets/models/folk/%s.glb"%s[2]
  if s[2]=="goat":p="assets/models/stiffles.glb"
  elif s[2]=="llama":p="assets/models/larry.glb"
  check(load_raw(p),str(s[0])+" exact uncached raw scene")
 if failures:quit(1);return
 var npc_script:=load("res://scripts/npc.gd") as Script
 for s in SPECS:
  var a=actor(npc_script,s,1)
  var b=actor(npc_script,s,2)
  if not is_instance_valid(a) or not is_instance_valid(b):
   check(false,str(s[0])+" actor setup failed")
   if is_instance_valid(a):a.free()
   if is_instance_valid(b):b.free()
   continue
  var sk:=rig(a)
  var sk_b:=rig(b)
  check(sk!=null and sk_b!=null and a.anim!=null and b.anim!=null,str(s[0])+" both actual rig and animator")
  if sk==null or sk_b==null or a.anim==null or b.anim==null:
   a.free();b.free()
   continue
  check(sk!=sk_b and a.anim!=b.anim,str(s[0])+" individual instances")
  var expected:int=s[3]
  check(sk.get_bone_count()==expected and sk_b.get_bone_count()==expected,str(s[0])+" expected source count, got "+str(sk.get_bone_count()))
  check(a.anim.has_animation("idle") and a.anim.get_animation("idle").loop_mode==Animation.LOOP_LINEAR,str(s[0])+" real looping idle")
  a.state="idle";a.clock=0.;a.next_fidget=1000.
  b.state="idle";b.clock=0.;b.next_fidget=1000.
  var before_b:=angles(sk_b)
  var idle_span:=sample_motion(a,sk,0.)
  check(idle_span>.009,str(s[0])+" idle pose actually changes "+str(idle_span))
  var walk_span:=0.;var run_span:=0.;var act_span:=0.
  if a.anim.has_animation("walk"):
   walk_span=sample_motion(a,sk,a.speed)
   check(a.cur_anim=="walk" and walk_span>.02 and a.anim.get_animation("walk").loop_mode==Animation.LOOP_LINEAR,str(s[0])+" locomotion uses live looping walk")
   if a.anim.has_animation("run"):
    run_span=sample_motion(a,sk,a.speed*2.)
    check(a.cur_anim=="run" and run_span>.02 and a.anim.get_animation("run").loop_mode==Animation.LOOP_LINEAR,str(s[0])+" locomotion uses live looping run")
  if a.anim.has_animation("act"):
   a.play_act()
   a.anim.advance(.14)
   var at:=angles(sk)
   a.anim.advance(minf(.36,a.anim.get_animation("act").length*.33))
   act_span=distance(at,angles(sk))
   check(a.cur_anim=="act" and a.act_until>a.clock and act_span>.009,str(s[0])+" one-off act changes actual joint pose")
   a.clock=a.act_until+.01
   a._drive_anim(0.,1./60.)
   check(a.cur_anim=="idle",str(s[0])+" one-off returns to idle")
  var other_delta:=exact_delta(before_b,angles(sk_b))
  check(other_delta<.00001 and b.cur_anim=="idle",str(s[0])+" second actor unchanged "+str(other_delta))
  print("NPC-ROLE ",s[0]," bones=",sk.get_bone_count()," idle=",idle_span," walk=",walk_span," run=",run_span," act=",act_span)
  a.free();b.free()
  await process_frame
 print("NPC RAW ROLE ","PASS" if failures==0 else "FAIL"," ",checks-failures,"/", checks)
 quit(failures)
