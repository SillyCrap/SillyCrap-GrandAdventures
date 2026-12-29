extends "res://scripts/story/xianhe_native_incoming_review.gd"
## Original crane's actual source wingbeat transported along a certified
## Curved owner-confirmed stone deck. Detached original native review;
## no campaign or capture receipt.
const WINGBEAT="Xianhe — Suspended Wingbeat"
const FLIGHT_SPEED=2.7
const FLIGHT_TELL=.32
const FLIGHT_RISE=.55
const MAX_STEP=.075
var bridge_scene:Node3D
var flight_bounds:AABB
var flight_sample_count=0
var flight_path:Array[Dictionary]=[]
var flight_start_z=0.
var flight_target_z=0.
var flight_start_yaw=0.
var flight_yaw=0.
var flight_duration=0.
var flight_steps=0
var actual_flight_completions=0
var actual_flight_rejections=0
var flight_distance=0.
var flight_max_step=0.
var flight_max_rise=0.
var flight_min_hover=INF
var flight_last=Vector3.INF
var descent_start=0.
var descent_target=0.
var descent_xz=Vector3.ZERO

func _review_ground_allowed(owner_scope:Node,ground:StaticBody3D)->bool:
 return is_instance_valid(bridge_scene) and bridge_scene.get_parent()==owner_scope and bridge_scene==owner_scope.get_node_or_null("ProvisionalXianheHighLakeCounterpartReview") and bridge_scene.get_script()!=null and bridge_scene.get_script().resource_path=="res://scripts/story/xianhe_bridge_counterpart_review.gd" and not bridge_scene.CAMPAIGN_MOUNT_READY and ground.name=="ContinuousStoneDeck" and bridge_scene.is_native_deck(ground)

func setup_bridge_flight_review(owner_scope:Node,site:Node3D,p:Pet,slot:int,token:RefCounted,verify:Callable,goal:=2)->bool:
 if not OS.is_debug_build() or get_tree().root.get_node_or_null("Main")!=null or not is_instance_valid(site):return false
 bridge_scene=site
 var excluded:Array[RID]=[p.get_rid()]
 var floor:Dictionary=bridge_scene.native_deck_floor(global_position,excluded)
 if floor.is_empty() or not floor.collider is StaticBody3D:return false
 global_position.y=floor.position.y
 if not setup_incoming_review(owner_scope,floor.collider,p,slot,token,verify,goal):return false
 if not anim.has_animation(WINGBEAT) or not _measure_flight_envelope():abort_review();return false
 bridge_scene.apply_review_layer(self)
 return true

func _measure_flight_envelope()->bool:
 # Dense original weighted source vertices (rest spatial bins), sampled
 # throughout the actual native periodic wingbeat. Bounding query keeps
 # conservative extra margin; exact weighted feet independently test
 # native floor every real transit frame. No source mesh substitution.
 var ids=PackedInt32Array();ids.resize(verts.size())
 for i in ids.size():ids[i]=i
 var representative=_bin(ids,.060,false)
 flight_sample_count=representative.size()
 if flight_sample_count<250:return false
 var bounds=AABB()
 var first=true
 var clip=anim.get_animation(WINGBEAT)
 for i in 13:
  _pose(WINGBEAT,float(i)/12.*clip.length)
  for p in _weighted_points(representative):
   var q=to_local(p)
   if first:bounds=AABB(q,Vector3.ZERO);first=false
   else:bounds=bounds.expand(q)
 if first:return false
 flight_bounds=bounds.grow(.12)
 _pose(READY,0.);_refresh_receivers()
 return flight_bounds.size.x>1.5 and flight_bounds.size.y>1.5 and flight_bounds.size.z>.8 and flight_bounds.size.length()<5.

func _source_z(at:Vector3)->float:return bridge_scene.to_local(at).z+bridge_scene.SOURCE_ORIGIN.z
func _flight_point(z:float,rise:float)->Vector3:return bridge_scene.to_global(bridge_scene.deck_at(z))+Vector3.UP*rise
func _flight_fit(at:Vector3,yaw:float)->bool:
 var ignored:Array[RID]=_floor_exclusions()
 var f:Dictionary=bridge_scene.native_deck_floor(at,ignored)
 if f.is_empty() or f.collider!=floor_body or at.y<f.position.y-.03 or at.y>f.position.y+FLIGHT_RISE+.12:return false
 var box=BoxShape3D.new();box.size=flight_bounds.size
 var q=PhysicsShapeQueryParameters3D.new();q.shape=box;q.collision_mask=1|8|owner_pet.collision_layer;q.exclude=[get_rid(),floor_body.get_rid()]
 var basis=Basis(Vector3.UP,yaw);q.transform=Transform3D(basis,at+basis*flight_bounds.get_center())
 return get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()

