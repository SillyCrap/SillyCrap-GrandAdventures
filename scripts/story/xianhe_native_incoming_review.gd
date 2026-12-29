extends "res://scripts/story/xianhe_native_hover_contact_review.gd"
## A strictly detached continuation of the original weighted hovering actor.
## Physical vulnerable anatomy is sampled from the native source skin; this
## is not an actual Bridge, a flying locomotion actor or a live capture.
const DEVICE="res://assets/models/dimension_capture/device/equipped/jade_chrono_talisman_equipped.gltf"
const DEVICE_REACH=2.30
const RECEIVER_RADIUS=.085
var receivers:Array[Dictionary]=[]
var achieved_contacts=0
var remaining_contacts=2
var last_player_epoch=-1
var last_player_kind=""
var last_receiver=""
var last_receiver_point=Vector3.INF
var foreign_contact_rejections=0
var yielded=false
var complete_review=false
var response_markers:Array[String]=[]
var device_visual:Node3D
var device_wallet:Node
var seal_seen=false
var device_cancellations=0

const CANONICAL_XIANHE_ID="shadow_wing_crane_xianhe"
const DETACHED_BRIDGE_ACTOR="res://scripts/story/xianhe_native_bridge_flight_review.gd"
var _sealed_xianhe_receipt:RefCounted
var _sealed_xianhe_generation=-1
var _sealed_xianhe_wallet:Node

func setup_incoming_review(owner_scope:Node,ground:StaticBody3D,p:Pet,slot:int,token:RefCounted,verify:Callable,goal:=2)->bool:
 if goal<2 or goal>6 or not setup_review(owner_scope,ground,p,slot,token,verify):return false
 remaining_contacts=goal
 if not _valid_response_contract() or not _prepare_receivers():abort_review();return false
 add_to_group("xianhe_native_incoming_review_body_check")
 return true

func _valid_response_contract()->bool:
 var expected={"recoil":["impact_recoil","recover"],"yield":["bow_begin","bow_settled","yielded"],"stabilize":["connection","breath_peak","review_seal","review_finish"]}
 for role in expected:
  var row:Dictionary=roles.get(role,{})
  if not row.has("clip") or not row.has("duration") or not row.has("markers") or not anim.has_animation(row.clip):return false
  var clip=anim.get_animation(row.clip)
  if absf(clip.length-float(row.duration))>.0001 or row.markers.size()!=expected[role].size():return false
  var prior=-1.
  for i in row.markers.size():
   var m=row.markers[i];var t=float(m[1])
   if m[0]!=expected[role][i] or not is_finite(t) or t<=prior or t>clip.length+.0001:return false
   var keyed=false
   for tr in clip.get_track_count():
    if clip.track_get_type(tr)!=Animation.TYPE_ROTATION_3D or clip.track_get_key_count(tr)<3:continue
    for k in clip.track_get_key_count(tr):
     if absf(clip.track_get_key_time(tr,k)-t)<.0001:keyed=true;break
    if keyed:break
   if not keyed:return false
   prior=t
 return true

func _prepare_receivers()->bool:
 # Only physical source legs, lowered talons and actual torso are targets.
 # Each narrow sphere is centered on a real weighted vertex, not a radial
 # damage receiver. Dense source bins allow low and high genuine attacks.
 _torso.disabled=true
 for side in ["L","R"]:
  for label in ["talons","shin","thigh"]:
   var key=label+"."+side
   var ids=_cohort([key],.45)
   if ids.size()<40:return false
   var bins=_bin(ids,.135,false)
   if bins.size()<2:return false
   _add_receivers(key,bins)
 var chest=_cohort(["chest","pelvis"],.55)
 _add_receivers("torso",_bin(chest,.17,false))
 _refresh_receivers()
 return receivers.size()>=12

func _add_receivers(label:String,ids:PackedInt32Array)->void:
 for id in ids:
  var node=CollisionShape3D.new();var s=SphereShape3D.new();s.radius=RECEIVER_RADIUS
  node.name="NativeReceiver_%s_%d"%[label.replace(".","_"),id];node.shape=s;add_child(node)
  receivers.append({"vertex":id,"label":label,"shape":node})

