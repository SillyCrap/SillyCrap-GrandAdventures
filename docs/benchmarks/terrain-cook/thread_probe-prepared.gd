extends SceneTree
const FACES=preload("res://scripts/land/collision_faces.gd")
func _initialize():run.call_deferred()
func _cook(shape:RID,space:RID)->Array:
 var t:=Time.get_ticks_usec()
 var b:=PhysicsServer3D.body_create()
 PhysicsServer3D.body_set_mode(b,PhysicsServer3D.BODY_MODE_STATIC)
 PhysicsServer3D.body_add_shape(b,shape)
 PhysicsServer3D.body_set_space(b,space)
 var actual:=PhysicsServer3D.body_get_space(b)
 return [b,actual==space,Time.get_ticks_usec()-t]
func run():
 print("THREAD_SETTING ",ProjectSettings.get_setting("physics/3d/run_on_separate_thread"))
 var lower=load("res://assets/land/lower_slopes.res")
 var high=load("res://prepared.res")
 var h:=Node3D.new();root.add_child(h)
 var space:=PhysicsServer3D.space_create()
 for cells:Array in [lower.cells,high.cells]:
  for i:int in ([16,33,36,44,55] if cells.size()==129 else [165,176,198,209,264]):
   var f:=FACES.extract(cells[i][0])
   var s:=ConcavePolygonShape3D.new();s.set_faces(f)
   var th:=Thread.new()
   await physics_frame
   var t:=Time.get_ticks_usec()
   th.start(_cook.bind(s.get_rid(),space))
   var prev:=t;var gaps:Array=[]
   while th.is_alive():
    await process_frame
    var now:=Time.get_ticks_usec();gaps.append(now-prev);prev=now
   var result:Array=th.wait_to_finish()
   var wall:=Time.get_ticks_usec()-t
   var b:=StaticBody3D.new();var c:=CollisionShape3D.new();c.shape=s;b.add_child(c)
   await physics_frame
   t=Time.get_ticks_usec();h.add_child(b)
   var live:=Time.get_ticks_usec()-t
   await physics_frame
   var flush:=Time.get_ticks_usec()-t
   print("THREAD ",[cells.size(),i,f.size()/3,result[1],result[2],wall,gaps.max() if not gaps.is_empty() else 0,live,flush])
   b.free();PhysicsServer3D.free_rid(result[0]);await process_frame
 PhysicsServer3D.free_rid(space);h.queue_free();await process_frame
 lower=null;high=null;quit.call_deferred()
