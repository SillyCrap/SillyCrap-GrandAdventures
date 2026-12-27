extends SceneTree
class Hero extends Node3D:
 var roster_dormant:=false
class Host extends Node3D:
 var players:Array=[]
 var pets:Array=[]
 func all_pets():return pets
 func _mobile_mode():return true
var good:=0
var bad:=0
const ALT="res://assets/models/folk/cat_honey.glb"
func ck(x:bool,label:String)->void:
 if x:good+=1
 else:bad+=1
 print("CHEF ", "PASS " if x else "FAIL ",label)
func _initialize():run.call_deferred()
func pump(h,m,cond:Callable,seconds:=10.0):
 var until=Time.get_ticks_msec()+int(seconds*1000.)
 while Time.get_ticks_msec()<until:
  var t=Time.get_ticks_usec();var prev:int=m.mounted
  m.tick(h,.1,true)
  var dt=Time.get_ticks_usec()-t
  if m.mounted!=prev:print("MOUNT_TICK_US ",dt)
  if cond.call():return true
  await process_frame
 return false
func run():
 var h:=Host.new();root.add_child(h)
 var folk=load("res://scripts/folk.gd").new();folk.main=h
 var m=load("res://scripts/visual_stream.gd").new()
 var p1=Hero.new();h.add_child(p1);p1.position=Vector3.ZERO;h.players=[{"pet":p1}];h.pets=[p1]
 var p2=Hero.new();h.add_child(p2);p2.position=Vector3(900,70,0);h.players.append({"pet":p2});h.pets.append(p2)
 var actors=[]
 for row in [["Chef Purrcy","cat","cat_frantic",Vector3(1,0,2)],["Chef Whiskers","cat","cat_frantic",Vector3(900,70,2)],["Adjacent Rat","local","rat",Vector3(5,0,2)]]:
  var n=load("res://scripts/npc.gd").new().setup({"name":row[0],"role":row[1],"model":row[2],"height":.95,"at":row[3],"voice":"rat","stream_visual":true},folk)
  if row[1]=="cat":n.alt_model("cat_honey");n.extra.next_steal=30.
  h.add_child(n);n.set_physics_process(false);actors.append(n)
 var a=actors[0];var b=actors[1];var rat=actors[2]
 ck(not ResourceLoader.has_cached(ALT),"carry model starts cold")
 ck(await pump(h,m,func():return a.has_visual() and b.has_visual() and rat.has_visual()),"both seats and adjacent rat visible independently")
 ck(not is_instance_valid(a.alt) and not is_instance_valid(b.alt) and not ResourceLoader.has_cached(ALT),"far future steal means no hidden carry asset loaded")
 ck(a.model.scene_file_path==a.visual_path() and a.model.visible and a.anim.has_animation("walk") and a.face_pose!=null,"authentic primary actor, gait and face ready")
 a.clock=27.
 m.tick(h,.1,true)
 ck(m.requests.has(ALT),"imminent theft triggers shared asynchronous carry request")
 var old=a.get_instance_id()
 ck(await pump(h,m,func():return is_instance_valid(a.alt)),"predicted carry asset installed")
 ck(a.alt.scene_file_path==ALT and not a.alt.visible and a.model.visible and not is_instance_valid(b.alt),"only imminent local thief gets authentic hidden variant")
 ck(a.alt_anim.has_animation("walk") and a.alt_face_pose!=null,"original alternate movement and face restored")
 a._grabbed()
 ck(a.extra.carrying and folk.stolen==1,"real theft updates carrying and stolen counter")
 ck(a.alt.visible and not a.model.visible and a.anim==a.alt_anim,"actual swap has jar body and proper animation")
 ck(not a.can_release_visual(),"carrying still pins actual actor")
 a.extra.den=a.global_position
 a._cat()
 ck(not a.extra.carrying and a.extra.next_steal>a.clock,"real return to den consumes honey and advances theft clock")
 a.speech.visible=false # finish presentation for teardown in deterministic fixture
 ck(a.model.visible and not a.alt.visible and a.anim==a.main_anim,"drop restores original empty-paw animation")
 b.clock=27.
 ck(await pump(h,m,func():return is_instance_valid(b.alt)),"second seat gets its own variant through shared resource")
 ck(b.alt!=a.alt and b.alt.scene_file_path==ALT,"independent actual alternate instances")
 p1.position=Vector3(2000,0,0)
 ck(await pump(h,m,func():return not a.has_visual()),"first district unloads both variants")
 ck(a.get_instance_id()==old and not is_instance_valid(a.alt) and b.has_visual() and is_instance_valid(b.alt),"second district retains correct model while first frees")
 p2.position=p1.position
 ck(await pump(h,m,func():return not b.has_visual()),"last alternate model freed with second actor")
 a.clock=0.;a.extra.next_steal=30.
 p1.position=Vector3.ZERO
 ck(await pump(h,m,func():return a.has_visual()),"primary recovers on return")
 ck(not is_instance_valid(a.alt),"no reloading hidden rig until future carry")
 a._grabbed()
 ck(is_instance_valid(a.alt) and a.alt.visible and a.anim==a.alt_anim,"unpredicted immediate genuine swap acquires real carry asset safely")
 a.extra.den=a.global_position;a._cat()
 h.free();folk.free();await process_frame
 ck(m.requests.is_empty() and m.chef_alt_survey.is_empty(),"manager releases dependency ownership on teardown")
 print("CHEF ALT QA ",good,"/",good+bad)
 quit(0 if bad==0 else 1)
