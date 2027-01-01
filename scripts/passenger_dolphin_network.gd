extends Node3D
## Four geographic ports, two periodic flights on the same clockwise loop.
## The old early summit drop-off and the old western Bear berth are now
## ordinary foot-accessed places, not misleading passenger landing points.
const PLAN := preload("res://scripts/circuit_dock_landform.gd")
const PORT := preload("res://scripts/circuit_passenger_port.gd")
const EXTENSION := preload("res://scripts/circuit_existing_dock_extension.gd")
const GOLDEN_SPUR := preload("res://scripts/west_honeyfalls_port.gd")
const EXPEDITION := preload("res://scripts/bear_east_expedition_harbor.gd")
const LIGHTNING := preload("res://scripts/gloom_lightning_harbor.gd")
const ISLANDS := preload("res://scripts/world/sky_harbour.gd")
const GLOOM_LIFT := preload("res://scripts/gloom_passenger_lift.gd")
const SPAWN_INTEREST:=preload("res://scripts/world/spawn_region_interest.gd")
const CRUISE := 36.0
const DWELL := 11.0
const ARCS := [145.0,200.0,185.0,175.0]
const MID_OFFSETS := [
 Vector3(-70.,0.,0.),Vector3(70.,0.,-35.),
 Vector3(0.,0.,-70.),Vector3(182.,0.,0.)]
const SITE_IDS := ["cloud_dock","west_switchback_dock","gloom_wharf","bear_wharf"]
var ferries:Array[DolphinFerry]=[]
var ports:Array[Node3D]=[]
var extensions:Array[Node3D]=[]
var saddles:=PackedVector3Array()
var landings:=PackedVector3Array()
var yaws:=PackedFloat32Array()
var _main:Node
var _stream_guard:RefCounted
var island_harbor:Node3D
var _discovery_notice_at:=0
var _deferred_ports:=false
var _level:Node
var _region_ready:Dictionary={}
var _region_pending:Dictionary={}
var _proximity_clock:=0.
var _bob_clock:=0.
var _far_island_proxy:Node3D
var _constructing:=false

