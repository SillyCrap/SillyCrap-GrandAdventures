extends SceneTree
var faults := 0

var deck_rays := 0
var player_probes := 0
var terrain_rays := 0
var native: Node3D
var nmesh: PackedVector3Array
var stage: Node3D
const HULL_SOURCE := "res://tests/fixtures/cloud_dolphin_hull.csv"

func _initialize()->void: run.call_deferred()

func check(value:bool,problem:String)->void:
 if value:return
 faults+=1
 print("FAIL ",problem)

func run()->void:
 var args:=OS.get_cmdline_user_args()
 var cls:=load("res://scripts/cloud_island_harbor.gd") as GDScript
 if not cls.can_instantiate():
  quit(1)
  return
 stage=Node3D.new()
 root.add_child(stage)
 var ridge:=load("res://scripts/ridge.gd") as GDScript
 native=(load("res://scripts/terrain.gd") as GDScript).new().build(ridge.LEDGES+[ridge.PEAK])
 nmesh=native.visual_surface_vertices()
 var harbor:Node3D=cls.new().build(native)
 stage.add_child(harbor)
 harbor.set_physics_process(false)
 harbor.set_bob_phase(0.)
 var dock:Node3D=(load("res://scripts/cloud_dock.gd") as GDScript).new().build(Vector3(58,32.15,-87),Vector3(4,9,-174),native,true)
 stage.add_child(dock)
 # Shared quay remains unchanged in this task. For pure connector baseline
 # remove old terminal cap collider in this fixture only if not open yet.
 var long_pier:=dock.get_node_or_null("CloudDockLongPier")
 var cap_count:=0
 if long_pier:
  for node in long_pier.get_children():
   if node is CollisionShape3D and node.shape is BoxShape3D:
    if node.position.x>148.36 and node.shape.size.z<1.6 and node.shape.size.y>.65:
     node.disabled=true
     cap_count+=1
 print("ORIGINAL END CAP COLLIDERS IN FIXTURE ",cap_count)
 await physics_frame
 await physics_frame
 var world:=stage.get_world_3d().direct_space_state
 # The old east boundary now has a guarded opening 155..170 only along
 # the bridge. Before native terrain ends at x160, no walkable land may
 # escape through the inside of that opening; the bridge is the only
 # usable tread at that elevation. Test the underlying heightfield
 # directly, ignoring the pier, harbor and all visible decorations.
 var omit:Array[RID]=[]
 for node:Node in [harbor,dock]:
  for body:Node in node.find_children("*","CollisionObject3D",true,false):
   omit.append(body.get_rid())
 stage.add_child(native)
 await physics_frame
 await physics_frame
 var gate_samples:=0
 var gate_terrain_hits:=0
 for xt in range(20):
  var x:=155.+float(xt)*.25
  for zt in range(48):
   var z:=-84.+float(zt)*.25
   var q:=PhysicsRayQueryParameters3D.create(Vector3(x,95,z),Vector3(x,-15,z))
   q.exclude=omit
   var hit:=world.intersect_ray(q)
   gate_samples+=1
   if not hit.is_empty():
    gate_terrain_hits+=1
    var y:float=hit.position.y
    check(y<30. or y>43. or hit.normal.y<cos(deg_to_rad(50.)),"old east wall must not expose walkable native ground at "+str(hit.position))
 check(gate_terrain_hits>900,"test must sample actual installed terrain")
 print("EAST CORRIDOR native checks=",gate_samples," terrain hits=",gate_terrain_hits)
 stage.remove_child(native)
 await physics_frame
 await physics_frame
 for p0 in harbor.bridges:
  var p:PackedVector3Array=p0
  for i in p.size()-1:
   for t in [.05,.26,.51,.76,.95]:
    var m:=p[i].lerp(p[i+1],t)
    floor_ray(world,m)
    passage_probe(world,m)
    if m.x>=148.6 and m.x<=160.0:
     var tangent:Vector3=(p[i+1]-p[i]).normalized()
     for s:float in [-2.1,-1.1,0.,1.1,2.1]:
      var side:=tangent.cross(Vector3.UP)
      var g:=m+side*s
      if g.x>160.0: continue
      var rock:float=native.visual_surface_y(g.x,g.z,nmesh)
      terrain_rays+=1
      if rock>=g.y-.04:
       check(false,"bridge rock intrusion %.3f @ %s"%[rock-g.y,g])
 for point:Vector3 in [Vector3(147.92,33.333,-72.10),Vector3(148.4,33.333,-72.1),harbor.entrance_anchor()]:
  floor_ray(world,point)
 for k in harbor.service_floors.size():
  var c:Vector3=harbor.service_floors[k]
  for x:float in [-11.,-5.,0.,5.,11.]:
   for z:float in [-6.,-1.]:
    floor_ray(world,c+Vector3(x,0,z))
  for x:float in [-6.,-3.,0.,3.,6.]:
   for z:float in [-2.25,0.,2.2]:
    floor_ray(world,c+Vector3(x,0.,z-25.0))
 var first:Vector3=harbor.bridge_seats[0]
 var terrain_top:float=native.visual_surface_y(first.x,first.z,nmesh)
 check(first.y<=terrain_top-.72,"native cable abutment seated into true visible mountainside")
 var rocks: Array=harbor.land_bodies()
 var active:Vector3=harbor.active_saddle()
 for x:float in [-2.85,-1.8,0.,1.8,2.85]:
  for dz:float in [2.47,3.35,4.42,5.26,6.0,7.6]:
   floor_ray(world,active+Vector3(x,0.,dz))
   if absf(x)<=1.8: passage_probe(world,active+Vector3(x,0.,dz))
 for x:float in [-2.9,0.,2.9]:
  for dz:float in [-2.6,0.,2.31]:
   var q:=active+Vector3(x,0.,dz)
   check(world.intersect_ray(PhysicsRayQueryParameters3D.create(q+Vector3.UP*.68,q-Vector3.UP*.25)).is_empty(),"unobstructed active saddle at "+str(q))
 check(rocks.size()==10,"two primary closed rock bodies plus rooted talus")
 for i in [0,5]:
  check(rocks[i].mesh.get_aabb().size.y>28.,"thick body not a floating 2D sheet")
 # Prove both extreme poses preserve the landing and the hinged seam.
 for phase:float in [.25,.75]:
  harbor.set_bob_phase(phase)
  await physics_frame
  await physics_frame
  var offset:Vector3=harbor.bob_offset()
  check(absf(absf(offset.y)-harbor.BOB_AMPLITUDE)<.01,"visible vertical motion reaches full amplitude")
  floor_ray(world,harbor.arrival()+offset)
  passage_probe(world,harbor.arrival()+offset)
  var hinge:Node3D=harbor.get_node("MainlandHingedWindbridge")
  var end:Vector3=harbor.APPROACH_FLOOR[-1]
  check((hinge.transform*end).distance_to(end+offset)<.20,"moving bridge reaches the same island at both extremes")
  check((hinge.transform*harbor.entrance_anchor()).distance_to(harbor.entrance_anchor())<.01,"mainland hinge remains fixed")
  for p:Vector3 in harbor.bridges[-1]:floor_ray(world,hinge.transform*p)
 harbor.set_bob_phase(0.)
 await physics_frame
 await physics_frame
 var input:=args[0] if not args.is_empty() else HULL_SOURCE
 await measure_flight(harbor,input)
 print("CLOUD HARBOR deck_rays=",deck_rays," player_halfmeter_probes=",player_probes," terrain_crossing=",terrain_rays," rooted_cable_seats=",harbor.bridge_seats.size()," faults=",faults)
 if args.size()>1:
  await render(dock,harbor,args[1])
 native.free()
 stage.queue_free()
 await process_frame
 quit(int(faults>0))

