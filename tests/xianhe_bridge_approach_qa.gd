extends SceneTree
## Candidate only: native Great Bridge / High Lake public approach evidence,
## not an owner-confirmed Xianhe encounter location.
const ROCK=preload("res://scripts/world/mountain_rock.gd")
const SKIN=preload("res://scripts/land/skin.gd")
const DRESS=preload("res://scripts/land/dress.gd")
const LAND=preload("res://scripts/high_lake_landform.gd")
const REG=preload("res://scripts/world/alternate_dimension_location_registry.gd")
const MODEL="res://assets/models/dimension_capture/beasts/shadow_wing_crane_xianhe/rig/shadow_wing_crane_xianhe_motion.gltf"
const BOUNDS=Rect2(-135,-895,160,155)
var level
var high
var lake
var space:PhysicsDirectSpaceState3D
var good:=0
var bad:=0
var respawns:=0

func _initialize():
 create_timer(250.).timeout.connect(quit.bind(2))
 run.call_deferred()

func check(ok:bool,label:String):
 good+=int(ok);bad+=int(not ok);print("XIANHE BRIDGE ","PASS " if ok else "FAIL ",label)

func run():
 seed(42)
 level=load("res://scripts/level.gd").new();root.add_child(level)
 high=load("res://scripts/high_mountain.gd").new();high.name="HighMountain";level.high=high;level.add_child(high)
 high.w=int((high.X1-high.X0)/high.STEP)+1;high.d=int((high.Z1-high.Z0)/high.STEP)+1
 high.rock=load(ROCK.FILE);high.rock.ours();high.fine=high.rock.h;high.fine_x=roundi((high.X0-high.rock.from.x)/high.rock.step);high.fine_z=roundi((high.Z0-high.rock.from.y)/high.rock.step)
 var land=Node3D.new();land.name="Land";high.add_child(land)
 var body=StaticBody3D.new();body.name="Ground";land.add_child(body);body.add_to_group("land")
 var it=high.rock.land();var count=0
 for q in high.rock.cells:
  var a:AABB=q[0].get_aabb()
  if not Rect2(a.position.x,a.position.z,a.size.x,a.size.z).intersects(BOUNDS):continue
  SKIN.show(land,body,q,it.skin(),SKIN.CELL*high.rock.step);count+=1
 var things=DRESS.make_things(it,land)
 for k in DRESS.chosen(it):
  if k.get("near",false) or not high.rock.strewn.has(k.name):continue
  var paint=DRESS.material(it,k)
  for q in high.rock.strewn[k.name]:
   if not q[2].any(func(row):return BOUNDS.grow(12).has_point(Vector2(row[0].origin.x,row[0].origin.z))):continue
   DRESS.put_batch(it,land,things,k,q,paint)
 # Include native carved mouths, not just the visible terrain cells.
 var mouth=StaticBody3D.new();mouth.name="RockAroundMine";mouth.add_to_group("land")
 var shape=CollisionShape3D.new();var solid=ConcavePolygonShape3D.new()
 solid.set_faces(load("res://scripts/land/collision_faces.gd").extract(high.rock.notes.mouths))
 shape.shape=solid;mouth.add_child(shape);high.add_child(mouth)
 print("MOUNT ",count," cells ",things.list.size()," scatter")
 lake=load("res://scripts/high_lake_adventure.gd").new().build(high);high.add_child(lake)
 var rail=load("res://scripts/high_lake_rail_crossing.gd").new().build(high);high.add_child(rail)
 for node in level.find_children("*","Node",true,false):
  node.set_process(false);node.set_physics_process(false)
 for i in 8:await physics_frame
 space=level.get_world_3d().direct_space_state
 await load("res://scripts/upper_route_checkpoints.gd").install(level,["great_wall_lakeshore"])
 var row:Dictionary=REG.capture_for("shadow_wing_crane_xianhe")
 var site:Dictionary=REG.site_for("bridge")
 var tarot:Dictionary=REG.tarot_for(23)
 check(row.get("owner_name")=="Xianhe" and row.get("owner_location")=="Bridge" and row.get("native_model")==MODEL and tarot.get("model_id")!=row.get("model_id"),"exact independent source capture identity, not Tarot 23")
 check(site.get("return_fire")=="" and site.get("checkpoint_site")=="" and REG.resolve_owner(level,"bridge")==lake.get_node_or_null("LakeInletBridge"),"actual nominated Great Bridge source owner; registry deliberately selects no return or portal")
 var actor=load(MODEL).instantiate()
 var box:AABB=load("res://scripts/world/niu_hu_site_survey.gd")._bounds(actor,Transform3D.IDENTITY)
 check(box.size.x>0.5 and box.size.y>0.5 and box.size.z>0.5,"authentic detached Xianhe rest envelope "+str(box));actor.free()
 var fire=level.get_node_or_null("GreatWallLakeshoreFire")
 check(is_instance_valid(fire) and fire.seat_pads.size()==5,"existing Great Wall lakeshore fire with five registered pads, not capture return")
 if not is_instance_valid(fire):finish();return
 var pads_ok:=true
 for pad:Vector3 in fire.seat_pads:
  var hit:=floor_at(pad)
  pads_ok=pads_ok and not hit.is_empty() and hit.position.y>LAND.LAKE_Y+.55 and hit.normal.y>.81
 check(pads_ok,"five original pads have native dry walkable terrain")
 var line:Array=[Vector3(LAND.bridge_center_x(-832.),LAND.BRIDGE_NORTH.y,-832.),LAND.BRIDGE_NORTH,Vector3(-67.5,LAND.BRIDGE_NORTH.y+.52,-840.2)]
 line.append_array(LAND.LAKE_DESCENT)
 # Select the existing public pad nearest the final path point. Never
 # register it as a capture return; this is just a real walking endpoint.
 var end:Vector3=line[-1]
 var nearest:Vector3=fire.seat_pads[0]
 for pad:Vector3 in fire.seat_pads:
  if pad.slide(Vector3.UP).distance_to(end.slide(Vector3.UP))<nearest.slide(Vector3.UP).distance_to(end.slide(Vector3.UP)):nearest=pad
 line.append(nearest)
 var length:=0.
 for n in range(1,line.size()):length+=(line[n]-line[n-1]).slide(Vector3.UP).length()
 print("XIANHE BRIDGE PATH ",line.size()," points, ",length," m horizontal, existing public pad ",nearest)
 var missing:=0
 for p:Vector3 in line:
  if floor_at(p).is_empty():missing+=1
 check(missing==0,"all authored bridge-to-shore route waypoints have native collision floor")
 for who in ["stiffles","larry"]:
  var pet=load("res://scripts/pet.gd").new();pet.setup(who,"p1_");pet.controlled=true;root.add_child(pet)
  respawns=0;pet.respawned.connect(func():respawns+=1)
  var start:=floor_at(line[0],pet.get_rid())
  if start.is_empty():check(false,who+" bridge floor unavailable");pet.queue_free();await process_frame;continue
  pet.global_position=start.position+Vector3.UP*.12;pet.velocity=Vector3.ZERO;pet.forced={"move":Vector3.ZERO}
  for i in 15:await physics_frame
  check(pet.is_on_floor(),who+" grounded at original bridge deck")
  var forward=await walk(pet,line)
  check(forward,who+" uninterrupted native controller walk from bridge to genuine lakeshore pad")
  if forward:
   var back=line.duplicate();back.reverse()
   check(await walk(pet,back),who+" uninterrupted return to bridge")
  check(respawns==0,who+" no accidental respawn")
  pet.queue_free();await process_frame
 check(REG.site_for("bridge").get("return_fire")=="" and level.find_children("DevCaptureBeast_*","Node",true,false).is_empty(),"no capture enrollment, no new return authority")
 finish()

