extends SceneTree
var passed:=0
var failed:=0
func check(ok:bool,what:String):
 if ok:passed+=1
 else:failed+=1
 print("WALTER ROUTE ","PASS " if ok else "FAIL ",what)
func _initialize():run.call_deferred()
func collider(parent:Node3D,mesh:Mesh,xf:=Transform3D.IDENTITY)->void:
 var b:=StaticBody3D.new()
 var c:=CollisionShape3D.new();var sh:=ConcavePolygonShape3D.new();sh.set_faces(mesh.get_faces());c.shape=sh;c.transform=xf;b.add_child(c);parent.add_child(b)
func box(parent:Node3D,a:AABB)->void:
 var b:=StaticBody3D.new();var c:=CollisionShape3D.new();var sh:=BoxShape3D.new()
 sh.size=a.size.max(Vector3.ONE*.02);c.shape=sh;b.position=a.get_center();b.add_child(c);parent.add_child(b)
func above(parent:Node3D,at:Vector3)->float:
 var q:=PhysicsRayQueryParameters3D.create(Vector3(at.x,450.,at.z),Vector3(at.x,-350.,at.z),1)
 var hit:=parent.get_world_3d().direct_space_state.intersect_ray(q)
 return at.y-float(hit.position.y) if not hit.is_empty() else INF
class Host extends Node3D:
 var players:Array=[]
 var pets:Array=[]
 var level=null
 func all_pets()->Array:return pets
 func feel(_at:Vector3,_amount:float,_radius:float)->void:pass
class Hero extends Node3D:
 var roster_dormant:=false
 var controlled:=true
