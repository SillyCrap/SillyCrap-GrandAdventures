extends SceneTree
const PLAN=preload("res://scripts/world/jinx_path_plan.gd")
const CADENCE=preload("res://scripts/world/jinx_rare_cadence.gd")
const STATE=preload("res://scripts/world/jinx_bad_luck_state.gd")
var stage:Node3D
var floor_:StaticBody3D
var good:=0
var bad:=0
func ck(ok:bool,label:String):
 if ok:good+=1
 else:bad+=1
 print("JINX PATH ","PASS " if ok else "FAIL ",label)
func _initialize():call_deferred("run")
func box(at:Vector3,size:Vector3)->StaticBody3D:
 var b:=StaticBody3D.new()
 var cs:=CollisionShape3D.new();var sh:=BoxShape3D.new();sh.size=size;cs.shape=sh;b.add_child(cs)
 stage.add_child(b);b.position=at
 return b
func ground(at:Vector3)->Dictionary:
 var q:=PhysicsRayQueryParameters3D.create(at+Vector3.UP,at-Vector3.UP,1)
 var hit:=stage.get_world_3d().direct_space_state.intersect_ray(q)
 return hit if not hit.is_empty() and hit.collider==floor_ else {}
func allow(_at:Vector3)->bool:return true
func run():
 stage=Node3D.new();root.add_child(stage)
 floor_=box(Vector3(0,-.25,0),Vector3(28,.5,28))
 await physics_frame;await physics_frame
 var rect:=Rect2(-12,-12,24,24);var space:=stage.get_world_3d().direct_space_state
 var no:Array[RID]=[]
 var p:=PLAN.choose(space,Vector3.ZERO,Vector3(0,0,6),rect,ground,allow,no,.27,.75,1.)
 ck(not p.is_empty(),"supported snow-road fixture gives real lateral crossing")
 var path:PackedVector3Array=p.get("points",PackedVector3Array())
 ck(path.size()>10 and path[0].x*path[-1].x<0.0 and path[0].z>3.5,"fixed route crosses future path, never spawns on player")
 ck(STATE.crosses_path(Vector3(0,0,path[0].z-4.),Vector3.BACK,path[0],path[-1]),"actual path intersects warning corridor")
 ck(PLAN.choose(space,Vector3.ZERO,Vector3.ZERO,rect,ground,allow,no,.27,.75,1.).is_empty(),"stationary character never gets route")
 var b:=box(Vector3(0,.55,path[0].z),Vector3(.12,1.1,10.))
 await physics_frame;await physics_frame
 ck(PLAN.choose(space,Vector3.ZERO,Vector3(0,0,6),rect,ground,allow,no,.27,.75,1.).is_empty(),"thin obstacle blocks all crossing candidates")
 b.queue_free();await physics_frame;await physics_frame
 ck(PLAN.choose(space,Vector3.ZERO,Vector3(0,0,6),Rect2(-1,-1,2,2),ground,allow,no,.27,.75,1.).is_empty(),"narrow protected window refuses crossing")
 ck(PLAN.choose(space,Vector3.ZERO,Vector3(0,0,6),rect,ground,func(at:Vector3):return absf(at.x)>1.,no,.27,.75,1.).is_empty(),"protected exclusion across path refuses crossing")
 floor_.queue_free();await physics_frame;await physics_frame
 floor_=box(Vector3(-3,-.25,6),Vector3(6,.5,24));await physics_frame;await physics_frame
 ck(PLAN.choose(space,Vector3.ZERO,Vector3(0,0,6),rect,ground,allow,no,.27,.75,1.).is_empty(),"unsupported cliff half refuses route")
 var c=CADENCE.new();c.reset(31)
 var n:int=0;var offered:=false
 for i in 400:
  var rows:Array=[]
  for j in 5:rows.append({"id":j+1,"at":Vector3(j*2,0,i*.9),"eligible":true,"moving":true})
  var chosen:Array=c.observe(.5,rows,false)
  if not chosen.is_empty():n=i;offered=true;break
 ck(offered and n*.9>=CADENCE.MIN_DIST and n*.9<=CADENCE.MAX_DIST+2.,"five seats do not multiply rare travel clock")
 c.resolve(true)
 ck(c.cooldown>=CADENCE.COOLDOWN and c.distance==0.,"successful path gets long cooldown, no overlapping actor")
 var absent:=true
 for i in 80:
  if not c.observe(.5,[{"id":5,"at":Vector3(i*.9,0,0),"eligible":true,"moving":true}],true).is_empty():absent=false
 ck(absent,"live actor never creates second offer")
 c.reset(31)
 var teleported:=false
 for i in 400:
  if not c.observe(.5,[{"id":2,"at":Vector3(i*100.,0,0),"eligible":true,"moving":true}],false).is_empty():teleported=true
 ck(not teleported and c.distance==0.,"teleports never accrue rare chance")
 c.reset(31)
 var npc_offer:=false
 for i in 400:
  var chosen:Array=c.observe(.5,[{"id":517,"at":Vector3(0,0,i*.9),"eligible":true,"moving":true}],false)
  if not chosen.is_empty():npc_offer=chosen[0].id==517;break
 ck(npc_offer,"eligible powered NPC identity can sponsor a rare crossing, not P1")
 c.resolve(false)
 ck(c.cooldown>=18. and c.distance==0.,"unsafe geometry cools down failed offers")
 stage.queue_free();await process_frame
 print("JINX PATH QA ",good,"/",good+bad);quit(0 if bad==0 else 1)
