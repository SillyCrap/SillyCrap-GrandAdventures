extends SceneTree
## Actual original prepared high terrain + original scatter vs exact
## native streamed owner with all original snow candidate/jitter support.
const PREP=preload("res://scripts/land/high_prepared_generation.gd")
const HIGH=preload("res://scripts/world/high_stream_candidate.gd")
const PIN=preload("res://scripts/world/snow_stream_support_pins.gd")
const EAST="snow_east_approach"
const WEST="snow_west_approach"
class Level:
 extends RefCounted
 var high:Node3D
 var campfires=[]
class MainFixture:
 extends Node3D
 var state:=1
 var guest=false
 var net
 var exploration_map
 var players=[]
 var level:=Level.new()
 func is_playing():return state==1
 func player(slot):
  for s in players:
   if s.slot==slot:return s
  return null
class Seat:
 extends RefCounted
 var pet:Node3D
 var slot=1
 var remote=false
 var leaving=false
class Traveller:
 extends CharacterBody3D
 signal respawned
 var prefix="p1_"
 var controlled=true
 var menu_input_blocked=false
 var roster_dormant=false
 var puppet=false
 var knocks=0
 func can_return_to_checkpoint():return true
 func knocked(_d,_big=false):knocks+=1
 func respawn():position=Vector3.ZERO;respawned.emit()
class HighSlice:
 extends Node3D
 var baked:Resource
 func land_face_y(x:float,z:float)->float:
  var gx:=clampf((x-baked.from.x)/baked.step,0.,baked.w-1.001)
  var gz:=clampf((z-baked.from.y)/baked.step,0.,baked.d-1.001)
  var i:=int(gx);var j:=int(gz);var u:=gx-i;var v:=gz-j
  var n:int=baked.w;var h:PackedFloat32Array=baked.h;var o:=j*n+i
  return h[o]+(h[o+1]-h[o])*u+(h[o+n]-h[o])*v if u+v<=1.0 else h[o+1+n]+(h[o+n]-h[o+1+n])*(1.-u)+(h[o+1]-h[o+1+n])*(1.-v)
var good:=0
var bad:=0
var game
var director_script:Script
var snapshots:={}
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 good+=int(ok);bad+=int(not ok);print("SNOW OWNER ","PASS " if ok else "FAIL ",label)
func spin(n:int):
 for i in n:await physics_frame
func checkpoints(main)->void:
 for at in [Vector3(2.28,13,-181.5),Vector3(-78.4,70.27,-429.2),Vector3(-97,96.9,-551.2),Vector3(-69.9,100.06,-568.1),Vector3(-101.6,107.2,-497),Vector3(-98.6,112,-525.2),Vector3(-188,84,-502.5),Vector3(-142.236,90.91792,-533.694),Vector3(-158,125.8,-601.5),Vector3(-8,104,-577.2),Vector3(54.675,105,-594.563),Vector3(118,106,-613.2),Vector3(197,115.45,-633.5),Vector3(157.4,131.5,-566.8),Vector3(87.,49.,-339.),Vector3(-76.5,146.9387,-741.),Vector3(-20.5,159.,-690.)]:
  var n:=Node3D.new();main.add_child(n);n.position=at;main.level.campfires.append(n)
