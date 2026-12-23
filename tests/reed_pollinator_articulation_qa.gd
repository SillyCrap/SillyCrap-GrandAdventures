extends SceneTree
var failures:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,why:String)->void:
 if not ok: push_error(why);failures+=1
 else:print("PASS ",why)
func run()->void:
 var R=load("res://scripts/reed_pollinator.gd")
 for variant in 2:
  var bee=R.new()
  root.add_child(bee)
  var wings=bee.build(variant)
  check(wings.size()==2 and bee.hind_wings.size()==2,"four actual wings variant "+str(variant))
  check(bee.legs.size()==6 and bee.legs.all(func(l):return l.size()==5),"six three-joint legs")
  check(bee.feelers.size()==2 and bee.feelers[0].size()==2,"two articulated antennae")
  bee.pose(.7,true);var rest:Vector3=bee.legs[0][0].rotation
  bee.pose(.7,false)
  check(rest.distance_to(bee.legs[0][0].rotation)>.3,"landing vs tucked flight legs")
  check(bee.find_children("*","CollisionObject3D",true,false).is_empty(),"no player collision or trigger changes")
  check(bee.find_children("FineFur","MeshInstance3D",true,false).size()==2,"natural body segment fur")
  bee.queue_free()
 var courier:=Node3D.new()
 root.add_child(courier)
 var wing=load("res://scripts/bog_reed_bees.gd")._bee(courier,1)
 check(wing.size()==2 and courier.get_child(0).automatic_flight,"Bee-lantis courier API retained and limbs auto-animate")
 courier.queue_free()
 await process_frame
 print("POLLINATOR ARTICULATION ", "PASS" if failures==0 else "FAIL");quit(failures)
