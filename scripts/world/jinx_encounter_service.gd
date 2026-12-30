extends Node3D
## Rare world encounter adapter. No creature or curse director is installed
## in Main without the owner's certified rig/animated/cel-shaded asset.
const ACTOR=preload("res://scripts/world/jinx_encounter.gd")
const CURSE=preload("res://scripts/world/jinx_bad_luck_director.gd")
const PATH=preload("res://scripts/world/jinx_path_plan.gd")
const CADENCE=preload("res://scripts/world/jinx_rare_cadence.gd")
const LOW=preload("res://scripts/lowland_snow_road.gd")
const GATE=preload("res://scripts/story/voice_scene_gate.gd")
const POLL:=.5
var main:Node3D
var snow:Node3D
var curse:Node3D
var actor:Node3D
var cadence=CADENCE.new()
var poll:=0.
var _incident:=0
var _asset:Dictionary={}
var _route:Dictionary={}
var _was_playing:=false
var _exclusions:Array=[]
var _lake_exclusion:=Rect2()
var _lake_keys:Array=[]
var _sponsor:WeakRef
var _sponsor_slot:=0

static func install(host:Node3D)->Node3D:
 if not is_instance_valid(host) or host.get_script()==null or host.get_script().resource_path!="res://scripts/main.gd":return null
 if ACTOR.verified_asset().is_empty():return null
 var n=load("res://scripts/world/jinx_encounter_service.gd").new()
 if not n._bind(host):
  n.free();return null
 host.add_child(n)
 return n

func _bind(host:Node3D)->bool:
 _asset=ACTOR.verified_asset()
 if _asset.is_empty():return false
 main=host;snow=main.get_node_or_null("SnowEnemyEncounters")
 if not is_instance_valid(snow) or snow.get_script()==null or snow.get_script().resource_path!="res://scripts/snow_enemy_encounters.gd":return false
 var constants:Dictionary=snow.get_script().get_script_constant_map()
 _exclusions=constants.get("SAFE_EXCLUSIONS",[])
 _lake_exclusion=constants.get("LAKE_WIDE_EXCLUSION",Rect2())
 _lake_keys=constants.get("LAKE_PUBLIC_KEYS",[])
 if _exclusions.is_empty():return false
 name="JinxEncounterService"
 curse=CURSE.new().setup(main);curse.lan_directional=_asset.get("visual","")=="directional_sprite";add_child(curse)
 cadence.reset()
 return true

func _playing()->bool:
 return is_instance_valid(curse) and curse._ordinary_world() and not GATE.cinematic(main)

func _allowed(row:Dictionary,at:Vector3)->bool:
 if not is_instance_valid(snow) or not at.is_finite() or not row.bounds.has_point(Vector2(at.x,at.z)):return false
 if not snow._away_from_checkpoint(at):return false
 var uv:=Vector2(at.x,at.z)
 for excluded in _exclusions:
  if excluded==_lake_exclusion and row.get("key","") in _lake_keys:continue
  if excluded.has_point(uv):return false
 if LOW.is_window(row):return LOW.authored_safe(row) and snow._lowland_snowy(at)
 var land=snow.high.get_node_or_null("Land") if is_instance_valid(snow.high) else null
 return LOW.snow_at(land,at) # snow data, not a guessed road/material name

func _window_for(at:Vector3)->Dictionary:
 if not is_instance_valid(snow):return {}
 var uv:=Vector2(at.x,at.z)
 for id in snow.available_stretches:
  var group:Dictionary=snow.zones.get(id,{})
  if group.get("active",false):continue # not a second hazard inside a live battle
  for row in snow.available_stretches[id]:
   if not row.bounds.grow(-.20).has_point(uv):continue
   if not snow._native_window_ready(id,row) or not _allowed(row,at):continue
   var hit:Dictionary=snow._surface_near(at)
   if not hit.is_empty() and absf(float(hit.position.y)-at.y)<.65:return {"id":id,"window":row}
 return {}

func _sample(p:Node3D,out:Array)->void:
 if not is_instance_valid(p) or not p is CharacterBody3D or not p.is_on_floor():return
 var travel:Vector3=p.velocity.slide(Vector3.UP)
 if travel.length()<PATH.MIN_TRAVEL or travel.length()>18.:return
 var at:=p.global_position
 var zone:=_window_for(at)
 if zone.is_empty():return
 out.append({"id":p.get_instance_id(),"at":at,"eligible":true,"moving":true,"body":weakref(p),"zone":zone})

func _collect()->Array:
 var out:Array=[]
 for pl in main.players:
  var p=pl.pet
  if not pl.leaving and curse._eligible(pl.slot,p):_sample(p,out)
 # Powered townfolk may sponsor the same rare opportunity within view, never
 # a separate roll for every resident; no changes to ordinary target lists.
 for n in get_tree().get_nodes_in_group("folk"):
  if curse._npc_eligible(n,true) and n.power in ["honey","giant"]:_sample(n,out)
 return out