func run():
 var air=load("res://scripts/world/walter_air_routes.gd")
 var profiles=load("res://scripts/world/walter_air_route_profiles.gd")
 var host:=Host.new();host.name="Main";root.add_child(host)
 var ground:=Node3D.new();host.add_child(ground)
 var cells:=0
 for name in ["lower_slopes","valley_city","high_mountain","far_ranges"]:
  var r=load("res://assets/land/"+name+".res")
  for c in r.cells:
   var a:AABB=c[0].get_aabb()
   if not Rect2(a.position.x,a.position.z,a.size.x,a.size.z).intersects(Rect2(-390.,-1400.,800.,1750.)):continue
   collider(ground,c[0]);cells+=1
  if name=="valley_city":
   for q in r.notes.homes:
    var b:AABB=q[0].get_aabb();var buf:PackedFloat32Array=q[1]
    for k in range(0,buf.size(),16):
     var basis:=Basis(Vector3(buf[k],buf[k+4],buf[k+8]),Vector3(buf[k+1],buf[k+5],buf[k+9]),Vector3(buf[k+2],buf[k+6],buf[k+10]))
     box(ground,Transform3D(basis,Vector3(buf[k+3],buf[k+7],buf[k+11]))*b)
   for q in r.notes.one:box(ground,q[1]*q[0].get_aabb())
 # Production Lantern roof meshes are independently measured here, and
 # participate in physical ray surface checks regardless of collision flags.
 var town=load("res://scripts/world/lantern_town.gd")
 var land=load("res://scripts/world/lantern_land.gd")
 var roofs:Array=[]
 for row in town.HOUSES+[town.PAGODA,town.WEST_GATE]:
  var h:Node3D=town._make_house(row,land.ground_y,{})
  host.add_child(h);roofs.append(h)
  for geo in h.find_children("*","MeshInstance3D",true,false):
   if geo.mesh:box(ground,geo.global_transform*geo.mesh.get_aabb())
 var sky=load("res://scripts/sky_life.gd").new().build(true);host.add_child(sky);sky.set_process(false)
 var local=load("res://scripts/props/flock.gd").new()
 var roof_floor:float=local.safe_floor(land.ground_y,roofs)
 local.build(Vector3.ZERO,[],roof_floor);host.add_child(local);local.set_process(false)
 await physics_frame;await physics_frame
 var samples:=0
 for i in 5:
  var min_gap:=INF;var max_pitch:=0.;var f:Dictionary=sky.flocks[i];var protected:=true
  for step in 192:
   var a:=TAU*step/192.
   var lead:Vector3=sky._loop(f,a)
   var ahead:Vector3=sky._loop(f,a+signf(f.speed)*.02)
   var dir:Vector3=(ahead-lead).normalized()
   var right:=dir.cross(Vector3.UP).normalized()
   max_pitch=maxf(max_pitch,absf(dir.y))
   for j in f.n:
    var row:int=(j+1)/2
    var side:=0. if j==0 else 1. if j%2==1 else -1.
    var at:=lead-dir*row*2.6+right*side*row*2.2
    at.y-=.4+row*.3+sky._bird_draw_radius
    min_gap=minf(min_gap,above(ground,at))
    protected=protected and air.allowed(at)
    samples+=1
  var continuity:float=sky._loop(f,.0001).distance_to(sky._loop(f,TAU-.0001))
  var safe:=min_gap>4. and max_pitch<.45 and continuity<.1 and protected
  check(safe,"%s actual baked/roof collider clearance %.2fm, pitch %.3f, seam %.4f"%[f.label,min_gap,max_pitch,continuity])
 var high_gap:=INF;var gloom_gap:=INF;var other_safe:=true
 var summit=load("res://scripts/bear_summit_sky.gd")
 for step in 192:
  var a:=TAU*step/192.
  var lead:Transform3D=summit.walter_leader((2.1-a)/.046)
  for i in 5:
   var bird:Transform3D=summit.walter_xform(lead,0.,i)
   high_gap=minf(high_gap,above(ground,bird.origin+Vector3(4.5,192.,-933.5)-Vector3.UP*5.))
   other_safe=other_safe and air.allowed(bird.origin+Vector3(4.5,192.,-933.5))
  var p:Vector3=air.point(6,a)
  for x in [-7.5,0.,7.5]:
   for z in [-7.5,0.,7.5]:
    gloom_gap=minf(gloom_gap,above(ground,p+Vector3(x,-7.,z)))
    other_safe=other_safe and air.allowed(p+Vector3(x,0.,z))
 check(high_gap>4.,"original summit vista already clear: %.2fm minimum"%high_gap)
 check(gloom_gap>4. and other_safe,"adjusted Gloom scenic path clear and both vista courses avoid sanctuaries: %.2fm minimum"%gloom_gap)
 check(not air.allowed(Vector3(-250.,0.,-40.)) and not air.allowed(Vector3(-250.,130.,-430.)) and not air.allowed(Vector3(137.,176.38,-899.)),"all authored protected regions excluded")
 check(not sky.straggle(Vector3(-250.,0.,-40.),true) and not sky.straggle(Vector3(-250.,130.,-430.),false) and not sky.straggle(Vector3(137.,176.,-899.),true),"actual ambient straggle refuses protected target")
 # Normal local boids cannot drop below measured actual roof plane or
 # escape certified footprint even under varying wind. Intentional crash
 # fixture below exercises physical wall intersection separately.
 var local_clear:=true
 local.next_crash=1e6
 for k in 540:
  local._process(.05)
  for e in local.birds:
   var at:Vector3=e.node.position
   local_clear=local_clear and at.y>=roof_floor-.001 and (at-local.centre).slide(Vector3.UP).length()<=local.FLIGHT_RADIUS+.001
 check(local_clear,"18 local Walters stay above actual Lantern roof band %.2fm during 27s"%roof_floor)
 # Actual diverted bird is intentionally intercepted by first physical
 # wall, not allowed to tunnel through to the original roof target.
 var wall:=StaticBody3D.new();var wall_col:=CollisionShape3D.new();var wall_box:=BoxShape3D.new()
 wall_box.size=Vector3(.7,8.,8.);wall_col.shape=wall_box;wall.position=Vector3(0.,100.,-10.);wall.add_child(wall_col);ground.add_child(wall)
 await physics_frame;await physics_frame
 local.targets=[Vector3(3.,100.,-10.)]
 var old_crashes:int=local.crashes
 check(local.divert(),"ordinary town diversion still starts")
 var diverted:Dictionary={}
 for e in local.birds:
  if e.crash_at!=null:diverted=e;break
 if not diverted.is_empty():
  diverted.node.position=Vector3(-3.,100.,-10.);diverted.vel=Vector3.RIGHT*9.
  for i in 8:
   local._process(.1)
   if local.crashes>old_crashes:break
 check(not diverted.is_empty() and local.crashes==old_crashes+1 and diverted.node.position.x<.0,"diverted local Walter hits first actual wall and pops before entering")
 var valid_target:Vector3=sky.birds[0]+Vector3(0.,-15.,0.)
 check(sky.straggle(valid_target,false),"legal public far-Walter straggler still starts")
 if not sky.straggler.is_empty():
  var before:int=sky.straggles
  sky.straggler.node.global_position=Vector3(-3.,100.,-10.)
  sky.straggler.target=Vector3(3.,100.,-10.);sky.straggler.vel=Vector3.RIGHT*9.;sky.straggler.tumble=0.
  for i in 8:
   sky._straggler(.1)
   if sky.straggler.is_empty():break
  check(sky.straggles==before+1 and sky.straggler.is_empty(),"far straggler also contacts first wall, preserving crash gag")
 else:check(false,"legal straggler missing")
 check(load("res://scripts/world/lantern_place.gd").can_instantiate() and load("res://scripts/town_ext.gd").can_instantiate() and load("res://scripts/jade_cliff_vista.gd").can_instantiate(),"production scene-entry scripts compile")
 # Real dual cameras independently submit logical points; choose two
 # opposed cameras surrounding the same low route.
 var hero:=Hero.new();host.add_child(hero);hero.position=Vector3.ZERO
 var a:=Camera3D.new();a.far=1100.;a.fov=50.;host.add_child(a);a.current=true
 var vp:=SubViewport.new();vp.size=Vector2i(800,600);vp.world_3d=root.world_3d;host.add_child(vp)
 var b:=Camera3D.new();b.far=1100.;b.fov=50.;vp.add_child(b);b.current=true
 var point:Vector3=sky.birds[0]
 a.position=point+Vector3(0,0,75);a.look_at(point)
 b.position=sky.birds[-1]+Vector3(0,0,-75);b.look_at(sky.birds[-1])
 host.players=[{"pet":hero,"vp":root}];host.pets=[hero]
 sky._step(.25)
 var count:int=sky.penguins.multimesh.visible_instance_count;var before:Vector3=sky.birds[0];var phase:float=sky.flocks[0].a
 host.players.append({"pet":hero,"vp":vp})
 sky._step(.25)
 check(sky.penguins.multimesh.visible_instance_count>count,"opposed second native camera adds visible point leases")
 check(sky.birds.size()==36 and sky.birds[0].distance_to(before)>.02 and sky.flocks[0].a!=phase,"all logical points and flight clocks survive independent views")
 print("ROUTE SUMMARY ",passed,"/",passed+failed," physics cells ",cells," sampled bird points ",samples)
 host.free();await process_frame;quit(1 if failed else 0)
