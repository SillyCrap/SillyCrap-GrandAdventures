extends SceneTree
const P=preload("res://scripts/world/jinx_drop_planner.gd")
var good:=0
var bad:=0
func ck(ok:bool,label:String):
 if ok:good+=1
 else:bad+=1
 print("JINX PLAN ","PASS " if ok else "FAIL ",label)
func _initialize():call_deferred("run")
func box(parent:Node3D,at:Vector3,size:Vector3)->StaticBody3D:
 var n:=StaticBody3D.new();n.collision_layer=1
 var cs:=CollisionShape3D.new();var shape:=BoxShape3D.new();shape.size=size;cs.shape=shape;n.add_child(cs)
 parent.add_child(n);n.position=at
 return n
func run():
 var world:=Node3D.new();root.add_child(world)
 box(world,Vector3(0,-.3,0),Vector3(20,.6,20))
 var roof:=box(world,Vector3(-4,4,0),Vector3(3,.4,3))
 var target:=box(world,Vector3(1,.8,1),Vector3(.5,1.6,.5))
 await physics_frame;await physics_frame
 var space:=world.get_world_3d().direct_space_state
 var size:=Vector3(1.5,1.1,1.0)
 var plan:=P.choose(space,Vector3(1,0,1),Vector3.ZERO,size,[target.get_rid()])
 ck(not plan.is_empty() and plan.ground.is_equal_approx(Vector3(1,0,1)) and absf(plan.spawn.y-7.55)<.02,"actual target exclusion and supported sky column")
 ck(P.still_clear(space,plan,size,[target.get_rid()]),"exact frozen drop recheck preserves captured target")
 ck(P.choose(space,Vector3(-4,0,0),Vector3.ZERO,size).is_empty(),"actual overhead roof blocks drop")
 ck(P.choose(space,Vector3(9.75,0,0),Vector3.ZERO,size).is_empty(),"unsupported footprint at cliff refused")
 ck(P.choose(space,Vector3(4,6,4),Vector3.ZERO,size).is_empty(),"player too high above support refused")
 var moving:=P.choose(space,Vector3(3,0,3),Vector3(30,0,0),size)
 ck(not moving.is_empty() and absf(moving.lead.length()-1.35)<.001 and moving.ground.x>3.0,"bounded predictive lead, not permanent tracking")
 var original:=plan.duplicate()
 var block:=box(world,Vector3(1,4.5,1),Vector3(.4,.8,.4))
 await physics_frame;await physics_frame
 ck(not P.still_clear(space,plan,size,[target.get_rid()]) and plan==original,"new obstruction cancels captured drop without retarget")
 ck(P.choose(space,Vector3(3,0,3),Vector3.ZERO,Vector3(6,1,1)).is_empty() and P.choose(space,Vector3(3,0,3),Vector3.ZERO,size,[],NAN).is_empty(),"invalid object and drop sizes refused")
 world.queue_free();await process_frame
 print("JINX PLAN QA ",good,"/",good+bad);quit(0 if bad==0 else 1)