func _refresh_receivers()->void:
 var ids=PackedInt32Array()
 for row in receivers:ids.append(row.vertex)
 var points=_weighted_points(ids)
 for i in points.size():receivers[i].shape.global_position=points[i]

func _receiver_for_index(index:int)->Dictionary:
 var id=shape_find_owner(index)
 var shape=shape_owner_get_owner(id)
 for row in receivers:
  if row.shape==shape:return row
 return {}

func _player_slide_receiver(p:Pet)->Dictionary:
 for i in p.get_slide_collision_count():
  var hit=p.get_slide_collision(i)
  for k in hit.get_collision_count():
   if hit.get_collider(k)==self:
    var collider_shape=hit.get_collider_shape(k)
    for receiver in receivers:
     if receiver.shape==collider_shape:return receiver
 return {}

func _query_receiver(q:PhysicsShapeQueryParameters3D)->Dictionary:
 if q==null or not q.shape is SphereShape3D or not q.transform.origin.is_finite() or q.shape.radius<=0. or q.shape.radius>.48:return {}
 for hit in get_world_3d().direct_space_state.intersect_shape(q,64):
  if hit.collider==self:
   var row=_receiver_for_index(hit.shape)
   if not row.is_empty():return row
 return {}

func _actual_sweep_receiver(p:Pet)->Dictionary:
 if p.snow_ram_kind=="roster":
  var mv=p.moves
  if not mv.sweep_live or mv.evading or mv.clip.is_empty() or not mv.allowed(p) or not mv.contacts.has(get_rid()) or not (mv._query is PhysicsShapeQueryParameters3D):return {}
  if not _line_block(p.global_position+Vector3.UP*.65,mv._query.transform.origin).is_empty():return {}
  return _query_receiver(mv._query)
 if p.snow_ram_kind=="bottle" and p.who=="casey" and is_instance_valid(p._casey_bottle) and p._casey_contacts.has(get_instance_id()):
  var k:float=p._casey_arc/p.CASEY_SWING_TIME
  if k<.17 or k>.76 or not p._casey_hit_shape is SphereShape3D:return {}
  var at:Vector3=p._casey_bottle.strike_point(k)
  if not _line_block(p.global_position+Vector3.UP*.65,at).is_empty():return {}
  var q=PhysicsShapeQueryParameters3D.new();q.shape=p._casey_hit_shape;q.transform=Transform3D(Basis.IDENTITY,at);q.exclude=[p.get_rid()]
  return _query_receiver(q)
 return {}

func get_hit(_dir:Vector3,_force:float,_from:Node=null)->void:pass

func can_body_check(p:Pet)->bool:
 return active and _authority(p,lease) and p.who=="super_slug" and not p.menu_input_blocked and not yielded and not complete_review and remaining_contacts>0 and motion in ["","beak","wing"] and p.global_position.distance_to(global_position)<4. and _line_block(p.global_position+Vector3.UP*.4,global_position+Vector3.UP*.4).is_empty()

func accept_player_ram(p:Node,facing:Vector3,force:float,epoch:int)->bool:
 if not active or not p is Pet or not _authority(p,lease):
  if active and p is Pet and p!=owner_pet and not _player_slide_receiver(p).is_empty():foreign_contact_rejections+=1
  return false
 if yielded or complete_review or remaining_contacts<=0 or motion not in ["","beak","wing"] or p.menu_input_blocked or epoch<=last_player_epoch or epoch<=0 or epoch!=p.snow_ram_epoch or not is_finite(force) or force<.89 or force>1.41 or not facing.is_finite():return false
 var deliberate=false
 match p.snow_ram_kind:
  "charge":deliberate=p.who=="stiffles" and p.charging>0.
  "butt":deliberate=p.who=="stiffles" and p.butt>0.
  "scoot":deliberate=p.who=="larry" and p.scooting
  "glide":deliberate=p.who=="larry" and p.glide>0.
  "slug_check":deliberate=p.who=="super_slug" and p.power_t<p._snow_slug_ram_until
 var swept=p.snow_ram_kind in ["roster","bottle"]
 var receiver=_actual_sweep_receiver(p) if swept else _player_slide_receiver(p) if deliberate else {}
 if receiver.is_empty():return false
 var point:Vector3=receiver.shape.global_position
 var delta=(point-p.global_position).slide(Vector3.UP)
 var limit:float=3.3 if p.snow_ram_kind=="bottle" else 2.65 if swept else 2.45
 if delta.length()>limit or delta.length()<.01 or facing.slide(Vector3.UP).normalized().dot(delta.normalized())<.20:return false
 if not _line_block(p.col.global_position,point).is_empty():return false
 last_player_epoch=epoch;last_player_kind=p.snow_ram_kind;last_receiver=receiver.label;last_receiver_point=point
 achieved_contacts+=1;remaining_contacts-=1
 _begin_response("yield" if remaining_contacts==0 else "recoil")
 return true

