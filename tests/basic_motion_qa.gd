extends SceneTree
const BASIC=preload("res://scripts/basic_motion.gd")
const WALK=preload("res://scripts/character_walk.gd")
const GAIT=preload("res://scripts/visual/larry_gait.gd")
var checks=0
var failures=0
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:failures+=1;printerr("FAIL ",label)
func _initialize()->void:call_deferred("run")
func fixture(who:String,prefix:String,at:Vector3):
 var p=load("res://scripts/pet.gd").new();p.setup(who,prefix);p.position=at;root.add_child(p);p.set_physics_process(false);return p
func run()->void:
 var floor=StaticBody3D.new();var col=CollisionShape3D.new();var slab=BoxShape3D.new();slab.size=Vector3(90,1,30);col.shape=slab;floor.position.y=-.5;floor.add_child(col);root.add_child(floor)
 var p=fixture("larry","p1_",Vector3(-2,.07,0));var q=fixture("stiffles","p2_",Vector3(2,.07,0));var remote=fixture("larry","p3_",Vector3(6,.07,0));remote.puppet=true
 check(BASIC._libraries.size()==1,"actual Pet setup selected exactly one approved playable profile")
 var current=p.anim.get_animation_library(&"");var stock:AnimationLibrary=BASIC._libraries.keys()[0][0] if BASIC._libraries.size()==1 else null
 if stock==null:p.queue_free();q.queue_free();remote.queue_free();floor.queue_free();await process_frame;quit(1);return
 check(current!=stock and current==remote.anim.get_animation_library(&""),"actual two Larrys reuse one private library")
 check(q.anim.get_animation_library(&"")!=current,"P2 Stiffles keeps separate character library")
 var payload=load("res://animations/basic/playable_larry.res") as AnimationLibrary
 check(not BASIC.compatible(q.anim,q.rig.sk,"larry","playable",payload),"foreign skeleton denied")
 check(not BASIC.compatible(p.anim,p.rig.sk,"larry","npc",payload),"unapproved NPC role denied")
 check(BASIC.compatible(p.anim,p.rig.sk,"larry","playable",payload),"exact profile and rig accepted")
 for key in stock.get_animation_list():
  check(current.has_animation(key),"legacy action retained "+String(key))
  if key not in [&"idle",&"walk"]:check(current.get_animation(key)==stock.get_animation(key),"legacy exact same resource "+String(key))
  else:
   var old=stock.get_animation(key);var new=current.get_animation(key);var delta=payload.get_animation(key)
   check(old!=new and old.length==new.length and new.loop_mode==Animation.LOOP_LINEAR,"actual basic replaced only private clip "+String(key))
   for index in old.get_track_count():
    var path=old.track_get_path(index);var kind=old.track_get_type(index)
    if delta.find_track(path,kind)>=0:continue
    var live=new.find_track(path,kind)
    var same=live>=0 and old.track_get_key_count(index)==new.track_get_key_count(live)
    if same:
     for j in old.track_get_key_count(index):
      same=same and old.track_get_key_value(index,j)==new.track_get_key_value(live,j) and old.track_get_key_time(index,j)==new.track_get_key_time(live,j)
    check(same,"unselected animated track exact "+String(key)+" "+String(path)+"/"+str(kind))
   for index in delta.get_track_count():
    var path=delta.track_get_path(index);var kind=delta.track_get_type(index);var live=new.find_track(path,kind)
    var same=live>=0 and delta.track_get_key_count(index)==new.track_get_key_count(live)
    if same:
     for j in delta.track_get_key_count(index):same=same and delta.track_get_key_value(index,j)==new.track_get_key_value(live,j) and delta.track_get_key_time(index,j)==new.track_get_key_time(live,j)
    check(same,"actual delta exact "+String(key)+" "+String(path)+"/"+str(kind))
 check(p.rig.sk!=remote.rig.sk and p.model.find_child("LarryClothSolver",true,false)!=null and q.model.find_child("LarryClothSolver",true,false)==null,"independent skeletons and original scarf controller")
 for tick in 12:
  await physics_frame
  for actor in [p,q]:actor.velocity=Vector3(0,-2,0);actor.move_and_slide()
 check(p.is_on_floor() and q.is_on_floor(),"actual physically grounded local pair")
 var original_pos=q.global_position
 p.velocity=Vector3(1.8,0,0);p._animate(1.0/60.0);check(p.cur_anim=="walk","actual Pet walk selection")
 p.anim.advance(.4);var first_pose=p.rig.sk.get_bone_pose_rotation(p.rig.sk.find_bone("FL_lower"))
 remote.net_pos=remote.global_position;remote.net_anim="walk";remote._puppet_step(1.0/60.0);remote.anim.advance(.15)
 check(remote.cur_anim=="walk" and remote.anim.current_animation==&"walk","actual network puppet chooses same basic clip by existing wire name")
 check(not first_pose.is_equal_approx(remote.rig.sk.get_bone_pose_rotation(remote.rig.sk.find_bone("FL_lower"))),"remote/local pose phase independent")
 check(q.global_position.is_equal_approx(original_pos),"other local seat unaffected by animation")
 p.velocity=Vector3(7,0,0);p._animate(1.0/60.0);check(p.cur_anim=="run" and p.anim.get_animation("run")==stock.get_animation("run"),"original native run transition retained")
 p.scooting=true;p._animate(1.0/60.0);check(p.cur_anim=="scoot" and p.anim.get_animation("scoot")==stock.get_animation("scoot"),"original butt-scoot retained")
 p.scooting=false;p.glide=1.0;p._animate(1.0/60.0);check(p.cur_anim=="leap" and p.anim.get_animation("leap")==stock.get_animation("leap"),"original glide leap retained")
 p.glide=0.0;p.velocity=Vector3.ZERO;p._animate(1.0/60.0);check(p.cur_anim=="idle","actual return to patched idle")
 print("BASIC RUNTIME QA ",checks-failures,"/",checks)
 p.queue_free();q.queue_free();remote.queue_free();floor.queue_free();BASIC._libraries.clear();WALK._libraries.clear();GAIT._cache.clear();await process_frame;quit.call_deferred(0 if failures==0 else 1)
