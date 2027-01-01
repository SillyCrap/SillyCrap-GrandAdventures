extends SceneTree
## Real native static wall collision with the original flock's crash flight.
func _initialize():run.call_deferred()
func run():
 var world:=Node3D.new();root.add_child(world);current_scene=world
 var wall:=StaticBody3D.new();var shape:=CollisionShape3D.new();var box:=BoxShape3D.new()
 box.size=Vector3(.4,5.,5.);shape.shape=box;wall.add_child(shape);wall.position=Vector3(3,20,0);world.add_child(wall)
 var flock:=Flock.new().build(Vector3(0,20,0),[],10.)
 world.add_child(flock);flock.next_crash=999.
 for i in 4:await physics_frame
 var bird:Dictionary=flock.birds[0];bird.node.position=Vector3(0,20,0);bird.vel=Vector3(9,0,0);bird.crash_at=Vector3(10,20,0)
 for i in 120:
  await physics_frame
  if bird.gone>0.:break
 var good:bool=flock.crashes==1 and bird.gone>0. and absf(bird.node.position.x-2.72)<.15
 print("FLOCK NATIVE THREADED=",ProjectSettings.get_setting("physics/3d/run_on_separate_thread")," wall impact=",good," crashes=",flock.crashes," at=",bird.node.position)
 quit(0 if good else 1)
