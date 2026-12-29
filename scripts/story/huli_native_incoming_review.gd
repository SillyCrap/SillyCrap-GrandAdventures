extends "res://scripts/story/huli_native_phantom_contact_review.gd"
## A strictly detached continuation of the original weighted stationary supernatural fox actor.
## Physical vulnerable anatomy is sampled from the native source skin; this
## is not an actual Monk Forest site, locomotion actor or a live capture.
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
var incoming_setup_failure=""

func setup_incoming_review(owner_scope:Node,ground:StaticBody3D,p:Pet,slot:int,token:RefCounted,verify:Callable,goal:=2)->bool:
 if goal<2 or goal>6 or not setup_review(owner_scope,ground,p,slot,token,verify):return false
 remaining_contacts=goal
 if not _valid_response_contract():incoming_setup_failure="original keyed response contract";abort_review();return false
 if not _prepare_receivers():abort_review();return false
 add_to_group("huli_native_incoming_review_body_check")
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
 # Only actual source-weighted fox paw/fore-hind lower limbs,
 # torso and original plume anatomy. The silhouette stays untouched.
 _torso.disabled=true
 for leg in ["fore.L","fore.R","hind.L","hind.R"]:
  # Source fore.R paw alone has no vertices above .40 weight: the
  # sculpted fore-right paw/claw is genuinely a blended anatomical area.
  # Use the already-proven combined source paw/claw weighting, not a
  # fictitious separate bone sphere or a reduced weight threshold.
  var paw_ids=_cohort([leg+"_paw",leg+"_claws"],.45)
  var lower_ids=_cohort([leg+"_lower"],.45)
  for key in [leg+"_paw_claw",leg+"_lower"]:
   var ids=paw_ids if key.ends_with("paw_claw") else lower_ids
   print("HULI INCOMING ACTUAL SOURCE COHORT ",key," ",ids.size())
   if ids.size()<40:incoming_setup_failure="actual source cohort "+key;return false
   var bins=_bin(ids,.13,false)
   if bins.size()<2:incoming_setup_failure="actual source bins "+key;return false
   _add_receivers(key,bins)
 var chest=_cohort(["chest","pelvis"],.55)
 _add_receivers("torso",_bin(chest,.17,false))
 for stem in ["tail_outer_high","tail_inner_high","tail_right_high","tail_right_low","tail_sweeping_low"]:
  var ids=_cohort([stem+"_02",stem+"_03",stem+"_04"],.45)
  if ids.size()<150:incoming_setup_failure="actual source plume "+stem;return false
  _add_receivers(stem,_bin(ids,.18,false))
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
 return active and _authority(p,lease) and p.who=="super_slug" and not p.menu_input_blocked and not yielded and not complete_review and remaining_contacts>0 and motion in ["","bite","sweep"] and p.global_position.distance_to(global_position)<4. and _line_block(p.global_position+Vector3.UP*.4,global_position+Vector3.UP*.4).is_empty()

func accept_player_ram(p:Node,facing:Vector3,force:float,epoch:int)->bool:
 if not active or not p is Pet or not _authority(p,lease):
  if active and p is Pet and p!=owner_pet and not _player_slide_receiver(p).is_empty():foreign_contact_rejections+=1
  return false
 if yielded or complete_review or remaining_contacts<=0 or motion not in ["","bite","sweep"] or p.menu_input_blocked or epoch<=last_player_epoch or epoch<=0 or epoch!=p.snow_ram_epoch or not is_finite(force) or force<.89 or force>1.41 or not facing.is_finite():return false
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

func _device_reach(p:Pet,wallet:Node)->bool:
 return _authority(p,lease) and not p.menu_input_blocked and _device_owned(wallet) and _native_hover_clear() and p.col.global_position.distance_to(_head())<=DEVICE_REACH and _line_block(p.col.global_position,_head()).is_empty()

func use_talisman_review(p:Pet,token:RefCounted,wallet:Node)->bool:
 if not active or not yielded or complete_review or motion!="" or not _authority(p,token) or not _device_reach(p,wallet):return false
 var pack=load(DEVICE) as PackedScene
 if pack==null:return false
 device_visual=pack.instantiate() as Node3D
 if device_visual==null or device_visual.find_children("*","MeshInstance3D",true,false).is_empty():
  if is_instance_valid(device_visual):device_visual.free()
  device_visual=null;return false
 device_visual.name="ActualOriginalHuliReviewTalisman";scope.add_child(device_visual)
 for b in device_visual.find_children("*","CollisionObject3D",true,false):b.collision_layer=0;b.collision_mask=0
 device_wallet=wallet;seal_seen=false;_begin_response("stabilize");_update_device();return true

func _update_device()->void:
 if is_instance_valid(device_visual):
  device_visual.global_position=owner_pet.col.global_position.lerp(_head(),.45)+Vector3.UP*.22
  device_visual.rotation.y=age*.8

func _clear_device()->void:
 if is_instance_valid(device_visual):device_visual.queue_free()
 device_visual=null;device_wallet=null;seal_seen=false

func _cancel_device()->void:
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
     # No receipt token exists in this detached review, even at last marker.
     complete_review=true;motion="";_clear_device();return

func abort_review()->void:
 _clear_device()
 super.abort_review()
