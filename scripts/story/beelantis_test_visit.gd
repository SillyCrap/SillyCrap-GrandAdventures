extends Node
## Offline-only temporary visit to the live original city provider. The
## Queen's campaign seal never opens because of this lease.
const PATH:=preload("res://scripts/bee_latis_path.gd")
const SPAN:=preload("res://scripts/grand_bee_latis_arrival.gd")
const VIEW:=preload("res://scripts/bee_latis_view_access.gd")
const META:=&"dev_beelantis_visit"
var main:Node
var session:Node
var gate:Node3D
var city:Node3D
var seat
var actor:Pet
var slot:=0
var pending:=false
var return_at:=Vector3.INF
var return_facing:=Vector3.FORWARD
var landing:=Vector3.INF
var waited:=0.0

func active()->bool:return slot>0 and is_instance_valid(actor)
func owns(p:Node)->bool:
 return active() and p==actor and is_instance_valid(main) and main.player(slot)==seat and seat.pet==p and not seat.remote and not seat.leaving and session.available(main,slot)
func authorizes_gate(g:Node3D)->bool:
 return active() and owns(actor) and g==gate and session.get_parent()==main and session.bee_visit==self and main.get_node_or_null("DevelopmentSession")==session

func begin(owner:Node,dev:Node,who:int)->String:
 if active():return "Return from the current Bee-lantis visit first."
 main=owner;session=dev
 var pl=main.player(who)
 if not session.available(main,who) or pl==null or not is_instance_valid(pl.pet) or not pl.pet is Pet or not is_instance_valid(pl.cam):return "No available offline local player."
 var p:Pet=pl.pet
 if not p.can_return_to_checkpoint() or not p.is_on_floor() or Pet._on_ride_surface(p) or (p.rig and p.rig.ragdolling) or main.ferry_input_blocked(who):
  return "Stand on solid ground before visiting Bee-lantis."
 if main.get("in_cutscene")==true or main.dungeon_has_visit(who) or p.has_meta("dev_encounter_practice") or p.has_meta("niu_mirror_review") or p.has_meta("fengxi_mirror_review") or p.has_meta("xianhe_mirror_review"):
  return "Return from the current encounter first."
 if main.get_node("/root/Game").tarot_progression.active_encounter_card(who)>0:return "Finish your active Tarot encounter first."
 if not is_instance_valid(main.level):return "The actual Bee-lantis gate is not loaded yet."
 gate=main.level.find_child("GrandBeeLatisGate",true,false)
 if not is_instance_valid(gate) or not gate.has_method("prepare_test_city") or gate.global_position.distance_to(PATH.ORIGIN)>.1:return "The actual Bee-lantis gate is not available."
 if not _ground(p,p.global_position,main.level).is_finite():return "Your current adventure floor is not safe for a return."
 actor=p;seat=pl;slot=who;return_at=p.global_position;return_facing=p.facing
 p.set_meta(META,get_instance_id());p.set_meta("dev_encounter_practice",true)
 if not gate.prepare_test_city(self):
  _clear();return "The original Bee-lantis provider could not prepare."
 city=gate.road.get_node_or_null("GrandBeeLatis")
 if not is_instance_valid(city):
  _clear();return "The original Bee-lantis city failed to build."
 pending=true;waited=0.
 p.frozen=true;p.velocity=Vector3.ZERO
 return ""

