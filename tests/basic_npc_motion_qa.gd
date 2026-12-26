extends SceneTree
const BASIC=preload("res://scripts/basic_motion.gd")
const WALK=preload("res://scripts/character_walk.gd")
const CAST_NAMES={"yak":"Moo Shu","rat":"Rusty","bear":"The Bear"}
var checks=0
var failures=0
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:failures+=1;printerr("FAIL ",label)
func _initialize()->void:call_deferred("run")
func fixture(definition:Dictionary):
 var npc=load("res://scripts/npc.gd").new().setup(definition.duplicate(true),null)
 root.add_child(npc);npc.set_physics_process(false);return npc
func run()->void:
 var cast=load("res://scripts/folk.gd").CAST
 var all=[]
 for profile in BASIC.APPROVED:
  if not profile.begins_with("npc/"):continue
  var model=profile.get_slice("/",1);var def={}
  for row in cast:
   if row.model==model and row.name==CAST_NAMES[model]:def=row;break
  check(not def.is_empty(),"actual canonical cast "+model)
  if def.is_empty():continue
  var p=fixture(def);var q=fixture(def);all.append(p);all.append(q)
  var sk= p.model.find_children("*","Skeleton3D",true,false)[0]
  var sk2=q.model.find_children("*","Skeleton3D",true,false)[0]
  var lib=p.anim.get_animation_library(&"");var stock:AnimationLibrary
  for cache_key in BASIC._libraries:
   if BASIC._libraries[cache_key]==lib:stock=cache_key[0];break
  check(stock!=null and stock!=lib,"actual Npc.setup installed verified delta "+model)
  if stock==null:continue
  check(lib==q.anim.get_animation_library(&"") and sk!=sk2,"two actual NPC instances share clips, not bones "+model)
  check(p.roam==float(def.get("roam",5.0)) and p.state==String(def.get("state","idle")) and p.home==def.at,"authored NPC state/home/roam unchanged "+model)
  var payload=load(BASIC.APPROVED[profile]) as AnimationLibrary
  check(BASIC.compatible(p.anim,sk,model,"npc",payload) and not BASIC.compatible(p.anim,sk,model,"playable",payload),"NPC role exact; playable denied "+model)
  for key in stock.get_animation_list():
   check(lib.has_animation(key),"original action present "+model+"/"+String(key))
   if key not in [&"idle",&"walk"]:check(stock.get_animation(key)==lib.get_animation(key),"original exact action "+model+"/"+String(key))
   else:
    var old=stock.get_animation(key);var new=lib.get_animation(key);var delta=payload.get_animation(key)
    check(old!=new and old.length==new.length and new.loop_mode==Animation.LOOP_LINEAR,"selected native clip only "+model+"/"+String(key))
    for index in old.get_track_count():
     var path=old.track_get_path(index);var kind=old.track_get_type(index)
     if delta.find_track(path,kind)>=0:continue
     var live=new.find_track(path,kind);var same=live>=0 and old.track_get_key_count(index)==new.track_get_key_count(live)
     if same:
      for j in old.track_get_key_count(index):same=same and old.track_get_key_value(index,j)==new.track_get_key_value(live,j) and old.track_get_key_time(index,j)==new.track_get_key_time(live,j)
     check(same,"untouched actual basic key "+model+"/"+String(key)+" "+String(path))
    for index in delta.get_track_count():
     var live=new.find_track(delta.track_get_path(index),delta.track_get_type(index));var same=live>=0 and delta.track_get_key_count(index)==new.track_get_key_count(live)
     if same:
      for j in delta.track_get_key_count(index):same=same and delta.track_get_key_value(index,j)==new.track_get_key_value(live,j) and delta.track_get_key_time(index,j)==new.track_get_key_time(live,j)
     check(same,"actual candidate delta key "+model+"/"+String(key))
  # Scoped actual NPC locomotion selector, not a world spawn or changed routine.
  p.state="idle";p._drive_anim(.65,1.0/60.0);check(p.cur_anim=="walk","actual NPC walk selector "+model)
  p.anim.advance(.2)
  q.puppet=true;q.net_pos=q.global_position;q.net_anim="walk";q._physics_process(1.0/60.0);q.anim.advance(.1)
  check(q.cur_anim=="walk" and q.anim.current_animation==&"walk","actual NPC existing wire-name puppet path "+model)
  p._drive_anim(p.speed*2,1.0/60.0);check(p.cur_anim=="run" and p.anim.get_animation("run")==stock.get_animation("run"),"original run selected "+model)
  p.play_act();check(p.cur_anim=="act" and p.anim.get_animation("act")==stock.get_animation("act"),"original role gesture selected "+model)
  p.act_until=0;p._drive_anim(0,1.0/60.0);check(p.cur_anim=="idle","return to actual patched idle "+model)
 print("BASIC NPC RUNTIME QA ",checks-failures,"/",checks)
 for npc in all:npc.queue_free()
 BASIC._libraries.clear();WALK._libraries.clear();await process_frame;quit.call_deferred(0 if failures==0 else 1)
