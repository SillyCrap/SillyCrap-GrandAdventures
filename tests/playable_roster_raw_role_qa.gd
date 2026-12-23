extends SceneTree
## Current production Pet actors on a temporary flat floor, raw source GLB scene
## takeover avoids stale imported model caches. No world or platform guarantee.
var failures:=0
var checks:=0
var cache:Dictionary={}
var source_root:="res://"
const PATHS={"Stiffles":"assets/models/stiffles.glb","Larry":"assets/models/larry.glb","Carl":"assets/models/folk/carl.glb","Belton":"assets/models/folk/belton.glb","Alf":"assets/models/folk/alf.glb","Casey":"assets/models/folk/casey_overdrive.glb","Cheeks":"assets/models/folk/cheeks_playable_airhorn.glb","Walter":"assets/models/folk/walter_playable.glb","Granny Ram":"assets/models/folk/ram.glb","Ralph":"assets/models/folk/ralph.glb","Gomez":"assets/models/folk/gomez.glb","Chef Whiskers":"assets/models/folk/cat_frantic.glb"}
const BONES={"Stiffles":31,"Larry":32,"Carl":26,"Belton":26,"Alf":22,"Casey":75,"Cheeks":18,"Walter":24,"Granny Ram":23,"Ralph":22,"Gomez":27,"Chef Whiskers":28}
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:failures+=1;push_error(label)
func ticks(n:int)->void:
 for i in n:await physics_frame
func load_raw(path:String)->bool:
 var doc=GLTFDocument.new();var state=GLTFState.new();var e=doc.append_from_file(source_root.path_join(path),state)
 if e!=OK: return false
 var node=doc.generate_scene(state)
 if node==null:return false
 var scene=PackedScene.new();var ok=scene.pack(node)==OK;node.free()
 if not ok:return false
 scene.take_over_path("res://"+path);cache[path]=scene
 return load("res://"+path)==scene
func run()->void:
 for a in OS.get_cmdline_user_args():
  if a.begins_with("--source-root="):source_root=a.trim_prefix("--source-root=")
 for label in PATHS:
  check(load_raw(PATHS[label]),label+" raw exact model scene loaded and takes over source resource")
 check(load_raw("assets/models/folk/super_slug.glb"),"raw authentic unlocked Super Slug source")
 check(load_raw("assets/models/folk/mountain_snail.glb"),"raw authentic cave snail source for HoneySlug preload")
 if failures:quit(1);return
 var floor=StaticBody3D.new();var c=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3(200,1,200);c.shape=box;floor.add_child(c);root.add_child(floor)
 var pet_script=load("res://scripts/pet.gd")
 for def in Characters.STARTERS:
  var label:String=def.name
  var a=pet_script.new();a.setup(def,"p1_");root.add_child(a)
  var b=pet_script.new();b.setup(def,"p2_");root.add_child(b)
  a.global_position=Vector3(-9,1.2,-5);b.global_position=Vector3(-9,1.2,5)
  for pet in [a,b]:
   pet.controlled=true;pet.forced={"move":Vector3.ZERO};pet.facing=Vector3.RIGHT;pet.model_root.rotation.y=PI*.5;pet.prev_yaw=PI*.5
  var sk_a:Skeleton3D=a.model.find_children("*","Skeleton3D",true,false)[0]
  var sk_b:Skeleton3D=b.model.find_children("*","Skeleton3D",true,false)[0]
  ## The raw Carl source has 18 bones; CarlJump adds 8 true measured joints at runtime.
  var exact=sk_a.get_bone_count()==BONES[label] and sk_b.get_bone_count()==BONES[label]
  check(exact,label+" exact authored controls in two native Pet actors")
  check(sk_a!=sk_b and a.anim!=null and b.anim!=null and a.anim!=b.anim,label+" distinct skeletons and animators")
  await ticks(50)
  check(a.is_on_floor() and b.is_on_floor(),label+" grounded settle")
  var base:float=a.global_position.y;var pos:Vector3=b.global_position;var col:Transform3D=a.col.transform
  a.forced={"move":Vector3.RIGHT*.24};await ticks(24)
  check(a.cur_anim=="walk" and b.cur_anim=="idle",label+" walk / idle seat isolation")
  a.forced={"move":Vector3.RIGHT*.89};await ticks(28)
  check(a.cur_anim=="run" and b.cur_anim=="idle",label+" run / idle seat isolation")
  a.forced={"move":Vector3.BACK*.28};await ticks(28)
  check(a.is_on_floor() and a.velocity.z>.8 and a.model_root.rotation.y<.5,label+" native ground turn")
  a.forced={"move":Vector3.ZERO};await ticks(27)
  check(a.cur_anim=="idle",label+" stop / idle")
  a.forced={"move":Vector3.ZERO,"jump":true,"hold":true};await ticks(8)
  a.forced.jump=true;await ticks(5)
  a.forced={"move":Vector3.ZERO,"hold":true}
  var high:=0.
  for k in 145:
   await physics_frame;high=maxf(high,a.global_position.y-base)
  check(high>2.15 and a.is_on_floor() and a.col.transform.is_equal_approx(col) and b.global_position.distance_to(pos)<.1 and b.is_on_floor(),label+" double jump, landing and buddy unchanged: "+str(high))
  print("ROSTER ",label," controls ",sk_a.get_bone_count()," and isolation; height ",high)
  a.queue_free();b.queue_free();await process_frame;await ticks(2)
 await slug_role(pet_script)
 floor.queue_free();await process_frame
 print("ROSTER RAW ROLE ","PASS" if failures==0 else "FAIL"," ",checks-failures,"/",checks)
 quit(failures)

