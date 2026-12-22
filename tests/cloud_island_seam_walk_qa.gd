extends SceneTree
## Fast box-footed pedestrian regression of the curved moving bridge.
## The real heroes carry square feet (0.9m / 1.1m), not capsule soles.
class Probe extends CharacterBody3D:
 var desired := Vector3.ZERO
 var speed := 6.5
 func _physics_process(dt:float)->void:
  var f := Vector2(velocity.x,velocity.z).move_toward(Vector2(desired.x,desired.z)*speed,(45. if is_on_floor() else 24.)*dt)
  velocity.x=f.x;velocity.z=f.y;velocity.y-=30.*dt
  move_and_slide()

func _initialize()->void:run.call_deferred()

func run()->void:
 var h:Node3D=load("res://scripts/cloud_island_harbor.gd").new().build()
 root.add_child(h)
 var probes:Array[Probe]=[]
 for sz:float in [.9,1.1]:
  var p:=Probe.new();p.floor_snap_length=.6;p.floor_max_angle=deg_to_rad(50.)
  var c:=CollisionShape3D.new();var shape:=BoxShape3D.new();shape.size=Vector3(sz,1.2,sz)
  c.shape=shape;c.position.y=.6;p.add_child(c)
  root.add_child(p);p.set_physics_process(false);probes.append(p)
 var line:PackedVector3Array=h.bridges[1]
 var counts:=0
 for p:Probe in probes:
  for phase:float in [0.,.25,.75]:
   h.set_physics_process(false)
   h._bob_clock=phase*h.BOB_PERIOD
   h.set_bob_phase(phase)
   var hinge:Node3D=h.get_node("MainlandHingedWindbridge")
   p.global_position=hinge.transform*line[1]+Vector3.UP*.05
   p.velocity=Vector3.ZERO;p.desired=Vector3.ZERO
   p.set_physics_process(true);h.set_physics_process(true)
   for i in 5:await physics_frame
   var points:=line.duplicate();points.remove_at(0)
   for i in 2:
    if i==1:points.reverse()
    for target:Vector3 in points:
     var stall:=0
     var best:=INF
     var reached:=false
     for step in 900:
      var dynamic:Vector3=hinge.transform*target
      var d:=dynamic-p.global_position;d.y=0.
      if d.length()<.18:
       reached=true
       break
      p.desired=d.normalized()*clampf(d.length()*.52,.22,.92)
      if d.length()<best-.015:
       best=d.length();stall=0
      else:stall+=1
      if stall>100 or not p.is_on_floor() and p.global_position.y<dynamic.y-1.0:
       print("BOX WALK FAIL size ",(p.get_child(0).shape as BoxShape3D).size.x," phase ",phase," target ",dynamic," player ",p.global_position," step ",step)
       quit(1);return
      await physics_frame
     if not reached:
      push_error("Box-footed pedestrian timed out at waypoint "+str(target));quit(1);return
     counts+=1
   p.set_physics_process(false)
   p.global_position=Vector3(500.,300.,500.)
 print("BOX WALK PASS ",counts," moving curved bridge waypoints, both hero footprints, both directions, three phases")
 for p in probes:p.queue_free()
 h.queue_free();await process_frame
 quit()