func begin_attack_review(role:String,p:Pet,token:RefCounted)->bool:
 return not yielded and not complete_review and remaining_contacts>0 and super.begin_attack_review(role,p,token)

func _begin_response(role:String)->void:
 generation+=1;motion=role;age=0.;marker_cursor=0;contact_open=false;used_contact=false;_previous.clear();response_markers.clear()
 for cue in _cues:cue.visible=false
 _pose(roles[role].clip,0.);_refresh_receivers()

func _device_owned(wallet:Node)->bool:
 return is_instance_valid(wallet) and not wallet.is_inside_tree() and wallet!=get_tree().root.get_node_or_null("Game") and wallet.get_script()!=null and wallet.get_script().resource_path=="res://scripts/game.gd" and wallet.marty_disturbance.row(owner_slot).stage>0 and wallet.marty_disturbance.row(owner_slot).has_talisman

func _head()->Vector3:return sk.to_global(sk.get_bone_global_pose(sk.find_bone("head")).origin)

## Detached source review never exempts inventory blocking. Exact live
## subclass may allow its one authenticated initial Inventory callback;
## all subsequent real stabilization frames use the default strict check.
func _allow_initial_inventory_device(_p:Pet,_wallet:Node)->bool:return false
func _device_reach(p:Pet,wallet:Node,initial_inventory:=false)->bool:
 return _authority(p,lease) and (not p.menu_input_blocked or (initial_inventory and _allow_initial_inventory_device(p,wallet))) and _device_owned(wallet) and _native_hover_clear() and p.col.global_position.distance_to(_head())<=DEVICE_REACH and _line_block(p.col.global_position,_head()).is_empty()

func use_talisman_review(p:Pet,token:RefCounted,wallet:Node,initial_inventory:=false)->bool:
 if not active or not yielded or complete_review or motion!="" or not _authority(p,token) or not _device_reach(p,wallet,initial_inventory):return false
 var pack=load(DEVICE) as PackedScene
 if pack==null:return false
 device_visual=pack.instantiate() as Node3D
 if device_visual==null or device_visual.find_children("*","MeshInstance3D",true,false).is_empty():
  if is_instance_valid(device_visual):device_visual.free()
  device_visual=null;return false
 device_visual.name="ActualOriginalXianheReviewTalisman";scope.add_child(device_visual)
 for b in device_visual.find_children("*","CollisionObject3D",true,false):b.collision_layer=0;b.collision_mask=0
 device_wallet=wallet;seal_seen=false;_begin_response("stabilize");_update_device();return true

func _update_device()->void:
 if is_instance_valid(device_visual):
  device_visual.global_position=owner_pet.col.global_position.lerp(_head(),.45)+Vector3.UP*.22
  device_visual.rotation.y=age*.8

func _clear_device()->void:
 if is_instance_valid(device_visual):device_visual.queue_free()
 device_visual=null;device_wallet=null;seal_seen=false