func floor_at(p:Vector3,exclude:=RID())->Dictionary:
 var q=PhysicsRayQueryParameters3D.create(p+Vector3.UP*2.,p-Vector3.UP*8.,1)
 if exclude.is_valid():q.exclude=[exclude]
 return space.intersect_ray(q)

func walk(pet,route:Array)->bool:
 for pt:Vector3 in route:
  var hit:=floor_at(pt,pet.get_rid())
  if hit.is_empty():return false
  var target:Vector3=hit.position
  var reached:=false
  for tick in 600:
   var d:Vector3=(target-pet.global_position).slide(Vector3.UP)
   if respawns>0 or pet.fainted or pet.has_meta("passing") or pet.bubble_visit!=null:return false
   if d.length()<.55 and absf(target.y-pet.global_position.y)<.95 and pet.is_on_floor():
    reached=true;break
   pet.forced={"move":d.normalized()*.68}
   await physics_frame
  if not reached:
   print("STALL ",pet.global_position," => ",target)
   for k in pet.get_slide_collision_count():
    print("BLOCK ",pet.get_slide_collision(k).get_collider().get_path()," ",pet.get_slide_collision(k).get_normal())
   pet.forced={"move":Vector3.ZERO};return false
 pet.forced={"move":Vector3.ZERO};return true

func finish():
 print("XIANHE BRIDGE SUMMARY ",good,"/",good+bad)
 level.queue_free()
 for i in 10:await process_frame
 level=null;high=null;lake=null;space=null
 quit(int(bad>0))
