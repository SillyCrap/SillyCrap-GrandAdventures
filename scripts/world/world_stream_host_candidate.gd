extends Node
## Explicit native integration candidate. No default activation. Native
## conservative actor sweep, exact source providers, no arbitrary height
## slices, no eviction or duplicate ordinary builds.
const CELL=preload("res://scripts/land/cell_stream.gd")
const LOWER=preload("res://scripts/world/lower_slopes.gd")
const HIGH=preload("res://scripts/world/high_stream_candidate.gd")
const SNOW_PINS=preload("res://scripts/world/snow_stream_support_pins.gd")
const OPT:="--experimental-world-stream-host"
static var active:Node
var runtimes:Array[Node3D]=[]
var ticks:=0.
var checks:=0
var waits:=0
var lower_seen:=0
var high_seen:=0
var actor_ids:={}
var actor_cover:={}
var cached_motion:=0
var admitted:=false

## Validate and detach both original source providers before ordinary world
## construction; invalid/missing one means zero partial providers.
static func prepare(config:Dictionary)->Dictionary:
 if not OPT in OS.get_cmdline_user_args() or config.is_empty():return {}
 if not config.has_all(["lower_plan","lower_active","high_plan","high_active","prepared_path"]):return {}
 var ppath:String=config.prepared_path
 var prepared=ResourceLoader.load(ppath,"",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
 if not is_instance_valid(prepared):return {}
 var low_plan:Dictionary=config.lower_plan
 if low_plan.get("source_sha")!=FileAccess.get_sha256(LOWER.FILE):return {}
 var low_land:Resource=LOWER.baked()
 var low_rects:Array=[]
 if "--experimental-lowland-snow" in OS.get_cmdline_user_args():
  var lowland=load("res://scripts/lowland_snow_road.gd")
  low_rects=SNOW_PINS.rectangles({lowland.KEY:lowland.windows(load("res://scripts/valley.gd").pass_trail())})
 var low_support:=SNOW_PINS.apply(low_land,low_plan,config.lower_active,low_rects)
 if not low_support.ok:return {}
 var low:Node3D=low_land.build_stream_candidate(low_plan,low_support.active)
 if not is_instance_valid(low):return {}
 var lrt:Node3D=low.get_meta("cell_stream")
 lrt.set_meta("eager_snow_support_batches",low_support.batches)
 lrt.set_meta("eager_snow_support_keys",low_support.keys)
 var rects:=SNOW_PINS.rectangles(load("res://scripts/snow_enemy_encounters.gd").STRETCHES)
 var high:=HIGH.compose(prepared,config.high_plan,config.high_active,rects)
 if high.is_empty():low.free();return {}
 low.name="LowerSlopes"
 return {"low":low,"high":high}

func setup(level:Node3D)->bool:
 var low:Node3D=level.terrain.get_node_or_null("LowerSlopes")
 var high:Node3D=level.high.get_node_or_null("Land")
 for root in [low,high]:
  if not is_instance_valid(root) or not root.has_meta("cell_stream"):return false
  var runtime:Node3D=root.get_meta("cell_stream")
  if not is_instance_valid(runtime):return false
  runtimes.append(runtime)
 name="WorldStreamHostCandidate"
 process_physics_priority=-100
 return runtimes.size()==2

func initial_ready()->bool:
 if runtimes.size()!=2:return false
 for r in runtimes:
  if not r.initial_ready():return false
  var scatter:Node3D=r.scatter_stream
  if not is_instance_valid(scatter):return false
  for key in r.get_meta("eager_snow_support_batches",[]):
   if not scatter._rows.has(key) or int(scatter._rows[key].state)!=3:return false # BatchState.READY
 return true

func admit()->void:
 if initial_ready():admitted=true;active=self

func _exit_tree()->void:
 if active==self:active=null

## Every body sweep includes true original physical XYZ bounds for whole
## sloping source cells and exact scatter mesh bounds. Unknown independent
## providers remain ordinary full; no inferred destination authorization.
func sweep(a:Vector3,b:Vector3,radius:float,height:float)->bool:
 if not admitted or not a.is_finite() or not b.is_finite():return false
 var start:=Vector3(minf(a.x,b.x)-radius,minf(a.y,b.y)-.8,minf(a.z,b.z)-radius)
 var end:=Vector3(maxf(a.x,b.x)+radius,maxf(a.y,b.y)+height+.8,maxf(a.z,b.z)+radius)
 return _check_box(AABB(start,end-start))

func _check_box(box:AABB)->bool:
 var at:=box.get_center()
 var reach:=Vector2(box.size.x,box.size.z).length()*.5
 var allowed:=true
 for i in runtimes.size():
  var rt:=runtimes[i]
  var missing:=PackedStringArray()
  for key in rt.interested(at,reach):
   if not rt.bounds(key).grow(.10).intersects(box):continue
   if i==0:lower_seen+=1
   else:high_seen+=1
   if rt.state(key)!=CELL.CellState.READY:
    missing.append(key)
  if not missing.is_empty():
   rt.request_cell_keys(missing);allowed=false
  if is_instance_valid(rt.scatter_stream) and not rt.scatter_stream.sweep_ready(box):
   allowed=false
  if not missing.is_empty():rt.request_points([at])
 checks+=1;waits+=int(not allowed)
 return allowed

static func motion(body:CharacterBody3D,delta:Vector3,radius:float,height:float)->bool:
 if not is_instance_valid(active):return true
 var id:=body.get_instance_id()
 active.actor_ids[id]=true
 var a:=body.global_position;var b:=a+delta
 if not a.is_finite() or not b.is_finite():return false
 var origin:=Vector3(minf(a.x,b.x)-radius,minf(a.y,b.y)-.8,minf(a.z,b.z)-radius)
 var end:=Vector3(maxf(a.x,b.x)+radius,maxf(a.y,b.y)+height+.8,maxf(a.z,b.z)+radius)
 var box:=AABB(origin,end-origin)
 # Monotone one-way residency. A previously certified enclosing physical
 # volume cannot lose any provider in this candidate (no eviction).
 if active.actor_cover.has(id) and active.actor_cover[id].encloses(box):
  active.cached_motion+=1;return true
 if not active._check_box(box):return false
 var margin:=box.grow(1.5)
 if active._check_box(margin):active.actor_cover[id]=margin
 return true

## Strict checkpoint provider readiness; actual checkpoint root supplied by
## Game registry. Original route floor authority remains separate.
static func checkpoint_motion(body:CharacterBody3D,root_point:Vector3,radius:float,height:float,slot:int=0,center:Vector3=Vector3.INF)->bool:
 if not is_instance_valid(active):return true
 if not active.sweep(root_point,root_point+Vector3.DOWN*1.35,radius,height):return false
 # Companions have the original independently-authored offset, not a
 # claimed player seat. Production admission still needs their explicit
 # provider/return policy; do not label this branch a seat certificate.
 if slot==0:return true
 var game=body.get_tree().root.get_node_or_null("Game")
 if not is_instance_valid(game) or not center.is_finite():return false
 var key:=Vector3i((center*10.).round())
 var registry:Dictionary=game.get("_checkpoint_site_pads")
 if not registry.has(key) or slot<1 or slot>5 or not registry[key][slot-1].is_equal_approx(root_point):return false
 return active._registered_floor_ready(body,root_point)

func _floor_owner(hit:Dictionary)->bool:
 if hit.is_empty():return false
 var b=hit.get("collider")
 if not is_instance_valid(b) or not b is PhysicsBody3D or not b.is_inside_tree() or b.is_queued_for_deletion():return false
 for rt in runtimes:
  if rt.is_ancestor_of(b):return rt.owns_ready_floor(b,hit.position)
 # The exact pad belongs to the live complete independent provider in
 # this one assembled Main, not an atlas pin or a generic group.
 return get_parent().level.is_ancestor_of(b)

func _registered_floor_ready(body:CharacterBody3D,target:Vector3)->bool:
 var space:=body.get_world_3d().direct_space_state
 var probe=load("res://scripts/upper_route_checkpoints.gd")
 var hit:Dictionary=probe._floor_at(space,target-Vector3.UP,1.)
 if not _floor_owner(hit) or hit.normal.y<.81 or absf(target.y-hit.position.y-1.)>.035 or not probe._standing_clear(space,hit.position):return false
 for edge:Vector2 in probe.EDGE_SAMPLES:
  var foot:Dictionary=probe._floor_at(space,hit.position+Vector3(edge.x,0,edge.y),.25)
  if not _floor_owner(foot) or foot.normal.y<.81 or absf(foot.position.y-hit.position.y)>.24:return false
 return probe._full_body_lands(space,target)

func _physics_process(dt:float)->void:
 if not admitted:return
 ticks+=dt
 if ticks<.15:return
 ticks=0.
 var points:Array=[]
 var cameras:Array=[]
 for p in get_tree().get_nodes_in_group("pet"):
  if not p is CharacterBody3D or ("roster_dormant" in p and p.roster_dormant) or ("puppet" in p and p.puppet):continue
  points.append(p.global_position)
  for t in [1.,2.,4.]:points.append(p.global_position+p.velocity*t)
 var main=get_parent()
 for seat in main.players:
  if is_instance_valid(seat.pet):
   points.append(seat.pet.global_position)
   for t in [1.,2.,4.]:points.append(seat.pet.global_position+seat.pet.velocity*t)
  if is_instance_valid(seat.cam):cameras.append(seat.cam.global_position)
 for rt in runtimes:rt.request_points(points,cameras)

func diagnostic()->Dictionary:
 return {"checks":checks,"waits":waits,"lower_seen":lower_seen,"high_seen":high_seen,"actor_count":actor_ids.size(),"cached_motion":cached_motion}