func floor_ray(world:PhysicsDirectSpaceState3D,q:Vector3)->void:
 deck_rays+=1
 var hit:=world.intersect_ray(PhysicsRayQueryParameters3D.create(q+Vector3.UP*.24,q-Vector3.UP*.42))
 check(not hit.is_empty() and absf(hit.get("position",Vector3.ZERO).y-q.y)<.17,"walkable tread "+str(q)+" "+str(hit.get("position","none")))

func passage_probe(world: PhysicsDirectSpaceState3D,p: Vector3)->void:
 var q:=PhysicsShapeQueryParameters3D.new()
 var capsule:=CapsuleShape3D.new()
 capsule.radius=.32
 capsule.height=1.12
 q.shape=capsule
 q.transform.origin=p+Vector3.UP*.69
 player_probes+=1
 check(world.intersect_shape(q,1).is_empty(),"walkway width/guard blocks player capsule at "+str(p))

func measure_flight(harbor:Node3D,path:String)->void:
 var file:=FileAccess.open(path,FileAccess.READ)
 if file==null:
  check(false,"provide native swept model hull CSV to test")
  return
 var hull:=PackedVector3Array()
 while file.get_position()<file.get_length():
  var values:=file.get_csv_line()
  if values.size()==3: hull.append(Vector3(float(values[0]),float(values[1]),float(values[2])))
 var plan:=load("res://scripts/circuit_dock_landform.gd") as GDScript
 var ferry_cls:=load("res://scripts/props/dolphin_ferry.gd") as GDScript
 var ferry: Node3D=ferry_cls.new()
 var net:=load("res://scripts/passenger_dolphin_network.gd") as GDScript
 var yaws:=[-4.17038970259736,plan.MID_YAW,3.40762441772072,plan.BEAR_YAW]
 ferry._circuit = true
 ferry._arc_heights = PackedFloat32Array(net.ARCS)
 ferry._mid_offsets = PackedVector3Array(net.MID_OFFSETS)
 ferry._berth_yaws = PackedFloat32Array(yaws)
 var min_gap:=INF
 for z:float in [-87.,-101.,-96.4]:
  var candidate:=is_equal_approx(z,-96.4)
  var cloud_pos:Vector3=harbor.active_saddle() if candidate else Vector3(58.,32.15,z)
  yaws[0]=PI if candidate else -4.17038970259736
  ferry._berth_yaws=PackedFloat32Array(yaws)
  ferry.stops=PackedVector3Array([cloud_pos,plan.MID_SADDLE,Vector3(-161.1337,172.99,-911.4509),plan.BEAR_SADDLE])
  var min_case:=INF
  var boxes:Array=harbor.solid_bounds.duplicate()
  if candidate: boxes.append_array(harbor.active_structure())
  for leg in 4:
   var nex:=(leg+1)%4
   var a:Vector3=ferry.stops[leg]
   var b:Vector3=ferry.stops[nex]
   var delta:=b-a
   var rise:float=ferry._arc_heights[leg]
   var offset:Vector3=ferry._mid_offsets[leg]
   for tick in 701:
    var phase:=float(tick)/700.
    var center:Vector3=ferry._path_point(leg,phase)
    var t:=delta*(6.*phase*(1.-phase))+Vector3.UP*(cos(phase*PI)*PI*rise)+offset*(sin(phase*TAU)*PI)
    if candidate and (leg==0 or leg==3):
     # Proposed air lead to validate the dock shape; the active network
     # must adopt and verify this route change independently.
     var u:=phase if leg==0 else 1.-phase
     var v:=clampf((u-.045)/.225,0.,1.)
     var keep:=1.-smoothstep(.045,.27,u)
     var outward:=Vector3.FORWARD*220.
     center+=outward*(sin(PI*u)*keep)
     t+=outward*(PI*cos(PI*u)*keep-sin(PI*u)*6.*v*(1.-v)/.225)*(1. if leg==0 else -1.)
    var head:=atan2(t.x,t.z) if Vector2(t.x,t.z).length_squared()>0.000001 else atan2(delta.x,delta.z)
    var yaw:=lerp_angle(yaws[leg],head,smoothstep(0.,.27,phase)) if phase<.5 else lerp_angle(yaws[nex],head,1.-smoothstep(.73,1.,phase))
    var cruise:=smoothstep(0.,.18,phase)*(1.-smoothstep(.82,1.,phase))
    var rot:=Basis.from_euler(Vector3(-atan2(t.y,Vector2(t.x,t.z).length())*.53*cruise,yaw,sin(phase*TAU)*.115*cruise))
    for point in hull:
     var sample:=center+rot*point
     for bound:AABB in boxes:
      var d:=sample-sample.clamp(bound.position,bound.end)
      min_case=minf(min_case,d.length())
  check(min_case>(1.7 if candidate else 40.),"native swept wing/tail envelope stays clear")
  print("CLOUD FULL FLIGHT exact geometry case z=",z," points=",hull.size()*4*701," clearance=",min_case)
  min_gap=minf(min_gap,min_case)
 ferry.free()

