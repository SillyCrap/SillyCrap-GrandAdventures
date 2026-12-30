extends SceneTree
const DIRECTOR=preload("res://scripts/world/jinx_bad_luck_director.gd")
class Hero extends StaticBody3D:
 var fainted:=false
 var roster_dormant:=false
 var bubble_visit:=false
 var frozen:=false
 var puppet:=false
 var death_active:=false
 var velocity:=Vector3.ZERO
 var facing:=Vector3.BACK
 var knocks:=0
 func knocked(_dir:Vector3):knocks+=1
class Host extends Node3D:
 var active:=true
 var guest:=false
 var net=null
 var in_cutscene:=false
 var players:Array=[]
 var menus:Array=[]
 func is_playing()->bool:return active
 func menu_for(slot:int):return self if menus.has(slot) else null
 func dungeon_has_visit(_slot:int)->bool:return false
var good:=0
var bad:=0
func ck(ok:bool,label:String):
 if ok:good+=1
 else:bad+=1
 print("JINX DIRECTOR ","PASS " if ok else "FAIL ",label)
func _initialize():call_deferred("run")
func box(parent:Node3D,at:Vector3,size:Vector3):
 var b:=StaticBody3D.new()
 var s:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=size;s.shape=sh;b.add_child(s)
 parent.add_child(b);b.position=at;return b
func run():
 var h:=Host.new();root.add_child(h)
 box(h,Vector3(0,-.3,0),Vector3(44,.6,44))
 var a:=Hero.new();var col:=CollisionShape3D.new();var shape:=BoxShape3D.new();shape.size=Vector3(.7,1.2,.7);col.shape=shape;col.position.y=.6;a.add_child(col);h.add_child(a)
 var remote:=Hero.new();h.add_child(remote);remote.position=Vector3(9,0,9)
 h.players=[{"slot":1,"remote":false,"leaving":false,"pet":a},{"slot":2,"remote":true,"leaving":false,"pet":remote}]
 var director=DIRECTOR.new().setup(h);h.add_child(director);director._rng.seed=234
 ck(not director.claim_actual_hit(a,1,91),"ordinary actor cannot mint curse without authenticated Jinx encounter")
 ck(director.state.begin(1,91,38,45.),"explicit review-only personal state seeded; no public Jinx spawn")
 h.menus=[1];var remain:float=director.state.seconds_left(1)
 for i in 100:await physics_frame
 ck(absf(director.state.seconds_left(1)-remain)<.001 and director._drops_started==0,"paused seat holds its own timer and no drop")
 h.menus=[]
 var saw_warning:=false
 var dodged:=false
 var saw_piano:=false
 var saw_anchor:=false
 var remembered_ground:=Vector3.INF
 var caught:=false
 for i in 3100:
  await physics_frame
  if director.pending.has(1):
   var r:Dictionary=director.pending[1]
   saw_warning=true
   saw_piano=saw_piano or r.kind=="piano"
   saw_anchor=saw_anchor or r.kind=="anchor"
   if director._drops_started==0 and not dodged:
    remembered_ground=r.plan.ground
    a.position=Vector3(4,0,0)
    dodged=true
   elif director._drops_started==0:
    caught=caught or r.plan.ground.distance_to(remembered_ground)>.001
  if director._drops_started>=2 and a.knocks>=1 and director._cleanup_workers>0:break
 ck(saw_warning and saw_piano and saw_anchor,"actual two asset providers used with pre-drop shadow")
 ck(dodged and not caught,"first warning target locked, player can move away")
 ck(director._drops_started>=2 and a.knocks>=1 and director._actual_hits==a.knocks and remote.knocks==0,"genuine actual contact with intended seat invokes only normal knock")
 ck(director._cleanup_workers>0,"after actual material drops the authentic cleanup route dispatches workers")
 ck(h.active and director.state.seconds_left(1)>=0.0,"normal host and timer remain intact")
 h.active=false;await physics_frame;await physics_frame
 ck(director.state.active.is_empty() and director.pending.is_empty() and director.live.is_empty(),"world stop clears active drop state and queued visuals")
 h.queue_free();await process_frame
 print("JINX DIRECTOR QA ",good,"/",good+bad);quit(0 if bad==0 else 1)
