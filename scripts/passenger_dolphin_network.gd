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

func build(level:Node)->Node3D:
 name="PassengerDolphinNetwork"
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
 cloud_old.get_parent().remove_child(cloud_old)
 cloud_old.free()
 gloom_old.get_parent().remove_child(gloom_old)
 gloom_old.free()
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
 # Their wings blow the snow (at Gloom, the ash) off the boards as they come and go.
 for i in saddles.size():
  var berth:=Transform3D(Basis(Vector3.UP,yaws[i]),saddles[i])*Transform3D(Basis.IDENTITY,Vector3(0,0,-19.0))
  preload("res://scripts/buildings/downdraft.gd").on(self,berth,Vector2(11.0,16.4),0.8,i==2)
  # Red smoke or green: may you board? (The island bobs, and its post with it.)
  # Cloud passenger signal is fitted directly to its authored moving gangway.
  # The other berths retain the existing survey-based posts.
  if i!=0:
   preload("res://scripts/buildings/berth_signal.gd").beside(self,Transform3D(Basis(Vector3.UP,yaws[i]),saddles[i]),{"snow":0.0 if i==2 else 0.6})
 if ferries.size()==2:
  level.ridge.ferry=ferries[0]
  level.gloom.ferry=ferries[1]
 _sign("WEST SWITCHBACK  ·  GLOOM AFTER MINE DISCOVERY",landings[1]+Vector3(0,2.0,5.3),PLAN.MID_YAW)
 _sign("BEAR EAST  ·  CLOUD DOCK NEXT",landings[3]+Vector3(5.3,2.0,0),PLAN.BEAR_YAW)
 _sign("BEAR EAST QUAY NEXT",landings[2]+Vector3(0,2.0,3.5),gloom_yaw)
 return self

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
  if pl.pet==p and not pl.remote:return pl.slot
 if _main.players.size()==1 and p in [_main.stiffles,_main.larry] and not p.roster_dormant:return 5
 return 0

func _stream_destination(stop:int,seat:int,at:Vector3)->Dictionary:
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
 return island_harbor.bob_offset() if stop==0 and is_instance_valid(island_harbor) else Vector3.ZERO

func _is_open(from:int)->bool:
 if from!=1:return true
 if not is_instance_valid(_main):return false
 var seen:Array=_main.exploration_map.to_save()
 return seen.has("mount_gloom") or seen.has("gloom_wharf")

func _can_board(_pet:Node,from:int,_to:int)->bool:
 # Preserve the first discovery of Jadeite Mine and Mount Gloom; the old
 # first ferry was a shortcut to Summit Camp, not straight into Gloom.
 # The volcanic-to-summit service remains available once physically there.
 if _is_open(from):return true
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
