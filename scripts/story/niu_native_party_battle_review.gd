extends "res://scripts/story/niu_native_battle_review.gd"
## Independent actual original Niu Hu native shared combat review. The
## primary timeline/rig, physical authored paw stamp and real mapped
## native Pet contacts are the same original actor, not a generic room.
## No Main or network installation, live Game receipt or public gate.
const PARTY=preload("res://scripts/story/niu_party_contribution.gd")
var party_members:Dictionary={}
var party_health:Dictionary={}
var verify_party:Callable
var contribution:RefCounted
var qualified:Array=[]
var member_strikes:Dictionary={}
var member_contacts:Dictionary={}
var _native_contact_evidence:Dictionary={}
var _query_member:Pet
var _stabilizer:Pet
var _current_marker=""
var _party_ready=false

func setup_detached_party_review(main_:Node,primary:Pet,slot:int,lease_:RefCounted,authority:Callable,members:Callable,native_ground:StaticBody3D,goal:int,radius:float,push:float)->bool:
 if not OS.is_debug_build() or not is_instance_valid(main_) or main_.get_script()==null or main_.get_script().resource_path=="res://scripts/main.gd" or is_instance_valid(main_.get("net")) or not members.is_valid() or not bool(members.call(primary,slot,lease_)):return false
 verify_party=members;party_members[slot]=primary;party_health[slot]=3
 if not super.setup_review(main_,primary,slot,lease_,authority,native_ground,goal,radius,push):return false
 var manifest:Variant=JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
 if not manifest is Dictionary:return false
 var native=SEQUENCE.new()
 if not native.arm_native_party(primary,lease_,_authority,_member_authority,goal,model,manifest):return false
 sequence=native
 contribution=PARTY.new()
 if not contribution.setup(self,lease_,_member_authority,_consume_native_contact,_verify_final_marker):return false
 _party_ready=true
 if not sequence.enroll_party_member(primary,primary,slot,lease_) or not contribution.join(primary,slot,lease_):return false
 return true
func _slot(p:Node)->int:
 if not is_instance_valid(p):return 0
 for slot:int in party_members:
  if party_members[slot]==p:return slot
 return 0
func _member_authority(p:Node,slot:int,token:RefCounted)->bool:
 if not is_instance_valid(p) or not p is Pet or token!=lease or int(slot)<1 or int(slot)>5 or party_members.get(slot)!=p or not verify_party.is_valid() or not bool(verify_party.call(p,slot,token)):return false
 if not is_instance_valid(main) or get_tree().root.get_node_or_null("Main")!=main or main.guest or main.in_cutscene or is_instance_valid(main.get("net")):return false
 if not Game.marty_disturbance.row(slot).has_talisman or Game.marty_disturbance.has_stabilized_niu(slot):return false
 var pl=main.player(slot)
 if pl==null or pl.pet!=p or pl.remote or pl.leaving or Game.wallet_owner(p)!=slot or not p.controlled or p.puppet or p.fainted or p.death_active or p.roster_dormant or not p.can_return_to_checkpoint():return false
 return is_instance_valid(ground) and p.get_world_3d()==ground.get_world_3d() and p.global_position.distance_to(global_position)<80.
func _authority(p:Node,token:RefCounted)->bool:
 if p==owner_pet:return super._authority(p,token) and _member_authority(p,owner_slot,token)
 return _party_ready and _member_authority(p,_slot(p),token)
func add_actual_member(p:Pet,slot:int,token:RefCounted)->bool:
 if not _party_ready or not active or token!=lease or party_members.has(slot) or not verify_party.is_valid() or not bool(verify_party.call(p,slot,token)):return false
 party_members[slot]=p;party_health[slot]=3
 if not _member_authority(p,slot,token) or not sequence.enroll_party_member(owner_pet,p,slot,token) or not contribution.join(p,slot,token):party_members.erase(slot);party_health.erase(slot);return false
 return true
func remove_actual_member(p:Pet,slot:int,token:RefCounted)->bool:
 if token!=lease or party_members.get(slot)!=p or slot==owner_slot:return false
 sequence.remove_party_member(owner_pet,p,slot,token);contribution.leave(p,slot,token)
 if is_instance_valid(p):p.clear_injury_health(HEALTH_SOURCE)
 party_members.erase(slot);party_health.erase(slot);return true
func _line_clear(a:Vector3,b:Vector3)->bool:
 var p=_query_member if is_instance_valid(_query_member) else owner_pet
 if not is_instance_valid(p) or not is_instance_valid(ground):return false
 var q=PhysicsRayQueryParameters3D.create(a,b,1|8,[get_rid(),p.get_rid(),ground.get_rid()])
 return get_world_3d().direct_space_state.intersect_ray(q).is_empty()
func can_body_check(p:Pet)->bool:
 _query_member=p;var result=super.can_body_check(p);_query_member=null;return result
func _consume_native_contact(p:Node,slot:int,token:RefCounted,epoch:int,event_generation:int)->bool:
 if _native_contact_evidence!={"p":p,"slot":slot,"lease":token,"epoch":epoch,"generation":event_generation}:return false
 _native_contact_evidence.clear();return true