func build(level:Node,spawn_interest:Dictionary={})->Node3D:
 name="PassengerDolphinNetwork"
 if spawn_interest.get("schema",0)==1 and spawn_interest.get("points") is PackedVector3Array and not spawn_interest.points.is_empty():
  return _build_spawn_local(level,spawn_interest.points)
 # The two old terminals and their established approaches stay in the
 # world, while the old two-stop ferry actors are replaced by the loop.
 var cloud_old:DolphinFerry=level.ridge.ferry
 var gloom_old:DolphinFerry=level.gloom.ferry
 # Cloud Island is now an actual floating passenger landing, not just scenery.
 var islands:Node3D=ISLANDS.new().build(level.terrain)
 island_harbor=islands
 add_child(islands)
 extensions.append(islands)
 var cloud_saddle:Vector3=islands.active_saddle()
 var cloud_land:Vector3=islands.arrival()
 var cloud_yaw:float=islands.berth_yaw()
 # Gloom's earlier northern location overlapped the ore trestle's outer edge.
 # Move to open eastern air, with a straight landward connection to the wharf.
 var gloom_saddle:=Vector3(-157.,225.,-911.45)
 var gloom_yaw:=PI
 var gloom_land:=gloom_saddle+Basis(Vector3.UP,gloom_yaw)*Vector3(0,0,-6.)
 saddles=PackedVector3Array([cloud_saddle,PLAN.MID_SADDLE,gloom_saddle,PLAN.BEAR_SADDLE])
 landings=PackedVector3Array([cloud_land,PLAN.MID_LAND,gloom_land,PLAN.BEAR_LAND])
 yaws=PackedFloat32Array([cloud_yaw,PLAN.MID_YAW,gloom_yaw,PLAN.BEAR_YAW])
 var added:Node3D=EXTENSION.new().build(level.high,GLOOM_LIFT.EXIT,gloom_saddle,gloom_land,gloom_yaw,&"gloom")
 extensions.append(added)
 add_child(added)
 # Permit the ramp to meet the native triangular surface exactly within
 # the supported slope range, rather than placing a flat bridge over a gap.
 for data:Array in [[PLAN.MID_SADDLE,PLAN.MID_LAND,PLAN.MID_YAW,&"middle"],[PLAN.BEAR_SADDLE,PLAN.BEAR_LAND,PLAN.BEAR_YAW,&"bear_east"]]:
  var p:Vector3=data[0]+Basis(Vector3.UP,data[2])*Vector3(0,0,-23.2)
  var path_ground:float=level.high.land_face_y(p.x,p.z)
  var port:Node3D=PORT.new().build(level.high,data[0],data[1],data[2],data[3],path_ground)
  ports.append(port)
  add_child(port)
 # Freight and expedition promenades stay landward and do not become fake
 # passenger boarding triggers. Keep the flight saddles unchanged.
 var golden:Node3D=GOLDEN_SPUR.new().build(level.high)
 add_child(golden)
 extensions.append(golden)
 var expedition:Node3D=EXPEDITION.new().build(level.high,PLAN.BEAR_SADDLE,ports[1].path_anchor())
 add_child(expedition)
 extensions.append(expedition)
 var lightning:Node3D=LIGHTNING.new().build(level.high)
 add_child(lightning)
 extensions.append(lightning)
 var lift:Node3D=GLOOM_LIFT.new().build(level.high)
 add_child(lift)
 extensions.append(lift)
 # Remove only the original transport actors; their art and existing dock
 # routes are retained. Existing level fields now refer to the two cyclic
 # boats, so HUD/QA users of those fields continue to find actual ferries.
 _build_boats(level,cloud_old,gloom_old)
 for i in saddles.size():_add_berth_fx(i)
 _sign("WEST SWITCHBACK  ·  GLOOM AFTER MINE DISCOVERY",landings[1]+Vector3(0,2.0,5.3),PLAN.MID_YAW)
 _sign("BEAR EAST  ·  CLOUD DOCK NEXT",landings[3]+Vector3(5.3,2.0,0),PLAN.BEAR_YAW)
 _sign("BEAR EAST QUAY NEXT",landings[2]+Vector3(0,2.0,3.5),gloom_yaw)
 return self

func _build_boats(level:Node,cloud_old:DolphinFerry,gloom_old:DolphinFerry)->void:
 for retired:DolphinFerry in [cloud_old,gloom_old]:
  if not is_instance_valid(retired):continue
  if retired.get_parent():retired.get_parent().remove_child(retired)
  retired.free()
 for origin in [0,2]:
  var boat:DolphinFerry=DolphinFerry.new().build_circuit(null,saddles,landings,{
    "arc_heights":ARCS,"mid_offsets":MID_OFFSETS,"berth_yaws":yaws,
    "air_leads":[220.,215.,230.,215.],
    "berth_offset":_motion_offset,
    "cruise_speed":CRUISE,"dwell":DWELL,"start_stop":origin,
    "can_board":_can_board,"open":_is_open})
  if not is_instance_valid(boat):push_error("Passenger circuit authoring rejected");continue
  boat.name="PassengerDolphin%d"%ferries.size()
  ferries.append(boat)
  add_child(boat)
  # Wait for the assembled actual Main before starting the timetable.
  boat.set_physics_process(false)
 if ferries.size()==2:
  level.ridge.ferry=ferries[0]
  level.gloom.ferry=ferries[1]

func _add_berth_fx(i:int)->void:
 add_child(preload("res://scripts/world/dock_rat_crew.gd").new().setup(self,i))
 var berth:=Transform3D(Basis(Vector3.UP,yaws[i]),saddles[i])*Transform3D(Basis.IDENTITY,Vector3(0,0,-19.0))
 preload("res://scripts/buildings/downdraft.gd").on(self,berth,Vector2(11.0,16.4),0.8,i==2)
 if i!=0:
  preload("res://scripts/buildings/berth_signal.gd").beside(self,Transform3D(Basis(Vector3.UP,yaws[i]),saddles[i]),{"snow":0.0 if i==2 else 0.6,"fare":DolphinFerry.FARE})

