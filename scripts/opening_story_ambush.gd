extends "res://scripts/snow_enemy_encounters.gd"
## Owner-approved one-off opening ambush. Reuses the actual existing enemy
## actor, local seat health, deliberate rams, pack scaling, and physical
## support/clearance functions. No random timing, no normal-region ledger.
## The opening chapter controller, not this producer, owns the sole
## Game.opening_chapter.observe(main, Game, dt) call.
const OPENING_ID := "opening_lowland_approach"
# Site must be a separately verified actual source terrain/route/props
# survey. Explicitly dormant until proven. The StumpHome BOX + its safety
# envelope and Bee-latis protection remain permanent, no story exception.
# Narrow western public road, shifted after real source storefront and
# closed Rampart collision exposed actual Bakery steps in the old lane.
# Native scoped source props/terrain pass; full live world must still certify.
const CANDIDATE_SITE := {"key":"jade_west_gate_street", "bounds":Rect2(-134.0,-59.2,17.8,4.8),"center":Vector2(-125.1,-56.8),"axis":Vector2(1.,-.015),"jitter":Vector2.ZERO,"base_y":-31.55,"surface":"jade_land"}
var story_token := 0
var surveyed := false
var site: Dictionary = {}
var current_ground: Node3D
var preflight_status := "unverified"

func configure(main_: Node3D) -> Node3D:
 main=main_
 high=main.level.high
 name="OpeningStoryAmbush"
 add_to_group("opening_story_ambush_director")
 zones[OPENING_ID]={"occupants":{},"pack":[],"health":{},"hit_after":{},"active":false,"max_players":0,
  "stretch":{},"last_stretch":"","selection_started":false,"selection_order":[],"pending_rearm":false}
 site=CANDIDATE_SITE.duplicate(true)
 if not site.is_empty():zones[OPENING_ID].stretch=site
 return self

func _story():
 return Game.get("opening_chapter")

func _site_try_ground_owner() -> Node3D:
 if site.is_empty() or not is_instance_valid(main):return null
 # Do not trust generic "land" or a roof/bridge. Terrain SET_IN assigns
 # the actual procedural Bog/Jade collision precedence at their seams.
 match String(site.get("surface","")):
  "lower_slopes":
   if is_instance_valid(main.level.terrain):return main.level.terrain.get_node_or_null("LowerSlopes/Ground")
  "jade_land":
   if is_instance_valid(main.level.valley) and is_instance_valid(main.level.valley.jade):
    return main.level.valley.jade.get_node_or_null("JadeLand/Ground")
  "bog_land":
   if is_instance_valid(main.level.valley) and is_instance_valid(main.level.valley.bog):
    return main.level.valley.bog.get_node_or_null("BogLand/Ground")
 return null

## Called only after the real game's entire level, props, checkpoints and
## town are assembled (and the physics server has synchronized). This is
## the fail-closed certificate used by the opening state before enrollment.
## No synthetic floor, early title viewport, or detached test producer may
## certify a live chapter. It never changes state or moves any player.
func preflight_actual_world() -> bool:
 surveyed=false
 if not is_instance_valid(main) or main.get_script()==null or main.get_script().resource_path!="res://scripts/main.gd" or main.get_node_or_null("OpeningStoryAmbush")!=self or not is_in_group("opening_story_ambush_director"):
  preflight_status="producer_not_attached";return false
 if not is_instance_valid(main.level) or not main.level is Node3D or not main.level.is_inside_tree() or not is_instance_valid(main.level.valley) or not is_instance_valid(main.level.valley.jade):
  preflight_status="world_not_ready";return false
 var jade:Node3D=main.level.valley.jade
 if not jade.is_inside_tree() or not is_instance_valid(jade.get("land")):
  preflight_status="jade_not_ready";return false
 var made:Dictionary=jade.get("made")
 for id in ["Walls","GateHouse","Bakery","FixAHoof","Bookstall","BootShop","Streets"]:
  if not is_instance_valid(made.get(id)) or not made[id].is_inside_tree():
   preflight_status="source_prop_missing:"+id;return false
 if not is_instance_valid(made.Streets.get_node_or_null("GateStreet")) or main.level.campfires.size()<2:
  preflight_status="actual_street_or_fires_missing";return false
 current_ground=_site_try_ground_owner()
 if not is_instance_valid(current_ground) or current_ground!=jade.land.get_node_or_null("Ground"):
  preflight_status="wrong_collision_owner";return false
 if not _stretch_supported(site):
  preflight_status="formation_or_approach_blocked";return false
 if not _escape_lanes_supported(site) or not _side_entries_supported(site) or not _end_entries_supported(site):
  preflight_status="street_egress_blocked";return false
 surveyed=true;preflight_status="verified_current_world"
 return true