func render(dock:Node3D,harbor:Node3D,out:String)->void:
 root.size=Vector2i(1280,720)
 var sky:=WorldEnvironment.new()
 sky.environment=Environment.new()
 sky.environment.background_mode=Environment.BG_COLOR
 sky.environment.background_color=Color("#aac8df")
 sky.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 sky.environment.ambient_light_color=Color("#dfecfa")
 sky.environment.ambient_light_energy=.84
 sky.environment.fog_enabled=true
 sky.environment.fog_light_color=Color("#a6bdd0")
 sky.environment.fog_density=.0018
 stage.add_child(sky)
 var sun:=DirectionalLight3D.new()
 sun.light_energy=1.35
 sun.light_color=Color("#ffead5")
 sun.rotation_degrees=Vector3(-29.,151.,0.)
 sun.shadow_enabled=true
 stage.add_child(sun)
 # Draw the native surface at the original connection only. No synthetic
 # terrain is added under the islands; the rock volume is wholly authored.
 var geo:=SurfaceTool.new()
 geo.begin(Mesh.PRIMITIVE_TRIANGLES)
 for x in range(88,160,2):
  for z in range(-114,-37,2):
   var a:=Vector2(x,z)
   var b:=a+Vector2(2.,0.)
   var c:=a+Vector2(2.,2.)
   var d:=a+Vector2(0.,2.)
   for p:Vector2 in [a,b,c,a,c,d]:
    geo.set_uv(p*.23)
    geo.add_vertex(Vector3(p.x,native.visual_surface_y(p.x,p.y,nmesh),p.y))
 geo.generate_normals()
 var floor:=MeshInstance3D.new()
 floor.mesh=geo.commit()
 var paint:=load("res://scripts/mats.gd") as GDScript
 floor.material_override=paint.snowy(paint.stone_texture(),.59,.75,Color("#899698"),true,.93,.93)
 stage.add_child(floor)
 # Use another artist camera below the decks to show the real 3D undersides.
 var c:=Camera3D.new()
 stage.add_child(c)
 c.fov=55.
 c.look_at_from_position(Vector3(235.,111.,-216.),Vector3(240.,20.0,-64.0),Vector3.UP)
 c.make_current()
 for i in 5:
  await process_frame
  await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_jpg(out,.955)==OK,"saved scoped native image")
 var circuit:Script=load("res://scripts/circuit_dock_landform.gd")
 var boat_s:Script=load("res://scripts/props/dolphin_ferry.gd")
 var boat:Node3D=boat_s.new().build_circuit(null,PackedVector3Array([harbor.active_saddle(),circuit.MID_SADDLE,
  Vector3(-161.1337,172.99,-911.4509),circuit.BEAR_SADDLE]),PackedVector3Array([harbor.arrival(),circuit.MID_LAND,
  Vector3(-159.5,172.99,-905.8),circuit.BEAR_LAND]),{"berth_yaws":[PI,circuit.MID_YAW,3.40762441772072,PI]})
 stage.add_child(boat)
 boat.set_physics_process(false)
 c.look_at_from_position(Vector3(247.,85.,-199.),Vector3(250.,23.,-66.),Vector3.UP)
 for i in 5:
  await process_frame
  await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_jpg(out.get_basename()+"-WithFerry.jpg",.955)==OK,"saved native scale image")