# The true routes exist on the timetable even when no player is near their
# geometry. Each port's original builder runs at most once, near a seat or
# before accepting a ferry ride to that port.
func _build_spawn_local(level:Node,positions:PackedVector3Array)->Node3D:
 _deferred_ports=true
 _level=level
 ports.resize(2);extensions.resize(6)
 var gloom_saddle:=Vector3(-157.,225.,-911.45)
 var gloom_yaw:=PI
 var gloom_land:=gloom_saddle+Basis(Vector3.UP,gloom_yaw)*Vector3(0,0,-6.)
 saddles=PackedVector3Array([ISLANDS.SADDLE,PLAN.MID_SADDLE,gloom_saddle,PLAN.BEAR_SADDLE])
 landings=PackedVector3Array([ISLANDS.LANDING,PLAN.MID_LAND,gloom_land,PLAN.BEAR_LAND])
 yaws=PackedFloat32Array([PI,PLAN.MID_YAW,gloom_yaw,PLAN.BEAR_YAW])
 var hot:=SPAWN_INTEREST.required(positions)
 if not 0 in hot:
  _far_island_proxy=ISLANDS.far_only()
  add_child(_far_island_proxy)
 for port in hot:
  _construct_port(port)
  _region_ready[port]=true
 _build_boats(level,level.ridge.ferry,level.gloom.ferry)
 return self

func is_port_ready(stop:int)->bool:
 return not _deferred_ports or bool(_region_ready.get(stop,false))

func _construct_port(stop:int)->void:
 match stop:
  0:
   island_harbor=ISLANDS.new().build(_level.terrain)
   island_harbor._bob_clock=_bob_clock
   island_harbor.set_bob_phase(_bob_clock/ISLANDS.BOB_PERIOD)
   extensions[0]=island_harbor
   add_child(island_harbor)
   if is_instance_valid(_far_island_proxy):
    _far_island_proxy.queue_free()
    _far_island_proxy=null
  1:
   var at:Vector3=saddles[1]+Basis(Vector3.UP,yaws[1])*Vector3(0,0,-23.2)
   ports[0]=PORT.new().build(_level.high,saddles[1],landings[1],yaws[1],&"middle",_level.high.land_face_y(at.x,at.z))
   add_child(ports[0])
   extensions[2]=GOLDEN_SPUR.new().build(_level.high)
   add_child(extensions[2])
   _sign("WEST SWITCHBACK  ·  GLOOM AFTER MINE DISCOVERY",landings[1]+Vector3(0,2.0,5.3),PLAN.MID_YAW)
  2:
   extensions[1]=EXTENSION.new().build(_level.high,GLOOM_LIFT.EXIT,saddles[2],landings[2],yaws[2],&"gloom")
   add_child(extensions[1])
   extensions[4]=LIGHTNING.new().build(_level.high);add_child(extensions[4])
   extensions[5]=GLOOM_LIFT.new().build(_level.high);add_child(extensions[5])
   _sign("BEAR EAST QUAY NEXT",landings[2]+Vector3(0,2.0,3.5),yaws[2])
  3:
   if not _level.has_node("BearWharf"):_level.add_child(BearWharf.new().build(_level.high))
   var at:Vector3=saddles[3]+Basis(Vector3.UP,yaws[3])*Vector3(0,0,-23.2)
   ports[1]=PORT.new().build(_level.high,saddles[3],landings[3],yaws[3],&"bear_east",_level.high.land_face_y(at.x,at.z))
   add_child(ports[1])
   extensions[3]=EXPEDITION.new().build(_level.high,saddles[3],ports[1].path_anchor());add_child(extensions[3])
   _sign("BEAR EAST  ·  CLOUD DOCK NEXT",landings[3]+Vector3(5.3,2.0,0),PLAN.BEAR_YAW)
 _add_berth_fx(stop)