func _escape_lanes_supported(data:Dictionary)->bool:
 var axis:Vector2=data.axis.normalized()
 var side:=axis.orthogonal()
 var a:=_axis_edge(data,-1.)
 var b:=_axis_edge(data,1.)
 var scan:=maxi(2,ceili(a.distance_to(b)/.65))
 var exclude:=_exclude_actors()
 # Both halves of the public trail remain supported and body-width clear.
 # Props and shop steps are actual physics obstacles, not atlas guesses.
 for off in [-1.75,1.75]:
  var previous_y:=INF
  for k in range(scan+1):
   var uv:Vector2=a.lerp(b,float(k)/scan)+side*float(off)
   var hit:=_surface_near(Vector3(uv.x,0.,uv.y))
   if hit.is_empty() or not _away_from_checkpoint(hit.position) or not _empty(hit.position,true,exclude):return false
   if is_finite(previous_y) and absf(previous_y-hit.position.y)>.48:return false
   previous_y=hit.position.y
 return true

func _side_entries_supported(data:Dictionary)->bool:
 var axis:Vector2=data.axis.normalized()
 var side:=axis.orthogonal()
 var center:Vector2=data.center
 for off in [-2.05,2.05]:
  for along in [-4.,0.,4.]:
   var uv:Vector2=center+side*float(off)+axis*float(along)
   var hit:=_surface_near(Vector3(uv.x,0.,uv.y))
   # An actual inaccessible doorway edge cannot produce a legal P1 entry.
   if hit.is_empty() or not _empty(hit.position,false,_exclude_actors()):continue
   var found:=false
   for anchor in _ordered_fixed_anchors(data,uv):
    if _formation(data,hit.position+Vector3.UP*.025,anchor,0.,true).size()==3:
     found=true;break
   if not found:return false
 return true

## The actual player may enter on either half of the paved street,
## not just the nominal centerline. An unobstructed offset must have a
## full supported formation; an actual obstructed doorstep isn't an entry.
func _end_entries_supported(data:Dictionary)->bool:
 var axis:Vector2=data.axis.normalized()
 var side:=axis.orthogonal()
 for sign_ in [-1.,1.]:
  var edge:=_axis_edge(data,float(sign_))
  var valid:=0
  for off in [-1.35,-.7,0.,.7,1.35]:
   var uv:Vector2=edge+side*float(off)
   var hit:=_surface_near(Vector3(uv.x,0.,uv.y))
   if hit.is_empty() or not _empty(hit.position,false,_exclude_actors()):continue
   var found:=false
   for anchor in _ordered_fixed_anchors(data,uv):
    if _formation(data,hit.position+Vector3.UP*.025,anchor,0.,true).size()==3:
     found=true;break
   if not found:return false
   valid+=1
  if valid<2:return false
 return true

func _away_from_checkpoint(at: Vector3) -> bool:
 # Towns may be attacked during this one scripted event only. Normal
 # director still excludes all atlas town catchments. All real fires retain
 # exactly the same 23m protected radius.
 for fire in main.level.campfires:
  if is_instance_valid(fire) and fire.global_position.distance_to(at)<CHECKPOINT_BUFFER:return false
 return true

func _ground(at: Vector3, max_rise := 2.0, walkable := true) -> Dictionary:
 if not is_instance_valid(current_ground):return {}
 var q:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*max_rise,at-Vector3.UP*max_rise,1,_exclude_actors())
 var hit:=get_world_3d().direct_space_state.intersect_ray(q)
 if hit.is_empty() or hit.collider!=current_ground:return {}
 if walkable and hit.normal.y<.84:return {}
 return hit

func _surface_near(at: Vector3) -> Dictionary:
 var p:=at
 # Authored site elevation is only a ray origin; approved current actual
 # ground collider and ray normal determine the spawn, not a nominal y.
 p.y=float(site.get("base_y",at.y))
 return _ground(p,4.5)

func _physically_present(p: Node3D,id: String,was_inside: bool) -> bool:
 if not is_instance_valid(p) or p.roster_dormant or p.puppet:return false
 if site.is_empty():return false
 var box:Rect2=site.bounds
 if was_inside:box=box.grow(EXIT_MARGIN)
 var at:=p.global_position
 if not box.has_point(Vector2(at.x,at.z)):
  if not zones[id].active or not _combat_point_safe(id,at):return false
  var actual:=_ground(at,30. if was_inside else 4.,false)
  if actual.is_empty():return false
  var h:=at.y-float(actual.position.y)
  return h>=-5. and h<=28. if was_inside else absf(h)<=3.5
 if not _away_from_checkpoint(at):return false
 for banned in SAFE_EXCLUSIONS:
  if banned.has_point(Vector2(at.x,at.z)):return false
 if was_inside:
  # Menus, hits, ragdolls and genuine jumps do not heal the shared attempt.
  var support:=_ground(at,30.,false)
  if support.is_empty():return absf(at.y-float(site.base_y))<28.
  var dy:=at.y-float(support.position.y)
  return dy>=-5. and dy<=28.
 var hit:=_ground(at,4.5,false)
 return not hit.is_empty() and absf(at.y-float(hit.position.y))<=3.5