func build(streamed:bool)->Dictionary:
 var main:=MainFixture.new();root.add_child(main)
 var high:=HighSlice.new();main.add_child(high);main.level.high=high
 var ppath:="user://high-prepared-audit.prepared-draft.res"
 high.baked=ResourceLoader.load(ppath,"",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
 if not PREP.verify_draft(high.baked):return {}
 var bowl=load("res://scripts/world/bee_bowl.gd")
 var land:Node3D
 var rt:Node3D
 if streamed:
  var draft=ResourceLoader.load("user://high-actual-authoring.draft.res")
  var plan:Dictionary=draft.get_meta("plan").duplicate(true)
  var survey:Dictionary=draft.get_meta("survey")
  plan.schema=2;plan.generation="prepared-high:"+high.baked.get_meta(PREP.META).identity.fingerprint
  plan.source_sha=FileAccess.get_sha256(ppath);plan.lead_radius=48.;plan.vertical_lead=40.;plan.auto_interest=false
  plan.native_route_certificate=true;plan.admission_owner_verified=true
  var active:={"schema":1,"host_verified":true,"seats":[{"slot":1,"at":survey.unassigned.spawn[0],"requires_here":false}],"pins":[],"cameras":[]}
  var result:=HIGH.compose(high.baked,plan,active,PIN.rectangles(director_script.STRETCHES))
  if result.is_empty():return {}
  land=result.root;rt=land.get_meta("cell_stream")
 else:
  bowl.trees(high.baked);land=high.baked.build()
 high.add_child(land);high.add_child(bowl.rock(high.baked.land().skin()))
 main.exploration_map=load("res://scripts/exploration_map.gd").new()
 main.exploration_map.register_atlas_site("three_lantern_city",Vector3(85,49,-335))
 checkpoints(main)
 var pet:=Traveller.new();var c:=CollisionShape3D.new();var shape:=CapsuleShape3D.new();shape.radius=.25;shape.height=1.;c.shape=shape;c.position.y=.5;pet.add_child(c);main.add_child(pet);pet.position=Vector3(0,50,-220)
 var seat:=Seat.new();seat.pet=pet;main.players.append(seat)
 return {"main":main,"high":high,"pet":pet,"rt":rt}

func sample(d:Node3D)->Dictionary:
 var report:={}
 for id in [EAST,WEST]:
  var rows:Array=[]
  for data in director_script.STRETCHES[id]:
   var axis:Vector2=data.axis.normalized()
   for j in [data.jitter.x,0.,data.jitter.y]:
    var q:Dictionary=data.duplicate(true);q.center=data.center+axis*j;q.bounds=Rect2(data.bounds.position+axis*j,data.bounds.size)
    rows.append([data.key,j,d._stretch_supported(q)])
  report[id]=rows
 return report
func at_ground(d:Node3D,p:Vector2)->Vector3:
 var y:float=d.high.land_face_y(p.x,p.y)
 var hit:Dictionary=d._ground(Vector3(p.x,y,p.y),2.8,false)
 return Vector3.INF if hit.is_empty() else hit.position+Vector3.UP*.025
func enter(d:Node3D,p:Traveller,id:String,data:Dictionary,direction:int)->bool:
 p.global_position=Vector3(0,50,-220);await spin(1);d._physics_process(1./60.)
 var axis:Vector2=data.axis.normalized()*float(direction)
 var edge:Vector2=d._axis_edge(data,-float(direction))
 for j in 10:
  var pos:=at_ground(d,edge+axis*(-1.5+.4*j))
  if not pos.is_finite():return false
  p.global_position=pos;await spin(1);d._physics_process(1./60.)
  if not d.pack_for(id).is_empty():return true
 return false
func run():
 game=root.get_node("Game")
 director_script=load("res://scripts/snow_enemy_encounters.gd")
 for streamed in [false,true]:
  game.reset()
  var stage:=build(streamed)
  check(not stage.is_empty(),"actual source high provider "+str(streamed))
  if bad:quit(2);return
  if streamed:
   var rt:Node3D=stage.rt
   for i in 900:
    var all:bool=rt.initial_ready()
    for key in rt.get_meta("eager_snow_support_batches",[]):
     all=all and int(rt.scatter_stream._rows[key].state)==3
    if all:break
    await physics_frame
   check(rt.initial_ready(),"actual pinned high cell geometry and decor ready")
   print("SNOW OWNER native initial ",rt.initial_keys().size(),"/343 exact snow support cell keys ",rt.get_meta("eager_snow_support_keys",[]).size()," exact batch keys ",rt.get_meta("eager_snow_support_batches",[]).size())
  else:await spin(5)
  var d=director_script.new().setup(stage.main,1,true);stage.main.add_child(d);d.set_physics_process(false);await spin(3)
  var support:=sample(d)
  if not streamed:snapshots.support=support
  else:check(support==snapshots.support,"all 27 original base/jitter endpoints have identical native support with exact original decor")
  print("SNOW OWNER native support ",support)
  d.queue_free();await spin(2)
  for seed in range(1,17):
   game.reset();stage.pet.position=Vector3(0,50,-220)
   d=director_script.new().setup(stage.main,seed,true);stage.main.add_child(d);d.set_physics_process(false);await spin(1)
   d._physics_process(1./60.)
   var chosen:={"east":d.selected_stretch(EAST),"west":d.selected_stretch(WEST),"rng":d.rng.state,"status":d.encounter_status()}
   if not streamed:snapshots[seed]=chosen
   else:check(chosen==snapshots[seed],"seed "+str(seed)+" exact original selection, bounded attempts and RNG parity")
   if seed==1 and streamed:
    for id in [EAST,WEST]:
     var data:Dictionary=d.selected_stretch(id)
     check(not data.is_empty(),id+" genuine selected road")
     if data.is_empty():continue
     for direction in [1,-1]:
      var entered:bool=await enter(d,stage.pet,id,data,direction)
      check(entered,id+" original native entry direction "+str(direction))
      if entered:
       check(d.pack_for(id).all(func(e):return not d._ground(e.global_position,1.).is_empty() and d._away_from_checkpoint(e.global_position)),"all members exact physical safe original source")
       stage.pet.global_position=Vector3(0,50,-220);await spin(1);d._physics_process(1./60.)
       check(d.pack_for(id).is_empty() and d.selected_stretch(id).center==data.center,"retreat resets without reroll")
    var data:Dictionary=d.selected_stretch(EAST)
    if not data.is_empty() and await enter(d,stage.pet,EAST,data,1):
     for enemy in d.pack_for(EAST).duplicate():enemy.defeat(Vector3.RIGHT);d.actor_defeated(enemy)
     check(not game.snow_zone_ready(EAST),"clear persists original stable region ledger")
     stage.pet.position=Vector3(0,50,-220);await spin(1);d._physics_process(1./60.)
     check(not await enter(d,stage.pet,EAST,data,-1),"cooldown blocks original road")
     stage.pet.position=Vector3(0,50,-220);await spin(1);d._physics_process(1./60.)
     game.snow_encounters.restore({});d._physics_process(1./60.)
     check(not d.selected_stretch(EAST).is_empty(),"same original ledger rearm selection")
    else:check(false,"actual streamed region clear entry")
   d.queue_free();await spin(2)
  stage.main.queue_free();await spin(4)
 print("SNOW OWNER scope ",good,"/",good+bad)
 quit(int(bad>0))