func _request_port(stop:int)->void:
 if not _deferred_ports or is_port_ready(stop) or _region_pending.has(stop) or stop<0 or stop>=4:return
 _region_pending[stop]=true
 _pump_port_queue.call_deferred()

func _pump_port_queue()->void:
 if _constructing or _region_pending.is_empty() or not is_inside_tree():return
 _constructing=true
 var stop:int=_region_pending.keys()[0]
 _construct_port(stop)
 # Never grant boarding while the original bodies are still being added.
 await get_tree().physics_frame
 await get_tree().physics_frame
 if not is_inside_tree():return
 var sites:Array=[]
 if stop==1:sites=["west_switchback_dock"]
 elif stop==3:sites=["bear_wharf","bear_watch_terrace"]
 if not sites.is_empty():
  await load("res://scripts/upper_route_checkpoints.gd").install(_level,sites)
 _region_ready[stop]=true
 _region_pending.erase(stop)
 _constructing=false
 _pump_port_queue.call_deferred()

func _physics_process(dt:float)->void:
 if not _deferred_ports:return
 _bob_clock=fposmod(_bob_clock+dt,ISLANDS.BOB_PERIOD)
 if is_instance_valid(_far_island_proxy):
  _far_island_proxy.position.y=sin(_bob_clock/ISLANDS.BOB_PERIOD*TAU)*ISLANDS.BOB_AMPLITUDE
 if not is_instance_valid(_main) or not _main.is_playing():return
 _proximity_clock-=dt
 if _proximity_clock>0.:return
 _proximity_clock=.25
 var points:=PackedVector3Array()
 for pet in _main.all_pets():
  if is_instance_valid(pet) and not pet.roster_dormant and not pet.puppet:points.append(pet.global_position)
 for stop in SPAWN_INTEREST.required(points):_request_port(stop)

func cold_checkpoint_sites()->Array:
 var result:Array=[]
 if not is_port_ready(1):result.append("west_switchback_dock")
 if not is_port_ready(3):result.append_array(["bear_wharf","bear_watch_terrace"])
 return result

func activate(main:Node)->void:
 _main=main
 if is_instance_valid(main.world_stream_host) and main.world_stream_host.admitted:
  _stream_guard=preload("res://scripts/world/ferry_arrival_reservation.gd").new(_stream_destination,_stream_rider,_stream_pin)
 for f:DolphinFerry in ferries:
  f.main=main
  if is_instance_valid(_stream_guard):f.set_travel_guard(_stream_guard.handle)
  f.set_physics_process(true)

# Four original authored providers, independent of the analytic terrain.
# Token 5 for a true solo companion is transport-only (never Game seat data).
func _stream_rider(p:Node)->int:
 if not is_instance_valid(p) or not _main.all_pets().has(p) or p.puppet:return 0
 for pl in _main.players:
  if pl.pet==p:
   return preload("res://scripts/world/lan_stream_seats.gd").slot_for(_main,p)
 if _main.players.size()==1 and p in [_main.stiffles,_main.larry] and not p.roster_dormant:return 5
 return 0

func _stream_destination(stop:int,seat:int,at:Vector3)->Dictionary:
 if not is_port_ready(stop):
  _request_port(stop);return {}
 var frame:Node3D;var body:PhysicsBody3D
 match stop:
  0:
   frame=island_harbor.island;body=island_harbor.place.made.PassengersGangway.get_node_or_null("Body")
  1:
   frame=ports[0];body=frame.get_node_or_null("WalkablePort")
  2:
   frame=extensions[1];body=frame.get_node_or_null("AnnexWalkAndGuards")
  3:
   frame=ports[1];body=frame.get_node_or_null("WalkablePort")
  _:return {}
 if not is_instance_valid(frame) or not is_instance_valid(body):return {}
 return {"seat":seat,"stratum":"passenger:%d"%stop,"frame":frame,"bodies":[body],"local_root":frame.to_local(at),"resident":_stream_destination_ready}

