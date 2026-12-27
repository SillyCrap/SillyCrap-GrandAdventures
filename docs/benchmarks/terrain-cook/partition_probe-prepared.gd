extends SceneTree
const FACES=preload("res://scripts/land/collision_faces.gd")
const CHUNK=2048*3
var h:Node3D
func _initialize():run.call_deferred()
func add_shape(b:StaticBody3D,f:PackedVector3Array):
 var s:=ConcavePolygonShape3D.new();s.set_faces(f)
 var c:=CollisionShape3D.new();c.shape=s;b.add_child(c)
func new_body(l:int)->StaticBody3D:
 var b:=StaticBody3D.new();b.collision_layer=l;b.collision_mask=0;h.add_child(b);return b
func pet(mask_:int)->CharacterBody3D:
 var b:=CharacterBody3D.new();b.collision_layer=0;b.collision_mask=mask_
 var s:=CapsuleShape3D.new();s.radius=.35;s.height=1.1
 var c:=CollisionShape3D.new();c.position.y=.55;c.shape=s;b.add_child(c);h.add_child(b);return b
func ray(p:Vector3,l:int)->Dictionary:
 return h.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*3,p-Vector3.UP*3,l))
func run():
 h=Node3D.new();root.add_child(h)
 var p1:=pet(1);var p2:=pet(2)
 var rng:=RandomNumberGenerator.new();rng.seed=2173
 var lower=load("res://assets/land/lower_slopes.res")
 var high=load("res://prepared.res")
 for cells:Array in [lower.cells,high.cells]:
  for i:int in ([16,33,36,44,55] if cells.size()==129 else [165,176,198,209,264]):
   var f:=FACES.extract(cells[i][0])
   var a:=new_body(1);add_shape(a,f)
   var b:=new_body(0)
   var ts:Array=[];var start:=Time.get_ticks_usec()
   for j in range(0,f.size(),CHUNK):
    var t:=Time.get_ticks_usec();add_shape(b,f.slice(j,mini(j+CHUNK,f.size())));ts.append(Time.get_ticks_usec()-t)
    await physics_frame
   b.collision_layer=2
   await physics_frame;await physics_frame
   var raydiff:=0;var mdiff:=0;var checked:=0;var maxtravel:=0.;var maxnorm:=0.;var num:=0
   for j in range(0,f.size(),3):
    if j%CHUNK>96 and j%CHUNK<CHUNK-96 and rng.randf()>.05:continue
    var q:Vector3=(f[j]+f[j+1]+f[j+2])/3.
    var aa:=ray(q,1);var bb:=ray(q,2);num+=1
    if aa.is_empty()!=bb.is_empty():raydiff+=1;continue
    if aa.is_empty():continue
    if aa.position.distance_to(bb.position)>.001 or aa.normal.distance_to(bb.normal)>.01:raydiff+=1
    if aa.normal.y<.6:continue
    var tr:=Transform3D(Basis.IDENTITY,aa.position+Vector3.UP*.015)
    for k in 4:
     var rad:=rng.randf()*TAU;var mv:=Vector3(cos(rad),-.15,sin(rad))*.6
     var ca:=KinematicCollision3D.new();var cb:=KinematicCollision3D.new()
     var ar:=p1.test_move(tr,mv,ca,.001);var br:=p2.test_move(tr,mv,cb,.001);checked+=1
     if ar!=br:mdiff+=1;continue
     if not ar:continue
     var td:=ca.get_travel().distance_to(cb.get_travel());var nd:=ca.get_normal().distance_to(cb.get_normal())
     maxtravel=maxf(maxtravel,td);maxnorm=maxf(maxnorm,nd)
     if td>.003 or nd>.015:mdiff+=1
   print("PARITY ",[cells.size(),i,f.size()/3,ts.max(),num,raydiff,checked,mdiff,maxtravel,maxnorm])
   a.free();b.free();await process_frame
 p1.free();p2.free();h.free()
 lower=null;high=null;quit.call_deferred()