func accept_player_ram(p:Node,facing:Vector3,force:float,epoch:int)->bool:
 if not _party_ready or not active or not p is Pet or not _authority(p,lease) or p.menu_input_blocked or epoch!=p.snow_ram_epoch or epoch<=0 or not is_finite(force) or force<.89 or force>1.41 or not facing.is_finite():return false
 var deliberate=false
 match p.snow_ram_kind:
  "charge":deliberate=p.charging>0.
  "butt":deliberate=p.butt>0.
  "scoot":deliberate=p.scooting
  "glide":deliberate=p.glide>0.
  "slug_check":deliberate=p.who=="super_slug" and p.power_t<p._snow_slug_ram_until
 var swept=p.snow_ram_kind in ["roster","bottle"]
 _query_member=p
 var actual=_actual_sweep(p) if swept else deliberate and _real_slide(p)
 var delta=(global_position-p.global_position).slide(Vector3.UP)
 var clear=_line_clear(p.global_position+Vector3.UP*.65,global_position+Vector3.UP*.65)
 _query_member=null
 if not actual or not clear or delta.length()>(3.3 if p.snow_ram_kind=="bottle" else 2.65) or delta.length()<.01 or facing.slide(Vector3.UP).normalized().dot(delta.normalized())<.25:return false
 var slot=_slot(p)
 var token:int=sequence.accept_party_player_contact(owner_pet,p,slot,lease,epoch,true)
 if token<=0:return false
 _native_contact_evidence={"p":p,"slot":slot,"lease":lease,"epoch":epoch,"generation":token}
 if not contribution.record_native_contact(p,slot,lease,epoch,token):_native_contact_evidence.clear();abort_review();return false
 _actual_pet_contacts+=1;member_contacts[slot]=int(member_contacts.get(slot,0))+1
 if phase_step!=null:phase_step.cancel()
 _play("yield" if sequence.snapshot().phase==SEQUENCE.Phase.YIELDING else "recoil",token);return true
func _wave_contact(radius:float)->void:
 if not _party_ready or not _stamp_checked or not _authority(owner_pet,lease):return
 for slot:int in party_members.keys():
  var p=party_members[slot]
  if not is_instance_valid(p) or not _authority(p,lease) or p.menu_input_blocked:continue
  var q=PhysicsShapeQueryParameters3D.new();var shape=CylinderShape3D.new();shape.radius=radius;shape.height=.40;q.shape=shape;q.collision_mask=p.collision_layer;q.exclude=[get_rid(),ground.get_rid()]
  q.transform=Transform3D(Basis.IDENTITY,_stamp_at+Vector3.UP*.20)
  var found=false
  for row:Dictionary in get_world_3d().direct_space_state.intersect_shape(q,32):
   if row.collider==p:found=true;break
  _query_member=p;var clear=_line_clear(_stamp_at+Vector3.UP*.25,p.global_position+Vector3.UP*.25);_query_member=null
  if not found or not clear or not sequence.accept_party_beast_contact(owner_pet,p,slot,lease,generation,true):continue
  var direction=(p.global_position-_stamp_at).slide(Vector3.UP).normalized()
  if direction.length_squared()<.001:direction=Vector3.FORWARD
  var hp=int(party_health.get(slot,3))-1
  if hp<=0:
   if not p.die(direction*_push,true,"niu_mirror_review"):continue
   party_health[slot]=0;_physical_strikes+=1;member_strikes[slot]=int(member_strikes.get(slot,0))+1
   if p==owner_pet:player_health=0;abort_review();return
  else:
   party_health[slot]=hp;_physical_strikes+=1;member_strikes[slot]=int(member_strikes.get(slot,0))+1
   if p==owner_pet:player_health=hp
   p.set_injury_health(hp,HEALTH_SOURCE);p.gusted(direction,_push)
func _device_near()->bool:
 var p=_stabilizer if is_instance_valid(_stabilizer) else owner_pet
 if not _authority(p,lease) or not Game.marty_disturbance.row(_slot(p)).has_talisman:return false
 if p.global_position.distance_to(global_position)>2.75 or absf(p.global_position.y-global_position.y)>.6:return false
 _query_member=p;var clear=_line_clear(p.global_position+Vector3.UP*.7,global_position+Vector3.UP*.7);_query_member=null;return clear
func use_talisman_review(p:Pet)->bool:
 if not _party_ready or not active or not _authority(p,lease) or sequence.snapshot().phase!=SEQUENCE.Phase.YIELDED or not contribution.can_stabilize(p,_slot(p),lease):return false
 _stabilizer=p
 if not _device_near() or not _show_device():_stabilizer=null;return false
 _device.global_position=p.global_position+Vector3.UP*1.3
 var token:int=sequence.request_party_stabilize(owner_pet,p,_slot(p),lease,true,true)
 if token<=0:_clear_device();_stabilizer=null;return false
 _play("stabilize",token);return true
func _verify_final_marker(p:Node,slot:int,token:RefCounted,event_generation:int)->bool:
 return active and not campaign_authorized and token==lease and event_generation==generation and _current_marker=="seal_complete" and sequence.snapshot().complete_review and sequence.party_stabilizer()==p and sequence.party_stabilizer_slot()==slot and p==_stabilizer and _device_near()
func _make_niu_receipt()->void:
 # Explicit detached review never writes actual Game. The ledger holds
 # only opaque one-use qualification witnesses for native scope tests.
 if not _party_ready or not is_instance_valid(_stabilizer):return
 qualified=contribution.finish_native_marker(_stabilizer,_slot(_stabilizer),lease,generation)
func _marker(name:String)->void:
 _current_marker=name;super._marker(name);_current_marker=""
func _physics_process(dt:float)->void:
 super._physics_process(dt)
 if is_instance_valid(_device) and is_instance_valid(_stabilizer):_device.global_position=_stabilizer.global_position+Vector3.UP*1.3
func abort_review()->void:
 if contribution!=null:contribution.revoke()
 for p in party_members.values():
  if is_instance_valid(p):p.clear_injury_health(HEALTH_SOURCE)
 _native_contact_evidence.clear();super.abort_review()
