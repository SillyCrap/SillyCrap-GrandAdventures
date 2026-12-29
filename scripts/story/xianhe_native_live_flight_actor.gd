extends "res://scripts/story/xianhe_native_bridge_flight_review.gd"
## Exact actual source private owner. Explicit review never mints;
## supported resident campaign seals only a genuine native final marker.
const RUNTIME="res://scripts/story/xianhe_native_live_battle_review.gd"
var live:Node
var last_setup_failure=""
var campaign_authorized=false
var awarded=false

func _scope_allowed(owner_scope:Node)->bool:
 return is_inside_tree() and is_instance_valid(live) and live.get_script()!=null and live.get_script().resource_path==RUNTIME and live.actor==self and is_instance_valid(owner_scope) and get_parent()==owner_scope and owner_scope==live.visit.room and bridge_scene==owner_scope and ((campaign_authorized and bridge_scene.CAMPAIGN_MOUNT_READY and live.visit._campaign_visit()) or (OS.is_debug_build() and not campaign_authorized and live.visit.review))

func _authority(p:Node,token:RefCounted)->bool:
 return is_instance_valid(live) and _scope_allowed(scope) and is_instance_valid(p) and p==owner_pet and token!=null and token==lease and verify_lease.is_valid() and verify_lease.call(p,token) and live.authorizes_native_actor(self,p,owner_slot,token) and p.controlled and not p.puppet and not p.fainted and not p.death_active and not p.roster_dormant

func _review_ground_allowed(owner_scope:Node,ground:StaticBody3D)->bool:
 return _scope_allowed(owner_scope) and bridge_scene.get_script()!=null and bridge_scene.get_script().resource_path=="res://scripts/story/xianhe_bridge_counterpart_review.gd" and ground.name=="ContinuousStoneDeck" and bridge_scene.is_native_deck(ground)

func setup_live_review(runtime:Node,site:Node3D,p:Pet,slot:int,token:RefCounted)->bool:
 if not OS.is_debug_build() or not is_instance_valid(runtime) or runtime.get_script()==null or runtime.get_script().resource_path!=RUNTIME or not runtime.visit.review:return false
 campaign_authorized=false
 return _setup_live(runtime,site,p,slot,token)

func setup_campaign(runtime:Node,site:Node3D,p:Pet,slot:int,token:RefCounted)->bool:
 if not is_instance_valid(runtime) or runtime.get_script()==null or runtime.get_script().resource_path!=RUNTIME or not is_instance_valid(site) or not site.CAMPAIGN_MOUNT_READY or not runtime.visit._campaign_visit() or not runtime.visit.campaign_available():return false
 campaign_authorized=true
 return _setup_live(runtime,site,p,slot,token)

func _setup_live(runtime:Node,site:Node3D,p:Pet,slot:int,token:RefCounted)->bool:
 if not is_instance_valid(runtime) or runtime.get_script()==null or runtime.get_script().resource_path!=RUNTIME or runtime.actor!=self or runtime.visit.room!=site:last_setup_failure="exact runtime";return false
 live=runtime;bridge_scene=site
 var ignored:Array[RID]=[p.get_rid()]
 var hit:Dictionary=site.native_deck_floor(global_position,ignored)
 if hit.is_empty() or not hit.collider is StaticBody3D or not site.is_native_deck(hit.collider):last_setup_failure="actual native deck";return false
 global_position.y=hit.position.y
 if not setup_incoming_review(site,hit.collider,p,slot,token,runtime.verify_native_owner,6):last_setup_failure="native source rig/owner/threat contact contract";return false
 if not anim.has_animation(WINGBEAT) or not _measure_flight_envelope():last_setup_failure="native weighted flight envelope";abort_review();return false
 site.apply_review_layer(self)
 return true

func _floor_exclusions()->Array[RID]:
 var out:Array[RID]=[get_rid()]
 if not is_instance_valid(live):return out
 for seat in live.main.players:
  if is_instance_valid(seat.pet) and seat.pet is Pet and seat.pet.is_inside_tree() and seat.pet.get_world_3d()==get_world_3d():out.append(seat.pet.get_rid())
 return out

func _device_owned(wallet:Node)->bool:
 return is_instance_valid(wallet) and wallet==get_tree().root.get_node_or_null("Game") and _authority(owner_pet,lease) and wallet.wallet_owner(owner_pet)==owner_slot and wallet.marty_disturbance.row(owner_slot).stage>0 and wallet.marty_disturbance.row(owner_slot).has_talisman

func _allow_initial_inventory_device(p:Pet,wallet:Node)->bool:
 if not _authority(p,lease) or not _device_owned(wallet) or not is_instance_valid(live.main):return false
 var menu=live.main.menu_for(owner_slot)
 return is_instance_valid(menu) and menu.main==live.main and menu.by_slot==owner_slot and menu.page=="inventory" and menu.is_open()

# Explicit live review never seals the actual Game. Campaign authority
# can only be established by a later real public source gate and actual
# native owner mount. These checks remain false in current source.
func _campaign_receipt_enabled()->bool:return campaign_authorized
func _receipt_scope_allowed(wallet:Node)->bool:
 return campaign_authorized and is_instance_valid(bridge_scene) and bridge_scene.CAMPAIGN_MOUNT_READY and is_instance_valid(live) and live.visit._campaign_visit() and wallet==get_tree().root.get_node_or_null("Game") and _device_owned(wallet)
func is_xianhe_campaign_receipt_authorized(p:Node,token_lease:RefCounted)->bool:
 return campaign_authorized and is_instance_valid(bridge_scene) and bridge_scene.CAMPAIGN_MOUNT_READY and active and not awarded and complete_review and _authority(p,token_lease) and _sealed_xianhe_wallet==get_tree().root.get_node_or_null("Game") and _device_reach(owner_pet,_sealed_xianhe_wallet)
func _commit_campaign_receipt()->bool:
 if not is_xianhe_campaign_receipt_authorized(owner_pet,lease) or not Game.marty_disturbance.record_verified_xianhe(self,owner_pet,lease,_sealed_xianhe_receipt):return false
 awarded=true;Game.wallet_changed.emit(owner_slot);return true

func face_native_attack(p:Pet,role:String)->bool:
 if not _authority(p,lease) or motion!="" or role not in ["beak","wing"]:return false
 var d=(p.global_position-global_position).slide(Vector3.UP)
 if d.length()<.1:return false
 # Aim using the actual weighted attacking anatomy at the authored
 # source contact peak, not a generic body center or symmetric hitbox.
 # Read its local angle then restore current idle within this frame.
 var peak:float=roles[role].markers[3][1]
 _pose(roles[role].clip,peak)
 var points:PackedVector3Array=native_surface("left_wing" if role=="wing" else "upper_beak")
 var local=to_local(_center(points)).slide(Vector3.UP)
 _pose(READY,0.);_refresh_receivers()
 if points.is_empty() or local.length()<.05:return false
 var yaw=atan2(d.x,d.z)-atan2(local.x,local.z)
 if not _flight_fit(global_position,yaw):return false
 var prior=rotation.y;rotation.y=yaw
 _pose(READY,0.);_refresh_receivers()
 if _native_hover_clear():return true
 rotation.y=prior;_pose(READY,0.);_refresh_receivers();return false
