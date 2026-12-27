extends SceneTree
const THEFT=preload("res://scripts/story/early_cave_theft.gd")
var n:=0
var fail:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 n+=1
 if ok:print("PASS ",label)
 else:fail+=1;push_error("FAIL "+label)
func run():
 var cave=load("res://scripts/world/queen_cave.gd").build();root.add_child(cave)
 var h:=CharacterBody3D.new();root.add_child(h)
 await physics_frame;await physics_frame
 for at in [Vector3(-181.,-49.45,-177.3),Vector3(-182.,-49.45,-180.3),Vector3(-179.,-49.45,-180.3)]:
  h.global_position=at
  var s=THEFT.new();root.add_child(s)
  var surveyed:bool=s.survey(cave,h,cave.hall.get_node("WaxThrone"))
  check(surveyed,"actual native court, bridge and tunnel surveyed for "+str(at))
  if not surveyed:s.queue_free();continue
  check(s.points.size()>=90 and s.camera_poses.size()>=150,"all real physical support and camera samples")
  var close:=INF
  for point in s.points:
   if absf(point.z-at.z)<.6:close=minf(close,(point-at).slide(Vector3.UP).length())
  check(close>=1.25 and close<=3.6,"Bear passes hero shoulder without clipping body: "+str(close))
  check(s.camera_blend.count(true)>100,"swept safe subframe camera follow "+str(s.camera_blend.count(true)))
  check(s.mount(),"authentic queen/bear/pot source rigs and exact Bear clip library")
  if not is_instance_valid(s.bear):s.queue_free();continue
  check(s.bear.scene_file_path==THEFT.BEAR and s.queen.scene_file_path==THEFT.QUEEN and s.pot.scene_file_path==THEFT.POT,"original authored art; no stand-ins")
  check(s.skeleton.get_bone_name(s.hand).contains("hand") or s.skeleton.get_bone_name(s.hand).contains("forearm"),"native Bear held pot attachment")
  for t in [0.,.8,2.,3.,s.finish-.55,s.finish]:
   s.sample(t);await process_frame
  check(s.concealed and not s.bear.visible and not s.pot.visible,"actual pot and Bear hidden only on completed fog exit")
  check(s.bear.global_position.distance_to(s.points[0])>35.,"actual continuous path travels from throne into tunnel")
  check(s.find_children("*","CollisionObject3D",true,false).is_empty(),"private props cannot damage, block or reward")
  var guest=THEFT.new();root.add_child(guest)
  check(guest.accept_packet(s.packet()) and guest.mount(),"bounded host path packet reconstructs same native source art")
  guest.sample(3.);s.sample(3.)
  check(guest.bear.global_position.distance_to(s.bear.global_position)<.001,"host/guest presentation same sampled path")
  guest.queue_free();s.queue_free();await process_frame
 print("EARLY CAVE SOURCE ",n-fail,"/",n)
 quit(1 if fail else 0)