func _physics_process(dt: float) -> void:
 if not is_instance_valid(main) or not zones.has(OPENING_ID):return
 var chapter=_story()
 var group:Dictionary=zones[OPENING_ID]
 if not _playing() or chapter==null or chapter.stage()!="initial_ambush":
  if group.active:_reset_attempt(OPENING_ID)
  group.occupants.clear();previous.clear()
  ENEMY.prefetch_for(self,false)
  return
 clock+=dt
 # Inactive without the live preflight. Never choose a random
 # replacement or silently create invisible combat in the home sanctuary.
 if site.is_empty() or not surveyed or not is_instance_valid(current_ground):
  ENEMY.prefetch_for(self,false)
  return
 var warm_near:=false
 for seat in main.players:
  if seat.leaving or not is_instance_valid(seat.pet) or (seat.remote and (not is_instance_valid(main.net) or not main.net.has_method("quest_remote_owner") or not main.net.quest_remote_owner(seat.slot,seat.pet))):continue
  var at:Vector3=seat.pet.global_position
  if site.bounds.grow(65.).has_point(Vector2(at.x,at.z)) and absf(at.y-float(site.base_y))<55.:warm_near=true
 ENEMY.prefetch_for(self,warm_near)
 # Preflight was qualified before title enrollment; actual pack positions
 # are still independently revalidated against current props/folk/players.
 var occupants:={}
 for seat in main.players:
  if seat.leaving or not is_instance_valid(seat.pet) or (seat.remote and (not is_instance_valid(main.net) or not main.net.has_method("quest_remote_owner") or not main.net.quest_remote_owner(seat.slot,seat.pet))):continue
  var p:Node3D=seat.pet
  if _physically_present(p,OPENING_ID,group.occupants.has(seat.slot)):occupants[seat.slot]=p
 var before:Dictionary=group.occupants
 group.occupants=occupants
 for slot in group.health.keys():
  if not occupants.has(slot):
   _clear_slot_injury_feedback(OPENING_ID,slot,before.get(slot))
   group.health.erase(slot);group.hit_after.erase(slot)
 if occupants.is_empty():
  if group.active:_reset_attempt(OPENING_ID)
  return
 if group.active:
  var cinema=main.get_node_or_null("OpeningCinematics")
  if is_instance_valid(cinema) and cinema.beat=="precombat":return
  _scale_pack(OPENING_ID)
  for slot in occupants:
   if not group.health.has(slot):group.health[slot]=3
  return
 # The authority proves P1's continuous genuine grounded boundary entry;
 # joining, teleports, checkpoint loads, legacy saves and guests don't arm.
 if chapter.can_start_ambush(main,Game) and occupants.has(1):
  _spawn_opening(occupants[1],chapter)

func _spawn_opening(player: Node3D,chapter) -> bool:
 var group:Dictionary=zones[OPENING_ID]
 if group.active or _seat(player)!=1 or not is_local_player(player) or not chapter.can_start_ambush(main,Game):return false
 var entrant:=Vector2(player.global_position.x,player.global_position.z)
 var picked:Array[Vector3]=[];var bystanders:Array[Vector3]=[];var near_bounds:Rect2=site.bounds.grow(3.)
 for folk in get_tree().get_nodes_in_group("folk"):
  if folk is Node3D and is_instance_valid(folk) and folk.is_visible_in_tree():
   var at:Vector3=folk.global_position
   if near_bounds.has_point(Vector2(at.x,at.z)):bystanders.append(at)
 # Intentional authored formation. No independent random-region selection.
 for center in _ordered_fixed_anchors(site,entrant):
  picked=_formation(site,player.global_position,center,0.,false,bystanders)
  if picked.size()==3:break
 if picked.size()!=3:return false
 group.max_players=_roster_count();group.active=true
 for slot in group.occupants:group.health[slot]=3
 for i in 3:
  var enemy:=ENEMY.new().build(self,OPENING_ID,picked[i],i==2,group.max_players,true)
  add_child(enemy,true);group.pack.append(enemy)
 # All actual valid actors are in the world and correctly grouped/grounded
 # before the state owner can consume the authentic entry token.
 story_token=chapter.begin_ambush(main,Game,self,group.pack)
 if story_token<=0:
  _reset_attempt(OPENING_ID)
  return false
 var cinematic=main.get_node_or_null("OpeningCinematics")
 if is_instance_valid(cinematic) and cinematic.has_method("begin_precombat"):
  cinematic.begin_precombat(self,group.pack,story_token)
 return true

func _reset_attempt(id: String) -> void:
 var chapter=_story()
 if chapter!=null and story_token>0:chapter.abort(main,story_token)
 story_token=0
 super._reset_attempt(id)

func actor_defeated(actor: Node3D) -> void:
 var id:String=actor.zone_id
 if id!=OPENING_ID or not zones.has(id) or not zones[id].active or not actor in zones[id].pack:return
 for member in zones[id].pack:
  if not is_instance_valid(member) or member.life>0 or member.hits_taken<member.maximum_life:return
 var chapter=_story()
 if chapter==null or not chapter.complete_ambush(main,Game,self,story_token):
  _reset_attempt(id)
  return
 story_token=0;zones[id].active=false;_clear_group_injury_feedback(id);zones[id].health.clear();zones[id].hit_after.clear()
 for member in zones[id].pack:member.retire_after_defeat=true
 zones[id].pack=[]