func _stream_destination_ready(_stratum:String,at:Vector3)->String:
 return "ready" if _main.world_stream_host.sweep(at,at+Vector3.DOWN*1.35,.55,1.70) else "pending"

# Monotone resident providers: a lease persists until exact handoff, no
# physical owner can be evicted. Hold requests both genuine footprints;
# the reservation subsequently checks actual bodies, rays and drop.
func _stream_pin(phase:String,_f:Node, _from:int,_to:int,rows:Array)->bool:
 if not is_instance_valid(_main.world_stream_host):return false
 if phase=="release":return true
 var all_ready:=true
 for row in rows:
  if not is_instance_valid(row.frame) or not row.frame.is_inside_tree():return false
  var at:Vector3=row.frame.to_global(row.local_root)
  all_ready=(_stream_destination_ready(row.stratum,at)=="ready") and all_ready
 return all_ready if phase=="handoff" else phase in ["hold","replace"]

func _motion_offset(stop:int)->Vector3:
 if stop!=0:return Vector3.ZERO
 if is_instance_valid(island_harbor):return island_harbor.bob_offset()
 return Vector3.UP*sin(_bob_clock/ISLANDS.BOB_PERIOD*TAU)*ISLANDS.BOB_AMPLITUDE if _deferred_ports else Vector3.ZERO

func _is_open(from:int)->bool:
 if not is_port_ready(from):return false
 if from!=1:return true
 if not is_instance_valid(_main):return false
 var seen:Array=_main.exploration_map.to_save()
 return seen.has("mount_gloom") or seen.has("gloom_wharf")

func _can_board(_pet:Node,from:int,to:int)->bool:
 if _deferred_ports:
  if not is_port_ready(from):_request_port(from);return false
  if _is_open(from) and not is_port_ready(to):
   _request_port(to)
   return false
 # Preserve the first discovery of Jadeite Mine and Mount Gloom; the old
 # first ferry was a shortcut to Summit Camp, not straight into Gloom.
 # The volcanic-to-summit service remains available once physically there.
 if _is_open(from):
  if is_instance_valid(_main) and _main.get_script()!=null and _main.get_script().resource_path=="res://scripts/main.gd" and is_instance_valid(_main.world_stream_host) and is_instance_valid(_main.world_stream_host.cold_mine_qa) and _main.world_stream_host.cold_mine_qa.runtime_allowed() and to>=0 and to<landings.size() and not _main.world_stream_host.cold_mine_qa.transport_ready(landings[to],_pet):return false
  return true
 if not is_instance_valid(_main):return false
 if Time.get_ticks_msec()>_discovery_notice_at:
  _discovery_notice_at=Time.get_ticks_msec()+4000
  if _main.has_method("_flash"):_main._flash("Reach Mount Gloom through the Jadeite Mine first.")
 return false

func _sign(caption:String,world:Vector3,yaw:float)->void:
 var post:=Node3D.new()
 post.name="PassengerRouteSign"
 add_child(post)
 post.position=world
 post.rotation.y=yaw
 var board:=MeshInstance3D.new()
 var box:=BoxMesh.new()
 box.size=Vector3(3.7,.54,.09)
 box.material=Mats.dark_wood()
 board.mesh=box
 post.add_child(board)
 for side in [-1.,1.]:
  var pole:=MeshInstance3D.new()
  var timber:=BoxMesh.new()
  timber.size=Vector3(.12,2.02,.16)
  timber.material=Mats.dark_wood()
  pole.mesh=timber
  pole.position=Vector3(side*1.63,-1.0,0.)
  post.add_child(pole)
 var sign:=Label3D.new()
 sign.text=caption
 sign.font_size=60
 sign.pixel_size=.006
 sign.outline_size=9
 sign.modulate=Color("#ffe8aa")
 sign.position.z=.058
 sign.billboard=BaseMaterial3D.BILLBOARD_DISABLED
 post.add_child(sign)
