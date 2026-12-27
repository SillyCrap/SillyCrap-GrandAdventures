extends SceneTree
const FACES=preload("res://scripts/land/collision_faces.gd")
func _initialize(): run.call_deferred()
func shape(f:PackedVector3Array)->ConcavePolygonShape3D:
 var s:=ConcavePolygonShape3D.new();s.set_faces(f);return s
func body(s:ConcavePolygonShape3D)->StaticBody3D:
 var b:=StaticBody3D.new()
 var c:=CollisionShape3D.new();c.shape=s;b.add_child(c);return b
func run():
 var lower=load("res://assets/land/lower_slopes.res")
 var high=load("res://prepared.res")
 var h:=Node3D.new();root.add_child(h)
 var space:=PhysicsServer3D.space_create()
 for cells:Array in [lower.cells,high.cells]:
  var order:Array=[]
  for i in cells.size():
   if i%11==0 or i in [16,36]:order.append(i)
  for i:int in order:
   var f:PackedVector3Array=FACES.extract(cells[i][0])
   if f.size()<3000:continue
   var s:=shape(f);var b:=body(s)
   var t:=Time.get_ticks_usec();h.add_child(b);var single:=Time.get_ticks_usec()-t;b.free()
   s=shape(f);b=body(s)
   var rid:=PhysicsServer3D.body_create()
   PhysicsServer3D.body_set_mode(rid,PhysicsServer3D.BODY_MODE_STATIC)
   t=Time.get_ticks_usec();PhysicsServer3D.body_add_shape(rid,s.get_rid());var add:=Time.get_ticks_usec()-t
   t=Time.get_ticks_usec();PhysicsServer3D.body_set_space(rid,space);var prep:=Time.get_ticks_usec()-t
   t=Time.get_ticks_usec();h.add_child(b);var live:=Time.get_ticks_usec()-t
   b.free();PhysicsServer3D.free_rid(rid)
   var parts:Array=[];var max_separate:=0;var total_separate:=0
   for j in range(0,f.size(),2048*3):
    t=Time.get_ticks_usec();var bb:=body(shape(f.slice(j,mini(j+2048*3,f.size()))));h.add_child(bb)
    var elapsed:=Time.get_ticks_usec()-t;max_separate=maxi(elapsed,max_separate);total_separate+=elapsed;parts.append(bb)
    await process_frame
   for bb in parts:bb.free()
   var compound:=StaticBody3D.new();h.add_child(compound)
   var max_comp:=0;var total_comp:=0
   for j in range(0,f.size(),2048*3):
    t=Time.get_ticks_usec();var c:=CollisionShape3D.new();c.shape=shape(f.slice(j,mini(j+2048*3,f.size())));compound.add_child(c)
    var elapsed:=Time.get_ticks_usec()-t;max_comp=maxi(elapsed,max_comp);total_comp+=elapsed
    await process_frame
   compound.free()
   print("ROW ",[cells.size(),i,f.size()/3,single,add,prep,live,max_separate,total_separate,max_comp,total_comp])
 PhysicsServer3D.free_rid(space);h.free();quit()