func slug_role(pet_script:Script)->void:
 # Grant unlock only inside this test process. Ring quest verification is separate.
 Characters.set_slug(true)
 var a=pet_script.new();a.setup(Characters.named("Super Slug"),"p1_");root.add_child(a)
 var b=pet_script.new();b.setup(Characters.named("Super Slug"),"p2_");root.add_child(b)
 a.global_position=Vector3(-9,1.2,-5);b.global_position=Vector3(-9,1.2,5)
 for p in [a,b]:p.controlled=true;p.forced={"move":Vector3.ZERO}
 await ticks(50)
 check(a.model.rig.get_bone_count()==42 and b.model.rig.get_bone_count()==42 and a.model.rig!=b.model.rig,"Slug actual 42 controls per seat")
 var mesh:MeshInstance3D=a.model.actual.find_children("*","MeshInstance3D",true,false)[0]
 var ar=mesh.mesh.surface_get_arrays(0)
 check(ar[Mesh.ARRAY_WEIGHTS].size()/ar[Mesh.ARRAY_VERTEX].size()==8,"Slug exact eight-weight authored source (not old cached four-weight form)")
 check(a.model.elbows.size()==2 and b.model.elbows.size()==2 and a.is_on_floor() and b.is_on_floor(),"Slug real hand mounts and two grounded seats")
 var base:float=a.global_position.y;var other:Vector3=b.global_position
 a.forced={"move":Vector3.RIGHT*.5,"jump":true,"hold":true};await ticks(65)
 check(a.global_position.y-base>3.0 and a.velocity.y>3.8 and b.global_position.distance_to(other)<.1 and b.is_on_floor(),"Slug genuine hold-to-fly and unaffected second player")
 a.forced={"move":Vector3.ZERO};await ticks(155)
 check(a.is_on_floor() and b.is_on_floor(),"Slug ends flight and lands")
 a.forced={"move":Vector3.ZERO,"signature":true};await ticks(45)
 var fore=a.model.rig.find_bone("forearm.L")
 check(a.model.swig>1.2 and b.model.swig==0. and a.model.rig.get_bone_pose_rotation(fore).get_angle()>.5,"Slug honey milk interaction only affects initiating actor")
 print("ROSTER Super Slug: hold-to-fly, land, milk and two independent actual 42-joint actors")
 a.queue_free();b.queue_free();await process_frame;Characters.set_slug(false)
