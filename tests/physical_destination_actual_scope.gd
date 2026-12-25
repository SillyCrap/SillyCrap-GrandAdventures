extends SceneTree
## Actual production Cloud wharf builder and actual baked cave shapes only.
## No full world, no teleport, no approved provider manifest.
const G=preload("res://scripts/world/physical_destination_scope.gd")
const CAVE=preload("res://tests/opening_cinematics_source_cave.gd")
var good:=0
var bad:=0
var world:=Node3D.new()
var status_by_stratum:={"cloud":"full","cave":"full"}
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 good+=int(ok);bad+=int(not ok);print("PHYSICAL DEST ","PASS " if ok else "FAIL ",label)
func spin():
 for i in 4:await physics_frame
func ready(s:String,_at:Vector3)->String:return status_by_stratum.get(s,"unknown")
func row(seat:int,s:String,frame:Node3D,bodies:Array,local:Vector3)->Dictionary:
 return {"seat":seat,"stratum":s,"frame":frame,"bodies":bodies,"local_root":local,"resident":ready}
func run():
 root.add_child(world)
 var SKY=load("res://scripts/world/sky_harbour.gd")
 var ROUTE=load("res://scripts/opening_chapter_route.gd")
 var FERRY=load("res://scripts/props/dolphin_ferry.gd")
 var harbour=SKY.new().build(null,false);world.add_child(harbour);harbour.set_physics_process(false)
 var island:Node3D=harbour.island
 # Entire real independent authored floating harbour, without living NPCs.
 var gangway:Node3D=harbour.place.made.PassengersGangway
 var body=gangway.get_node("Body")
 check(body is PhysicsBody3D,"actual native authored passenger gangway body")
 var cave:=CAVE.install(world,false)
 var cave_bodies:Array=[cave.get_node("ExactBakedCaveCollision"),cave.get_node("ExactTurtleCourtCollision")]
 await spin()
 var space:=world.get_world_3d().direct_space_state
 # Real source lookout trace, not a newly authorized checkpoint. This
 # merely tests the physical body gate on an authored cave location.
 var cave_hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(ROUTE.CAVE_OVERLOOK+Vector3.UP*1.5,ROUTE.CAVE_OVERLOOK-Vector3.UP*2.0,1))
 check(not cave_hit.is_empty() and cave_bodies.has(cave_hit.get("collider")),"actual authored overlook floor belongs to baked cave")
 if cave_hit.is_empty():quit(2);return
 var cave_row:=row(5,"cave",cave,cave_bodies,cave.to_local(cave_hit.position+Vector3.UP*.6))
 var cloud_rows:Array=[]
 for i in 5:
  var seat:Vector3=FERRY.SEATS_COOP[i]
  # Exact circuit dismount formula (Cloud yaw PI, multiplier1.33, +.6).
  var foot:=Basis(Vector3.UP,PI)*Vector3(seat.x*1.33,0,seat.z*1.33)
  cloud_rows.append(row(i+1,"cloud",island,[body],SKY.LANDING+foot+Vector3.UP*.6))
 for bob in [0.,SKY.BOB_AMPLITUDE,-SKY.BOB_AMPLITUDE]:
  harbour.set_bob_phase(.25 if bob>0 else .75 if bob<0 else 0.);await spin()
  var all:=G.check_all(cloud_rows,space)
  print("PHYSICAL DEST actual bob ",bob," rows ",all.rows)
  check(all.allowed,"five real circuit dismount feet + full body drop at bob "+str(bob))
  check(absf(all.rows[0].root.y-(SKY.LANDING.y+.6+bob))<.0001,"destination recomputed from moving provider frame")
 var mixed:=G.check_all([cloud_rows[0],cave_row],space)
 print("PHYSICAL DEST mixed ",mixed)
 check(mixed.allowed,"two distinct seats, actual cloud and cave independent providers")
 status_by_stratum.cave="pending"
 check(not G.check_all([cloud_rows[0],cave_row],space).allowed,"all-seat reservation denies pending cave even with genuine native floor")
 status_by_stratum.cave="full"
 var wrong:=cave_row.duplicate();wrong.stratum="cloud";wrong.bodies=[body]
 check(not G.check_one(wrong,space).allowed,"cave cannot masquerade as cloud provider")
 var wrong_height:Dictionary=cloud_rows[0].duplicate();wrong_height.local_root-=Vector3.UP*200.
 check(not G.check_one(wrong_height,space).allowed,"same XZ wrong elevation rejected")
 var unknown:Dictionary=cloud_rows[0].duplicate();unknown.stratum="mine"
 check(not G.check_one(unknown,space).allowed,"unowned mine transit rejected")
 var at:Vector3=island.to_global(cloud_rows[0].local_root)
 var obstruction:=StaticBody3D.new();var c:=CollisionShape3D.new();var b:=BoxShape3D.new();b.size=Vector3(.5,.5,.5);c.shape=b;obstruction.add_child(c);world.add_child(obstruction);obstruction.position=at+Vector3.UP*.8
 await spin()
 check(not G.check_all([cloud_rows[0],cave_row],space).allowed,"actual obstruction rejects full-body root and group release")
 obstruction.queue_free();await spin()
 check(G.check_all([cloud_rows[0],cave_row],space).allowed,"obstruction removal permits fresh live revalidation")
 check(not G.check_all([cloud_rows[0],cloud_rows[0]],space).allowed,"duplicate seat denied")
 gangway.queue_free();await spin()
 check(not G.check_one(cloud_rows[0],space).allowed,"retired provider never admits stale route record")
 print("PHYSICAL DEST scope ",good,"/",good+bad)
 world.queue_free();await process_frame;quit(int(bad>0))
