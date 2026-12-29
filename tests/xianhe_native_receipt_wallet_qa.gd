extends "res://tests/xianhe_native_hover_contact_qa.gd"
const ROCK=preload("res://scripts/world/mountain_rock.gd")
class CombatScope extends ReviewScope:
 var guest=false
 var net
 var folk
 var state=1
 var in_cutscene=false
 var level
 var exploration_map
 func local_split_menu_mode()->bool:return false
 func is_playing()->bool:return state==1
var high
var site
var disposable_game:Node
var foreign_game:Node
var restored_game:Node
func _initialize():create_timer(720.).timeout.connect(quit.bind(2));call_deferred("run")
func source_at(z:float,dx:=0.)->Vector3:return site.to_global(site.deck_at(z))+Vector3.RIGHT*dx
func blocker(z:float)->StaticBody3D:
 var n=StaticBody3D.new();n.name="DisposableActualFlightObstruction";n.collision_layer=1;n.collision_mask=0;scope.add_child(n)
 var c=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3(2.6,4.2,.18);c.shape=box;n.add_child(c);n.global_position=source_at(z)+Vector3.UP*2.1
 return n
func walk_deck(p,points:Array)->bool:
 for at:Vector3 in points:
  if not await walk(p,at):return false
 return true
func native_charge()->bool:
 var count:int=actor.achieved_contacts
 var z:float=actor._source_z(actor.global_position)
 if not await walk(owner,source_at(z+3.1)):return false
 await frames(14)
 for i in 250:
  if actor.achieved_contacts>count:
   print("XIANHE ACTUAL BRIDGE PLAYER ",actor.last_player_kind," native epoch ",actor.last_player_epoch," actual source ",actor.last_receiver_point)
   owner.forced={"move":Vector3.ZERO};await frames(3);return true
  var aim=(actor.global_position-owner.global_position).slide(Vector3.UP).normalized()
  owner.forced={"move":aim,"action":i%36==0,"action_held":i%36<24}
  await physics_frame
 owner.forced={"move":Vector3.ZERO};return false