func _flight_pose(k:float)->Dictionary:
 var z=lerpf(flight_start_z,flight_target_z,k)
 var at=_flight_point(z,sin(PI*k)*FLIGHT_RISE)
 var yaw=lerp_angle(flight_start_yaw,flight_yaw,smoothstep(0.,.48,k))
 return {"at":at,"yaw":yaw}

func begin_bridge_flight(p:Pet,token:RefCounted,target_z:float)->bool:
 if not active or not _authority(p,token) or p.menu_input_blocked or yielded or complete_review or motion!="" or not is_finite(target_z) or target_z<-824. or target_z>-809.:return false
 flight_start_z=_source_z(global_position);flight_target_z=target_z
 if absf(target_z-flight_start_z)<2.5 or absf(target_z-flight_start_z)>14.:return false
 var ideal=_flight_point(flight_start_z,0.)
 if global_position.distance_to(ideal)>.12:return false
 flight_start_yaw=rotation.y
 var d=(_flight_point(target_z,0.)-ideal).slide(Vector3.UP).normalized()
 flight_yaw=atan2(d.x,d.z)
 flight_duration=absf(target_z-flight_start_z)/FLIGHT_SPEED
 flight_path.clear()
 var samples=ceili(absf(target_z-flight_start_z)/.18)
 for i in samples+1:
  var row=_flight_pose(float(i)/samples)
  if not _flight_fit(row.at,row.yaw):actual_flight_rejections+=1;flight_path.clear();return false
  flight_path.append(row)
 generation+=1;motion="flight";age=0.;flight_steps=0;flight_distance=0.;flight_max_step=0.;flight_max_rise=0.;flight_min_hover=INF;flight_last=global_position
 contact_open=false;used_contact=false;_previous.clear()
 _pose(WINGBEAT,0.);_refresh_receivers()
 return true

func _tick_flight(dt:float)->void:
 age+=dt
 var k=clampf((age-FLIGHT_TELL)/flight_duration,0.,1.)
 var row=_flight_pose(k);var at:Vector3=row.at
 if not _flight_fit(at,row.yaw):
  actual_flight_rejections+=1;_begin_descent();return
 var moved=global_position.distance_to(at)
 if moved>MAX_STEP+.0001:abort_review();return
 global_position=at;rotation.y=float(row.yaw)
 _pose(WINGBEAT,fposmod(age,anim.get_animation(WINGBEAT).length));_refresh_receivers()
 if not _native_hover_clear():abort_review();return
 for i in _cues.size():
  var side="left_wing" if i==0 else "right_wing"
  _cues[i].global_position=_center(native_surface(side));_cues[i].visible=true
 flight_steps+=1;flight_distance+=moved;flight_max_step=maxf(flight_max_step,moved);flight_max_rise=maxf(flight_max_rise,at.y-_flight_point(_source_z(at),0.).y);flight_min_hover=minf(flight_min_hover,last_hover_gap);flight_last=at
 if k>=1.:
  _pose(READY,0.);_refresh_receivers()
  for cue in _cues:cue.visible=false
  motion="";actual_flight_completions+=1

func _begin_descent()->void:
 # If the private route changes mid-transit, stop forward progress and
 # descend continuously on its current native deck; never teleport.
 var f:Dictionary=bridge_scene.native_deck_floor(global_position,_floor_exclusions())
 if f.is_empty() or f.collider!=floor_body:abort_review();return
 descent_start=global_position.y;descent_target=f.position.y;descent_xz=global_position;age=0.;motion="flight_descent"

func _tick_descent(dt:float)->void:
 age+=dt
 var at=descent_xz;at.y=move_toward(global_position.y,descent_target,dt*1.25)
 if not _flight_fit(at,rotation.y):abort_review();return
 global_position=at
 _pose(WINGBEAT,fposmod(age,anim.get_animation(WINGBEAT).length));_refresh_receivers()
 if not _native_hover_clear():abort_review();return
 if absf(at.y-descent_target)<.001:
  _pose(READY,0.);_refresh_receivers();motion=""
  for cue in _cues:cue.visible=false

func use_talisman_review(p:Pet,token:RefCounted,wallet:Node,initial_inventory:=false)->bool:
 var started=super.use_talisman_review(p,token,wallet,initial_inventory)
 if started and is_instance_valid(device_visual):bridge_scene.apply_review_layer(device_visual)
 return started

func _physics_process(dt:float)->void:
 if motion not in ["flight","flight_descent"]:super._physics_process(dt);return
 if not active or not _authority(owner_pet,lease):abort_review();return
 if owner_pet.menu_input_blocked:_begin_descent()
 if motion=="flight":_tick_flight(dt)
 elif motion=="flight_descent":_tick_descent(dt)