func _offer(candidates:Array)->bool:
 var rng:RandomNumberGenerator=cadence.rng
 var start:=rng.randi_range(0,candidates.size()-1)
 for i in mini(candidates.size(),6):
  var sample:Dictionary=candidates[(start+i)%candidates.size()]
  var p=sample.body.get_ref()
  if not is_instance_valid(p):continue
  var target_slot:int=curse.slot_for(p)
  if target_slot>0:
   if not curse._eligible(target_slot,p):continue
  elif not curse._npc_eligible(p,true):continue
  var data:Dictionary=sample.zone.window
  var floor_query:Callable=func(at:Vector3)->Dictionary:return snow._surface_near(at)
  var allow:Callable=func(at:Vector3)->bool:return _allowed(data,at)
  var exclude:Array[RID]=[p.get_rid()]
  var plan:=PATH.choose(get_world_3d().direct_space_state,p.global_position,p.velocity,data.bounds,floor_query,allow,exclude,float(_asset.radius),float(_asset.height),rng.randf_range(-1.,1.))
  if plan.is_empty():continue
  # The actor first emerges well clear of every local seat, not on a head.
  var start_at:Vector3=plan.points[0]
  var safe:=true
  for pl in main.players:
   if is_instance_valid(pl.pet) and not pl.leaving and pl.pet.global_position.distance_to(start_at)<2.:safe=false;break
  if not safe:continue
  _incident+=1
  var n:=ACTOR.new()
  if not n.configure(self,curse,plan,_incident,floor_query,allow):
   n.free();return false
  _route=sample.zone
  _sponsor=weakref(p);_sponsor_slot=target_slot
  actor=n;add_child(n)
  refresh_lan_actor_collision(n)
  return true
 return false

func actor_allowed(n:Node3D)->bool:
 if n!=actor or not _playing() or _route.is_empty() or not is_instance_valid(snow):return false
 if snow.zones.get(_route.id,{}).get("active",false):return false
 if not _allowed(_route.window,n.global_position):return false
 for pl in main.players:
  if not pl.leaving and is_instance_valid(pl.pet) and curse._eligible(pl.slot,pl.pet) and pl.pet.global_position.distance_to(n.global_position)<42.:return true
 return false

func _physics_process(dt:float)->void:
 if not _playing():
  if is_instance_valid(actor):actor.queue_free()
  actor=null;_route.clear();poll=0.;_sponsor=null;_sponsor_slot=0
  if _was_playing:cadence.reset()
  _was_playing=false
  return
 _was_playing=true
 poll+=dt
 if poll<POLL:return
 var elapsed:=minf(poll,.5);poll=0.
 var live:=is_instance_valid(actor) and not actor.is_queued_for_deletion()
 if not live:actor=null;_route.clear();_sponsor=null;_sponsor_slot=0
 var candidates:Array=cadence.observe(elapsed,_collect(),live)
 if not candidates.is_empty():cadence.resolve(_offer(candidates))

func refresh_lan_actor_collision(n:CharacterBody3D)->void:
 if not is_instance_valid(n) or n!=actor or not is_instance_valid(main.net):return
 if main.net.get("jinx_wire")!=null:main.net.jinx_wire.protect_body(main.net,n,n.network_key())

func refresh_lan_collisions()->void:
 if is_instance_valid(actor):refresh_lan_actor_collision(actor)
 if is_instance_valid(curse):curse.refresh_lan_collisions()

func lan_actor_start_allowed(n:Node3D)->bool:
 if not is_instance_valid(main.net) or int(main.net.mode)==0:return true
 if n!=actor or not _playing() or n.sprite_visual==null:return false
 var p=_sponsor.get_ref() if _sponsor!=null else null
 if not is_instance_valid(p):return false
 if _sponsor_slot>0:
  if not curse._eligible(_sponsor_slot,p):return false
  var pl=curse._seat(_sponsor_slot)
  if pl!=null and pl.remote and not main.net.jinx_wire.ready_for(main.net,_sponsor_slot,p,n.network_key()):return false
 return main.net.jinx_wire.clear_for_nearby(main.net,n.global_position,n.network_key(),30.)

func network_entities()->Dictionary:
 if not _playing():return {}
 var rows:Dictionary={}
 if is_instance_valid(actor) and not actor.is_queued_for_deletion():
  var row:Array=actor.network_row()
  if not row.is_empty():rows[actor.network_key()]=row
 # Prioritize the live crossing and incoming warnings over settled scenic
 # cleanup if several bounded curses happen at once.
 rows.merge(curse.network_entities())
 return rows
