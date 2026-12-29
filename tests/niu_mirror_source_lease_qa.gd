extends SceneTree
class Seat:
 var slot:=1
 var pet
 var leaving:=false
 var remote:=false
class Level extends Node3D:
 var terrain:Node3D
class Host extends Node3D:
 var players=[]
 var guest=false
 var in_cutscene=false
 var level:Node3D
 func all_pets():return players.map(func(s):return s.pet)
 func is_playing():return true
 func player(slot):
  for s in players:
   if s.slot==slot:return s
  return null
func _initialize()->void:call_deferred("run")
func run()->void:
 var h=Host.new();h.name="Main";root.add_child(h)
 var p=load("res://scripts/pet.gd").new();p.setup(load("res://scripts/characters.gd").of(1),"p1_");p.controlled=true;h.add_child(p);p.set_physics_process(false);p.global_position=Vector3(1800,50,1800)
 var other=load("res://scripts/pet.gd").new();other.setup(load("res://scripts/characters.gd").of(2),"p2_");other.controlled=true;h.add_child(other);other.set_physics_process(false);other.global_position=Vector3(200,60,-450)
 var a=Seat.new();a.slot=1;a.pet=p;var b=Seat.new();b.slot=2;b.pet=other;h.players=[a,b]
 var rt=load("res://scripts/story/marty_disturbance_runtime.gd").new().setup(h);h.add_child(rt);rt.set_physics_process(false);rt.mirror.set_physics_process(false)
 var g=root.get_node("Game");g.reset();g.marty_disturbance.accept(1)
 var checks=[]
 checks.append(not rt._trace_interested())
 rt.mirror.active={"actor":p,"slot":1}
 checks.append(rt.mirror.has_trace_lease(1,p) and not rt.mirror.has_trace_lease(2,p) and not rt.mirror.has_trace_lease(1,other))
 checks.append(rt._trace_interested())
 a.leaving=true;checks.append(not rt._trace_interested());a.leaving=false
 rt.mirror.active.clear();checks.append(not rt._trace_interested())
 # Mount only the exact native prebuilt source cell containing the trace,
 # with its genuine production Ground concave geometry; not the full Main.
 var level=Level.new();h.add_child(level);h.level=level
 level.terrain=Node3D.new();level.add_child(level.terrain)
 var lower=Node3D.new();lower.name="LowerSlopes";level.terrain.add_child(lower)
 var ground=StaticBody3D.new();ground.name="Ground";ground.collision_layer=1;ground.collision_mask=0;lower.add_child(ground)
 var source=load("res://scripts/world/lower_slopes.gd")
 var point=Vector2(-26.,-12.)
 var cells=source.baked().cells
 var installed=0
 for row in cells:
  var mesh=row[0]
  var bounds=mesh.get_aabb()
  if not Rect2(bounds.position.x,bounds.position.z,bounds.size.x,bounds.size.z).grow(.05).has_point(point):continue
  var shape=ConcavePolygonShape3D.new();shape.set_faces(load("res://scripts/land/collision_faces.gd").extract(mesh))
  var col=CollisionShape3D.new();col.shape=shape;ground.add_child(col);installed+=1
 await physics_frame;await physics_frame
 var survey=load("res://scripts/world/niu_hu_site_survey.gd")
 var native=survey.floor_at(level,point,source.ground_y(point.x,point.y))
 checks.append(installed>0 and survey._lower_floor(level,native))
 if not native.is_empty():
  rt._trace_at=native.position
  rt.mirror.active={"actor":p,"slot":1}
  checks.append(rt._trace_interested() and survey._lower_floor(level,rt._native_trace_support()))
  # An actual non-Pet obstacle at the physical trace must never be
  # excluded just because the current exact owner is in the mirror.
  var blocker=StaticBody3D.new();blocker.collision_layer=1;blocker.collision_mask=0
  var shape=BoxShape3D.new();shape.size=Vector3(1.,1.2,1.)
  var col=CollisionShape3D.new();col.shape=shape;blocker.add_child(col);level.add_child(blocker);blocker.global_position=native.position+Vector3.UP*.6
  await physics_frame;await physics_frame
  checks.append(rt._trace_interested() and not survey._lower_floor(level,rt._native_trace_support()))
  blocker.queue_free();await process_frame;await physics_frame;await physics_frame
  checks.append(survey._lower_floor(level,rt._native_trace_support()) and absf(Vector3(rt._native_trace_support().position).y-native.position.y)<.01)
  rt.mirror.active.clear()
 print("NIU SOURCE LEASE ",checks.count(true),"/",checks.size()," exact current owner while away; actual baked native support and external obstruction independently checked")
 h.queue_free();await process_frame
 quit(0 if not checks.has(false) else 1)