# Actual original StaticBody support, full actor footprint, no query of
# arbitrary lower terrain. Native readiness is checked after menu closes.
func _ground(p:Pet,at:Vector3,owner:Node)->Vector3:
 if not at.is_finite() or not is_instance_valid(owner) or not is_instance_valid(p.col) or not p.col.shape is BoxShape3D:return Vector3.INF
 var space:=p.get_world_3d().direct_space_state
 var except:Array[RID]=[p.get_rid()]
 var half:Vector3=p.col.shape.size*.475
 var highest:=-INF
 for off:Vector3 in [Vector3.ZERO,Vector3(half.x,0,half.z),Vector3(half.x,0,-half.z),Vector3(-half.x,0,half.z),Vector3(-half.x,0,-half.z)]:
  var ray:=PhysicsRayQueryParameters3D.create(at+off+Vector3.UP*.8,at+off-Vector3.UP*.8,p.collision_mask,except)
  var hit:=space.intersect_ray(ray)
  if hit.is_empty() or not hit.collider is StaticBody3D or not owner.is_ancestor_of(hit.collider) or hit.normal.y<.72:return Vector3.INF
  highest=maxf(highest,float(hit.position.y))
 if absf(highest-at.y)>.6:return Vector3.INF
 var dest:=Vector3(at.x,highest+.065,at.z)
 var room:=PhysicsShapeQueryParameters3D.new()
 var full:BoxShape3D=p.col.shape.duplicate()
 full.size.y=maxf(full.size.y,p.box_h)
 room.shape=full;room.transform=Transform3D(p.col.global_basis,dest+Vector3.UP*full.size.y*.5)
 room.collision_mask=p.collision_mask;room.exclude=except
 if not space.intersect_shape(room,1).is_empty():return Vector3.INF
 return dest

func _notify(text:String)->void:
 if is_instance_valid(main) and main.has_method("_flash"):main._flash(text)

func _physics_process(dt:float)->void:
 if not active():return
 if not owns(actor) or not is_instance_valid(city):
  return_now();return
 if pending:
  waited+=dt
  # Allow native collider publication to synchronize; never rely on a mesh
  # or a synthetic plane for the arrival.
  if waited<.05:return
  var at:=city.to_global(Vector3(0.,0.,-3.3))
  var stream=main.get("world_stream_host")
  if is_instance_valid(stream) and not stream.sweep(at,at+Vector3.DOWN*.8,maxf(actor.col.shape.size.x,actor.col.shape.size.z)*.5,actor.body_h,actor):
   if waited<8.:return
  else:
   landing=_ground(actor,at,city)
   if landing.is_finite():
    pending=false;actor.frozen=false
    session._move(seat,landing,city.global_basis*Vector3.FORWARD,false)
    actor.reset_physics_interpolation();seat.cam.sync_bee_latis_view()
    _notify("Bee-lantis test visit — return from Cheat Codes.");return
  if waited>=8.:
   _notify("Bee-lantis floor was not ready. No movement made.")
   _clear()
  return
 # The original clouds manage their own recovery. If the visitor leaves the
 # city's authored zone entirely, return rather than leaking test travel.
 if not VIEW.player_inside(city,actor.global_position) or actor.death_active:
  return_now()

func return_now()->String:
 if not active():return "No active Bee-lantis test visit."
 if pending:_clear();return ""
 if not is_instance_valid(actor):_clear();return ""
 if is_instance_valid(main.level):main.level.ensure_home_lowland_arrival(return_at)
 var stream=main.get("world_stream_host")
 if is_instance_valid(stream) and not stream.sweep(return_at,return_at+Vector3.DOWN*.8,maxf(actor.col.shape.size.x,actor.col.shape.size.z)*.5,actor.body_h,actor):return "Adventure return floor is still preparing. Try again."
 var at:=_ground(actor,return_at,main.level)
 if not at.is_finite():return "Adventure return floor is not clear. Try again."
 if is_instance_valid(seat) and seat.pet==actor and is_instance_valid(seat.cam):
  session._move(seat,at,return_facing,false)
  actor.reset_physics_interpolation()
 else:
  actor.global_position=at;actor.velocity=Vector3.ZERO;actor.reset_physics_interpolation()
 _clear()
 if is_instance_valid(seat) and is_instance_valid(seat.cam):seat.cam.sync_bee_latis_view()
 return ""

func _clear()->void:
 var p:=actor
 if is_instance_valid(p):
  p.frozen=false
  if p.has_meta(META):p.remove_meta(META)
  if p.has_meta("dev_encounter_practice"):p.remove_meta("dev_encounter_practice")
  if p.has_meta(VIEW.CAME_IN):p.remove_meta(VIEW.CAME_IN)
  for visual in p.find_children("*","GeometryInstance3D",true,false):
   if visual.layers&1:visual.layers&=~VIEW.MASK
 slot=0;actor=null;pending=false;city=null
 if is_instance_valid(gate):gate.release_test_city(self)
 gate=null