func run():
 seed(42)
 scope=CombatScope.new();scope.name="XianheNativeHoverScope";root.add_child(scope);current_scene=scope;scope.add_to_group("stiffles_graphics_host")
 high=load("res://scripts/high_mountain.gd").new();high.name="OriginalHighLakeSourceProvider";scope.add_child(high)
 high.w=int((high.X1-high.X0)/high.STEP)+1;high.d=int((high.Z1-high.Z0)/high.STEP)+1
 high.rock=load(ROCK.FILE);high.rock.ours();high.fine=high.rock.h;high.fine_x=roundi((high.X0-high.rock.from.x)/high.rock.step);high.fine_z=roundi((high.Z0-high.rock.from.y)/high.rock.step)
 site=load("res://scripts/story/xianhe_bridge_counterpart_review.gd").new();scope.add_child(site)
 check(site.build_review(high) and root.get_node_or_null("Main")==null,"actual original native copied stone bridge in detached scope, no public Main")
 await frames(10);space=scope.get_world_3d().direct_space_state
 owner=make_pet("stiffles",1,source_at(-827.));passive=make_pet("larry",2,source_at(-807.,-.8));await frames(30)
 site.apply_review_layer(owner);site.apply_review_layer(passive)
 baseline=root.get_node("Game").wallet_save()
 check(owner.is_on_floor() and passive.is_on_floor(),"actual separate original native Pet bodies on source bridge deck")
 lease=RefCounted.new();var source=load("res://scripts/story/xianhe_native_bridge_flight_review.gd") as Script
 if source==null or not source.can_instantiate():check(false,"actual flight source compiles");await finish();return
 actor=source.new();actor.name="ProvisionalActualOriginalXianheFlightReview";scope.add_child(actor);actor.global_position=source_at(-824.)
 var made:bool=actor.setup_bridge_flight_review(scope,site,owner,1,lease,valid_lease,2)
 check(made and actor.active and actor._native_hover_clear() and site.is_native_deck(actor.floor_body),"actual authorized original weighted crane above genuine stone deck")
 if not made:await finish();return
 # The inherited threat locator excludes the actual authorized native
 # source deck, not a fabricated laboratory floor.
 floor_body=actor.floor_body
 print("XIANHE BRIDGE ACTUAL WEIGHTED FLIGHT ENVELOPE ",actor.flight_bounds," representative vertices ",actor.flight_sample_count," floor ",actor.floor_body.get_path()," talon clearance ",actor.last_hover_gap)
 check(actor.flight_sample_count>=250 and actor.flight_bounds.has_volume() and not actor.begin_bridge_flight(passive,lease,-815.) and not actor.begin_bridge_flight(owner,RefCounted.new(),-815.),"actual weighted original wingbeat envelope and foreign/wrong lease refusal")
 var start:Vector3=actor.global_position;var wall=blocker(-819.);await frames(3)
 check(not actor.begin_bridge_flight(owner,lease,-815.) and actor.actual_flight_rejections==1 and actor.global_position==start,"actual native obstruction refuses whole flight preflight with no arbitrary teleport")
 wall.queue_free();await frames(4)
 check(actor.begin_bridge_flight(owner,lease,-815.) and actor.flight_path.size()>30,"actual original source preflight certifies curved swept route")
 await until_age(.82)
 wall=blocker(-819.);await frames(3)
 await complete_attack()
 print("XIANHE ACTUAL NATIVE INTERRUPTION at ",actor.global_position," rejections ",actor.actual_flight_rejections," steps ",actor.flight_steps," max step ",actor.flight_max_step)
 check(actor.active and actor.motion=="" and actor.actual_flight_rejections==2 and actor.actual_flight_completions==0 and actor.global_position.distance_to(start)>.2 and actor.global_position.y<.03,"actual new physical blockage interrupts real continuous flight, controlled native descent, no teleport or false completion")
 if not actor.active:await finish();return
 wall.queue_free();await frames(4)
 var retry_start:Vector3=actor.global_position
 check(actor.begin_bridge_flight(owner,lease,-812.),"actual freshly clear native route can be deliberately flown again")
 var source_local=Vector3.ZERO;var seen=false;var source_motion=0.
 for tick in 900:
  if actor.motion=="":break
  var pts:PackedVector3Array=actor.native_surface("left_wing")
  if not pts.is_empty():
   var q:Vector3=actor.to_local(pts[0])
   if not seen:source_local=q;seen=true
   source_motion=maxf(source_motion,q.distance_to(source_local))
  await physics_frame
 print("XIANHE ACTUAL NATIVE COMPLETE from ",retry_start," -> ",actor.global_position," distance ",actor.flight_distance," step ",actor.flight_max_step," rise ",actor.flight_max_rise," talon gap ",actor.flight_min_hover," actual source wing variation ",source_motion)
 check(actor.active and actor.actual_flight_completions==1 and actor.motion=="" and actor.flight_steps>75 and actor.flight_distance>6. and actor.flight_max_step<=actor.MAX_STEP+.0001 and actor.flight_max_rise>.48 and actor.flight_min_hover>=actor.MIN_HOVER_GAP and source_motion>.015 and actor.global_position.distance_to(source_at(-812.))<.03,"actual continuous curved native flight, original moving weighted wingbeat and real elevated clearance, exact deck arrival")
 if actor.actual_flight_completions!=1:await finish();return
 var left=threat_for(owner,"wing",0.)
 check(not left.is_empty(),"actual post-flight native original weighted grounded wing threat")
 if left.is_empty():await finish();return
 # Physically walk the ordinary copied bridge curve and choose the actual
 # same-side lane to avoid running through the genuine hovering body.
 var side:float=signf((left.at-actor.global_position).x)
 if side==0.:side=-1.
 var path:Array=[]
 for z in range(-826,-814,2):path.append(source_at(float(z),side*1.45))
 path.append(source_at(-814.,side*1.45));path.append(source_at(-812.,side*1.45));path.append(left.at)
 check(await walk_deck(owner,path),"actual owner continuous mapped native approach to genuine weighted wing after flight")
 if not owner.is_on_floor():await finish();return
 check(actor.begin_attack_review("wing",owner,lease),"actual authentic left-wing source attack on native copied bridge")
 await complete_attack()
 check(actor.actual_strikes==1 and actor.last_patch=="left_wing" and owner.get_injury_health(HEALTH)==2 and passive.get_injury_health(HEALTH)==3,"actual weighted post-flight wing contact injures only real owner")
 if actor.actual_strikes!=1:await finish();return
 await frames(35)
 var ahead=source_at(-809.)
 check(await walk_deck(owner,[source_at(-811.,side*1.45),source_at(-809.,side*1.45),ahead]),"actual real owner physically traverses clear side to original head approach")
 var one=await native_charge();check(one and actor.motion=="recoil" and actor.achieved_contacts==1,"actual owner mapped physical charge starts original recoil on native bridge")
 if not one:await finish();return
 await complete_attack();await frames(25)
 var two=await native_charge();check(two and actor.motion=="yield" and actor.achieved_contacts==2,"actual second genuine native attack starts original bow")
 if not two:await finish();return
 await complete_attack()
 check(actor.yielded and actor.response_markers==["bow_begin","bow_settled","yielded"],"actual source yield completes after true native flight combat")
 check(await walk(owner,source_at(-810.4)),"actual owner physically approaches original yielding crane head")
 var gs=load("res://scripts/game.gd")
 disposable_game=gs.new();foreign_game=gs.new();restored_game=gs.new()
 var state=load("res://scripts/story/marty_disturbance_state.gd")
 var both=[state.TRACE_ID,state.FENGXI_ID]
 disposable_game.marty_disturbance.restore_row(1,{"stage":1,"has_talisman":true,"stabilized_ids":both})
 disposable_game.marty_disturbance.restore_row(2,{"stage":1,"has_talisman":true})
 foreign_game.marty_disturbance.restore_row(1,{"stage":1,"has_talisman":true})
 check(disposable_game.marty_disturbance.row(1).stabilized_ids==both and not disposable_game.marty_disturbance.has_stabilized_xianhe(1),"old saved canonical Niu Hu/Fengxi retained before genuine new native marker")
 var denied:bool=not actor.use_talisman_review(owner,lease,root.get_node("Game"))
 var started:bool=actor.use_talisman_review(owner,lease,disposable_game)
 check(denied and started,"actual detached owned original device only, no live wallet")
 check(actor.sealed_xianhe_receipt_for_disposable_fixture(disposable_game)==null,"no token before actual native final marker")
 var private_visual=started and is_instance_valid(actor.device_visual)
 if private_visual:
  for n in actor.device_visual.find_children("*","GeometryInstance3D",true,false):private_visual=private_visual and n.layers==site.REVIEW_RENDER
 check(private_visual,"actual original talisman geometry follows only provisional bridge review renderer layer")
 await complete_attack()
 check(actor.complete_review and actor.response_markers==["connection","breath_peak","review_seal","review_finish"] and disposable_game.marty_disturbance.row(1).stabilized_ids==both and root.get_node("Game").wallet_save()==baseline,"actual original device native final review marker, no capture award or ordinary Game change")
 var live_game=root.get_node("Game")
 var token=actor.sealed_xianhe_receipt_for_disposable_fixture(disposable_game)
 check(is_instance_valid(token) and actor.sealed_xianhe_receipt_for_disposable_fixture(foreign_game)==null and actor.sealed_xianhe_receipt_for_disposable_fixture(live_game)==null,"genuine exact native final marker token bound only to same disposable owned Game")
 check(not live_game.marty_disturbance.record_verified_xianhe(actor,owner,lease,token) and not live_game.marty_disturbance.record_verified_xianhe_disposable_fixture(live_game,actor,owner,lease,token),"current live Game refuses exact review token and detached impersonation")
 check(not foreign_game.marty_disturbance.record_verified_xianhe_disposable_fixture(foreign_game,actor,owner,lease,token),"different detached Game cannot replay source token")
 check(not disposable_game.marty_disturbance.record_verified_xianhe_disposable_fixture(disposable_game,actor,passive,lease,token),"foreign actual independent owner body denied")
 check(not disposable_game.marty_disturbance.record_verified_xianhe_disposable_fixture(disposable_game,actor,owner,RefCounted.new(),token),"wrong native lease denied")
 check(not disposable_game.marty_disturbance.record_verified_xianhe_disposable_fixture(disposable_game,actor,owner,lease,RefCounted.new()),"arbitrary token denied")
 check(disposable_game.marty_disturbance.row(1).stabilized_ids==both,"rejected requests preserve both original canonical personal IDs")
 check(disposable_game.marty_disturbance.record_verified_xianhe_disposable_fixture(disposable_game,actor,owner,lease,token),"verified actual owner/native route/device/last marker consumes genuine detached Xianhe receipt once")
 var all=[state.TRACE_ID,state.FENGXI_ID,state.XIANHE_ID]
 check(disposable_game.marty_disturbance.row(1).stabilized_ids==all and disposable_game.marty_disturbance.row(1).has_talisman and disposable_game.marty_disturbance.row(2).stabilized_ids.is_empty(),"all three canonical personal IDs, retained device and no second seat receipt")
 check(not disposable_game.marty_disturbance.record_verified_xianhe_disposable_fixture(disposable_game,actor,owner,lease,token) and actor.sealed_xianhe_receipt_for_disposable_fixture(disposable_game)==null,"opaque exact receipt once, duplicate denied")
 restored_game.restore_wallets(JSON.parse_string(JSON.stringify(disposable_game.wallet_save())))
 check(restored_game.marty_disturbance.row(1).stabilized_ids==all and restored_game.marty_disturbance.row(2).stabilized_ids.is_empty(),"actual Game JSON wallet reload preserves all three owner IDs and unrelated seat")
 check(state.journal_rows(restored_game.marty_disturbance.row(1))[0].detail.contains("Two disturbances remain"),"actual journal names three restored IDs and two unresolved")
 check(live_game.wallet_save()==baseline and foreign_game.marty_disturbance.row(1).stabilized_ids.is_empty(),"entire actual live Game and foreign detached wallet unchanged")
 permitted=false;await frames(3)
 check(not actor.active and actor.collision_layer==0 and owner.get_injury_health(HEALTH)==3,"actual private lease revocation closes native source and clears transient injury")
 await finish()

func finish():
 print("XIANHE NATIVE RECEIPT WALLET SUMMARY ",good,"/",good+bad)
 for game in [disposable_game,foreign_game,restored_game]:
  if is_instance_valid(game):game.free()
 disposable_game=null;foreign_game=null;restored_game=null
 if is_instance_valid(actor):actor.abort_review()
 if is_instance_valid(scope):scope.queue_free()
 owner=null;passive=null;actor=null;scope=null;floor_body=null;high=null;site=null;space=null;lease=null
 _finish_exit.call_deferred(int(bad>0))
