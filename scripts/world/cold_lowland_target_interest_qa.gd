extends RefCounted
## Debug source-only locality. Old source hidden-home envelope remains the
## original visual screen, but a distant destination no longer requests
## unrelated full original physical owners. Every real player/camera is
## considered, never arbitrary ambient NPC motion.
const HOME=preload("res://scripts/world/home_lowland_interest.gd")
const WOOD=preload("res://scripts/world/stump_wood.gd")
const BOG=preload("res://scripts/world/bog_land.gd")
const DEADLINES=preload("res://scripts/world/native_lowland_travel_deadlines.gd")
const GUARD_MARGIN=1.0
const LEADS={"jade":105.,"bog":65.}
const NEAR_BODY=GUARD_MARGIN
const NEAR_CAMERA=5.
static func inside_owner(box:AABB,at:Vector3,margin:=0.)->bool:
 return at.is_finite() and box.grow(margin).has_point(at)
static func approach(who:String,box:AABB,at:Vector3,velocity:=Vector3.ZERO,camera:=false,prefetch_only:=false)->bool:
 if not at.is_finite() or HOME.inside(at) or at.y<box.position.y-12. or at.y>box.end.y+20.:return false
 var rect:=Rect2(Vector2(box.position.x,box.position.z),Vector2(box.size.x,box.size.z))
 var q:=Vector2(at.x,at.z);var close:=Vector2(clampf(q.x,rect.position.x,rect.end.x),clampf(q.y,rect.position.y,rect.end.y));var toward:=close-q
 var dist:=toward.length()
 if dist<=(NEAR_CAMERA if camera else NEAR_BODY):return true
 if camera:return false
 # The actual authored StumpWood track has exactly one ground exit, into Bog.
 # A facing vector toward Jade's AABB is not a valid route through its cliffs.
 # Keep direct overlap/sweep and elevated travel guards untouched.
 if who=="jade" and WOOD.BOX.has_point(q) and q.x<=WOOD.TRACK[-1].x and at.y<=WOOD.FLOOR+5.0 and WOOD._to_line(q,WOOD.TRACK).x<=5.0:return false
 var v:=Vector2(velocity.x,velocity.z)
 var interested:=dist<=float(LEADS.get(who,0.)) and v.length()>.15 and v.normalized().dot(toward.normalized())>.15
 if not interested:return false
 # Bog has authored routes to Jade. Heading east briefly from its hidden
 # entrance is useful for reading assets, not enough to build the next town.
 # A nearer cross-country approach and all actual arrival guards stay live.
 if who=="jade" and not prefetch_only and BOG.BOX.has_point(q) and at.y<=BOG.FLOOR+6.0 and dist>18.0:
  return DEADLINES.owner_due("jade",minf(DEADLINES.path_eta(q,v,BOG.LANE,false,4.5),DEADLINES.path_eta(q,v,BOG.EAST,false,4.5)))
 return true

# The far silhouettes have an earlier deadline than physical activation.
# The first crack bend is deliberately more conservative than the last exit.
static func reveal_due(who:String,at:Vector3,velocity:Vector3)->bool:
 if not at.is_finite() or at.y>WOOD.FLOOR+5.0:return false
 var q:=Vector2(at.x,at.z);var v:=Vector2(velocity.x,velocity.z)
 if not WOOD.BOX.has_point(q):return false
 var reveal_route:Array=WOOD.TRACK.slice(0,WOOD.CRACK+1)
 var eta:=DEADLINES.path_eta(q,v,reveal_route,true)
 if DEADLINES.visibility_due(who,eta):return true
 # A save or a very fast player already inside the crack still needs the
 # visual shell immediately, independent of its physical owner's schedule.
 var track:=WOOD._to_line(q,WOOD.TRACK)
 return track.x<=5.0 and track.y>=float(WOOD.CRACK)/(WOOD.TRACK.size()-1) and is_finite(DEADLINES.path_eta(q,v,WOOD.TRACK,true))

static func controlled(host:Node,actor:CharacterBody3D)->bool:
 if not is_instance_valid(host) or not is_instance_valid(actor) or not host._actor_verified(actor):return false
 var main=host.get_parent()
 return host._seat_for_actor(actor)>0 or actor in [main.stiffles,main.larry]

# Directional prefetch is requested by genuine controlled intent or active
# movement abilities, not a stopped player settling/sliding slightly.
static func intent_velocity(pet:CharacterBody3D)->Vector3:
 if not is_instance_valid(pet) or not pet.controlled:return Vector3.ZERO
 var intent:Vector3=pet.puzzle_move_intent
 if intent.length_squared()>.015:
  var v:Vector3=pet.velocity
  return v if Vector2(v.x,v.z).length()>.15 else intent
 if pet.charging>0. or pet.glide>0. or pet.butt>0. or pet.scooting or pet.walter_flight>0.:return pet.velocity
 return Vector3.ZERO

# Actual assigned local/remote seats own movement admission. A canonical
# unowned solo companion's autonomous parking/recovery is not independent
# region interest. Deny its unready physical sweep; only request if its
# actual leader also needs the owner, or the buddy is already physically
# inside and must safely recover. Never grant motion here.
static func request_for_owner(host:Node,actor:CharacterBody3D,box:AABB,who:String)->bool:
 if not controlled(host,actor):return false
 if host._seat_for_actor(actor)>0:return true
 if inside_owner(box,actor.global_position):return true
 var leader=actor.friend
 if is_instance_valid(leader) and host._actor_verified(leader) and host._seat_for_actor(leader)>0:
  return approach(who,box,leader.global_position,intent_velocity(leader))
 return false

# Generic exact native regional proxy shape: use actual assigned authority,
# and only permit autonomous companion acquisition for existing overlap or
# when its genuine leader is physically approaching this same shape.
static func request_for_shape(host:Node,actor:CharacterBody3D,box:AABB,lead:float)->bool:
 if not controlled(host,actor):return false
 if host._seat_for_actor(actor)>0 or box.has_point(actor.global_position):return true
 var leader=actor.friend
 if not is_instance_valid(leader) or not host._actor_verified(leader) or host._seat_for_actor(leader)<=0:return false
 var p:Vector3=leader.global_position
 var q:=Vector3(clampf(p.x,box.position.x,box.end.x),clampf(p.y,box.position.y,box.end.y),clampf(p.z,box.position.z,box.end.z))
 var delta:=q-p;var v:=intent_velocity(leader)
 return delta.length()<=GUARD_MARGIN or (delta.length()<=lead and v.length()>.15 and v.normalized().dot(delta.normalized())>.15)