## A genuinely completed native source may issue only an exact sealed
## owner-generation token. Detached bridge source can bind only its own
## actual disposable Game; explicit live Main review cannot seal live Game.
func _receipt_scope_allowed(wallet:Node)->bool:
 return OS.is_debug_build() and get_script()!=null and get_script().resource_path==DETACHED_BRIDGE_ACTOR and get_tree().root.get_node_or_null("Main")==null and is_instance_valid(wallet) and not wallet.is_inside_tree() and wallet!=get_tree().root.get_node_or_null("Game") and _device_owned(wallet)

func _campaign_receipt_enabled()->bool:return false
func _commit_campaign_receipt()->bool:return false

func _clear_xianhe_receipt()->void:
 _sealed_xianhe_receipt=null;_sealed_xianhe_generation=-1;_sealed_xianhe_wallet=null

func sealed_xianhe_receipt_for_disposable_fixture(wallet:Node)->RefCounted:
 return _sealed_xianhe_receipt if OS.is_debug_build() and get_script()!=null and get_script().resource_path==DETACHED_BRIDGE_ACTOR and is_instance_valid(wallet) and not wallet.is_inside_tree() and wallet!=get_tree().root.get_node_or_null("Game") and _receipt_scope_allowed(wallet) and wallet==_sealed_xianhe_wallet else null

func is_xianhe_campaign_receipt_authorized(_p:Node,_token_lease:RefCounted)->bool:return false

func consume_verified_xianhe_receipt(p:Node,token_lease:RefCounted,token:RefCounted,wallet:Node)->String:
 if not active or not complete_review or not is_instance_valid(token) or token!=_sealed_xianhe_receipt or generation!=_sealed_xianhe_generation or wallet!=_sealed_xianhe_wallet or response_markers!=["connection","breath_peak","review_seal","review_finish"] or not _authority(p,token_lease) or not _device_reach(p,wallet) or not _receipt_scope_allowed(wallet):return ""
 _clear_xianhe_receipt()
 return CANONICAL_XIANHE_ID

func _finish_xianhe_native_marker(wallet:Node)->bool:
 if _campaign_receipt_enabled() and not _receipt_scope_allowed(wallet):return false
 if _receipt_scope_allowed(wallet):
  _sealed_xianhe_receipt=RefCounted.new();_sealed_xianhe_generation=generation;_sealed_xianhe_wallet=wallet
 if _campaign_receipt_enabled() and not _commit_campaign_receipt():
  _clear_xianhe_receipt();return false
 return true

func _cancel_device()->void:
 _clear_xianhe_receipt()
 device_cancellations+=1;generation+=1;motion="";age=0.;marker_cursor=0;_clear_device();_pose(roles.yield.clip,float(roles.yield.duration));_refresh_receivers()

func _physics_process(dt:float)->void:
 if not active:return
 if not _authority(owner_pet,lease):abort_review();return
 if motion not in ["recoil","yield","stabilize"]:
  var posing=motion!=""
  super._physics_process(dt)
  if active and posing and not receivers.is_empty():_refresh_receivers()
  return
 var role=motion;var row:Dictionary=roles[role]
 age=minf(age+dt,float(row.duration));_pose(row.clip,age);_refresh_receivers()
 if not _native_hover_clear():
  if role=="stabilize":_cancel_device()
  else:abort_review()
  return
 if role=="stabilize":
  if not _device_reach(owner_pet,device_wallet):_cancel_device();return
  _update_device()
 while marker_cursor<row.markers.size() and age+.00001>=float(row.markers[marker_cursor][1]):
  var marker:String=row.markers[marker_cursor][0];marker_cursor+=1;response_markers.append(marker)
  match role:
   "recoil":
    if marker=="recover":motion="";return
   "yield":
    if marker=="yielded":yielded=true;motion="";return
   "stabilize":
    if not _device_reach(owner_pet,device_wallet):_cancel_device();return
    if marker=="review_seal" and is_instance_valid(device_visual):seal_seen=true
    if marker=="review_finish":
     if not seal_seen:_cancel_device();return
     complete_review=true;motion=""
     if not _finish_xianhe_native_marker(device_wallet):
      complete_review=false;_cancel_device();return
     _clear_device();return

func abort_review()->void:
 _clear_xianhe_receipt();_clear_device()
 super.abort_review()
