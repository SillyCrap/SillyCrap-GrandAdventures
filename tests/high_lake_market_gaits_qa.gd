extends SceneTree
## Test the actual scenic cast's imported clips independently from Main;
## sample skin bone rotations after more than three original nonlooping clips.
func _initialize()->void:call_deferred("run")
func run()->void:
 var land:=FixtureLand.new();root.add_child(land)
 var crowd=load("res://scripts/high_lake_shore_residents.gd").new().build(land)
 land.add_child(crowd)
 for i in 20:await process_frame
 var states:=[]
 for actor in crowd._actors:
  var sk:Skeleton3D=actor.find_children("*","Skeleton3D",true,false)[0]
  var legs:Array=[]
  for j in sk.get_bone_count():
   if String(sk.get_bone_name(j)).begins_with("thigh.") or String(sk.get_bone_name(j)).begins_with("shin."):legs.append(j)
  states.append({"sk":sk,"legs":legs,"old":pose(sk),"moves":0,"late":0,"gesture":0,"first":actor.position,"distance":0.})
 for f in 1080:
  await process_frame
  if f%9!=0:continue
  for i in states.size():
   var state:Dictionary=states[i]
   var newer=pose(state.sk)
   var clip:AnimationPlayer=crowd._clips[i]
   var moving:=clip.current_animation in ["walk","run"]
   var diff:=max_delta(state.old,newer)
   if moving and max_delta(state.old,newer,state.legs)>.025:
    state.moves+=1
    if f>360:state.late+=1
   if clip.current_animation=="fidget" and diff>.025:state.gesture+=1
   state.old=newer
   state.distance=maxf(state.distance,crowd._actors[i].position.distance_to(state.first))
 var failed:=0
 for i in states.size():
  var m:Dictionary=states[i]
  var clip:AnimationPlayer=crowd._clips[i]
  var walks=clip.get_animation("walk").loop_mode==Animation.LOOP_LINEAR
  var runs=clip.get_animation("run").loop_mode==Animation.LOOP_LINEAR
  var gesture_ok:bool=i<4 or (m.gesture>0 and crowd._gesture_count[i]>0)
  var ok:bool=m.moves>12 and m.late>8 and m.distance>1. and walks and runs and gesture_ok
  if not ok:failed+=1
  print("MARKET GAIT ", "PASS " if ok else "FAIL ",crowd._actors[i].name, " moving=",m.moves," late=",m.late," gesture=",m.gesture," travel=",m.distance)
 land.queue_free();await process_frame
 quit(1 if failed else 0)
func pose(sk:Skeleton3D)->Array:
 var rotations:Array=[]
 for i in sk.get_bone_count():rotations.append(sk.get_bone_pose_rotation(i))
 return rotations
func max_delta(a:Array,b:Array,indices:Array=[])->float:
 var result:=0.
 for i in (range(a.size()) if indices.is_empty() else indices):result=maxf(result,a[i].angle_to(b[i]))
 return result
class FixtureLand extends Node3D:
 func land_face_y(_x:float,_z:float)->float:return 168.58
