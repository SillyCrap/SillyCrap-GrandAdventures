extends SceneTree
class Cargo extends CharacterBody3D:
 var facing:=Vector3.FORWARD
func _initialize()->void:run.call_deferred()
var checks:=0
func need(ok:bool,label:String)->bool:
 if ok:checks+=1;print("BIRD_RIG_PASS ",label);return true
 printerr("BIRD_RIG_FAIL ",label);quit(1);return false
func run()->void:
 var world:=Node3D.new();root.add_child(world);current_scene=world
 var cargo:=Cargo.new()
 var col:=CollisionShape3D.new();var shape:=CapsuleShape3D.new();shape.radius=.3;shape.height=.9;col.shape=shape;cargo.add_child(col);world.add_child(cargo);cargo.position=Vector3(0,2,0)
 await physics_frame
 var ride=load("res://scripts/props/solo_penguin_rescue.gd").new()
 if not need(ride.plan(cargo,Vector3(12,2,0),1.0),"original rescue clearance plan"):return
 world.add_child(ride);ride.deploy()
 if not need(ride._actors.size()==3 and ride._bird_rigs.all(func(r):return r.sk!=null),"all three close rescue birds have full skeletal rigs"):return
 var sk:Skeleton3D=ride._bird_rigs[0].sk
 var ix:=sk.find_bone("upperarm.L")
 var before:=sk.get_bone_pose_rotation(ix)
 ride.step(.08,true)
 if not need(before.angle_to(sk.get_bone_pose_rotation(ix))>.03,"close rescue independently flaps actual skinned wing"):return
 var landed:=false;var contact:=false
 for i in 2000:
  var result=ride.step(1.0/60.0,true)
  if ride.carrying and not contact:
   contact=true
   for k in 3:
    var actual:Vector3=ride._actors[k].global_transform*ride._grip_local[k]
    if not need(actual.distance_to(ride._foot_points[k])<.003,"real foot anchor %d stays on cargo point"%k):return
  if result==2:landed=true;break
 if not need(landed and contact and ride.carried_at().distance_to(ride.destination)<.02,"existing three-stage flight safely lands at original destination"):return
 ride.depart();ride.step(.2,true)
 var flock=load("res://scripts/props/flock.gd").new().build(Vector3(0,10,0),[])
 world.add_child(flock)
 var bird:Node3D=flock.birds[0].node
 if not need(bird.has_meta("penguin_skeleton"),"distant flock actually uses compact skeletal proxy"):return
 var mini:Skeleton3D=bird.get_meta("penguin_skeleton")
 if not need(mini.get_bone_count()==13 and mini.find_bone("FlipperTip_L")>=0,"13 anatomical proxy joints without extra geometry"):return
 var l:=mini.find_bone("Flipper_L");var old:=mini.get_bone_pose_rotation(l);flock._process(.17)
 if not need(old.angle_to(mini.get_bone_pose_rotation(l))>.02,"flock flaps weighted flippers independent of body roll"):return
 print("WALTER_RESCUE_FLOCK_QA_PASS ",checks);quit(0)
