extends "res://tests/fengxi_native_tusk_contact_review_qa.gd"
## Additional genuine incoming starter attack, native recoil/yield and
## actual original detached-owned-device physical review. No capture.
var disposable_game:Node
func run():
 seed(43)
 scope=ReviewScope.new();scope.name="FengxiNativeReviewScope";root.add_child(scope)
 high=load("res://scripts/high_mountain.gd").new();high.name="ActualOriginalHighMountainSource";scope.add_child(high)
 high.w=int((high.X1-high.X0)/high.STEP)+1;high.d=int((high.Z1-high.Z0)/high.STEP)+1
 high.rock=load(ROCK.FILE);high.rock.ours();high.fine=high.rock.h;high.fine_x=roundi((high.X0-high.rock.from.x)/high.rock.step);high.fine_z=roundi((high.Z0-high.rock.from.y)/high.rock.step)
 site=load("res://scripts/story/fengxi_tabletop_mirror_review.gd").new();scope.add_child(site)
 check(site.build(high) and root.get_node_or_null("Main")==null and not is_instance_valid(scope.get_node_or_null("ActualNativeFengxiLiveBattleReview")),"actual genuine separate native tabletop city without actual Main campaign actor")
 if not is_instance_valid(site.native_arena):await finish();return
 await frames(6)
 space=site.get_world_3d().direct_space_state
 var center:Vector3=site.native_arena.global_position
 owner=make_pet("stiffles",1,center+Vector3(2.5,0.,.05))
 passive=make_pet("larry",2,center+Vector3(-2.5,0.,-.10))
 var live_game=root.get_node("Game")
 before_wallet=live_game.wallet_save()
 disposable_game=load("res://scripts/game.gd").new()
 disposable_game.restore_wallets(before_wallet)
 disposable_game.marty_disturbance.restore_row(1,{"stage":1,"has_talisman":false})
 disposable_game.marty_disturbance.restore_row(2,{"stage":1,"has_talisman":false})
 check(not disposable_game.is_inside_tree() and disposable_game!=live_game and not disposable_game.marty_disturbance.row(1).has_talisman,"explicit detached actual Game device fixture alone, live Game untouched")
 await frames(20)
 lease=RefCounted.new()
 actor=load("res://scripts/story/fengxi_native_tusk_contact_review.gd").new();actor.name="FengxiExplicitNativeContactReviewOnly";site.add_child(actor);actor.global_position=center
 var made=actor.setup_review(scope,site,owner,1,lease,valid_lease,2)
 check(made and actor.active and actor.remaining_contacts==2,"actual original native grounded actor with explicit two-contact review balance")
 if not made:await finish();return
 check(not actor.accept_player_ram(owner,Vector3.LEFT,1.4,owner.snow_ram_epoch),"direct native-looking call without real physical deliberate epoch/slide refuses")
 check(not actor.use_talisman_review(owner,lease,disposable_game),"unyielded source and unowned device both refuse")
 # Genuine unrelated Larry uses its unique original mapped physical scoot,
 # physically intersects source body, but cannot claim owner damage.
 check(await walk(passive,center+Vector3(-2.8,0.,-.1)),"foreign Larry walks genuine source city into side approach")
 var blocked_before=actor.rejected_foreign_rams
 var foreign=await actual_ram(passive,false)
 check(foreign.slide and actor.rejected_foreign_rams>blocked_before and actor.actual_player_contacts==0 and actor.remaining_contacts==2,"real unrelated Larry unique mapped scoot physically slides into exact source body but owner authority rejects")
 check(await walk(passive,center+Vector3(-3.1,0.,2.8)),"foreign Larry physically leaves source lane")
 check(await real_owner_ram(owner,center+Vector3(2.8,0.,.05)),"first actual mapped Stiffles charge physical source body contact")
 print("FENGXI INCOMING FIRST REAL ",actor.snapshot())
 check(actor.actual_player_contacts==1 and actor.remaining_contacts==1 and actor.motion=="recoil" and actor.last_player_kind=="charge","actual native first deliberate owner charge starts authentic original native recoil")
 var first_epoch=actor.last_player_epoch
 check(not actor.accept_player_ram(owner,owner.facing,1.4,first_epoch) and actor.actual_player_contacts==1,"duplicate real native epoch cannot grant next contact")
 disposable_game.marty_disturbance.restore_row(1,{"stage":1,"has_talisman":true})
 check(not actor.use_talisman_review(owner,lease,disposable_game),"actual owned detached device cannot stabilize during native recoil")
 check(await wait_response(),"real native recoil finishes")
 check(actor._response_markers==["impact_recoil","recover"] and not actor.yielded,"actual keyed sourced recoil returns ready")
 check(await real_owner_ram(owner,center+Vector3(2.8,0.,.05)),"second distinct actual native mapped Stiffles charge")
 check(actor.actual_player_contacts==2 and actor.last_player_epoch>first_epoch and actor.remaining_contacts==0 and actor.motion=="yield" and not actor.yielded,"actual new owner contact starts real original yielding bow, no premature yielded")
 check(not actor.use_talisman_review(owner,lease,disposable_game),"actual active yield animation cannot start device before settled")
 check(await wait_response(),"actual native original yielded bow reaches last marker")
 check(actor.yielded and actor._response_markers==["bow_begin","bow_settled","yielded"] and not actor.complete_review,"actual source native yielded pose, no receipt or review completion")
 check(not actor.begin_review_attack(owner,lease) and not actor.accept_player_ram(owner,owner.facing,1.4,owner.snow_ram_epoch),"actual yielded source rejects further attack or stale damage")
 var device_at=center+Vector3(0.,0.,1.8)
 check(await walk(owner,device_at),"actual owner physically walks to native yielded original head/device reach")
 disposable_game.marty_disturbance.restore_row(1,{"stage":1,"has_talisman":false})
 check(not actor.use_talisman_review(owner,lease,disposable_game),"actual unowned detached personal device denies source stabilization")
 disposable_game.marty_disturbance.restore_row(1,{"stage":1,"has_talisman":true})
 check(not actor.use_talisman_review(owner,lease,live_game) and not actor.use_talisman_review(passive,lease,disposable_game) and not actor.use_talisman_review(owner,RefCounted.new(),disposable_game),"live Game, wrong owner and wrong lease cannot be substituted for detached personal device entitlement")
 var wall=StaticBody3D.new();wall.name="PhysicalYieldedDeviceReviewObstruction";wall.collision_layer=1;wall.collision_mask=0
 var col=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3(1.5,1.5,.1);col.shape=box;wall.add_child(col);site.add_child(wall);wall.global_position=center+Vector3(0.,.75,.91)
 await frames(3)
 check(not actor.use_talisman_review(owner,lease,disposable_game),"actual native physical obstruction prevents true yielded head/device LOS")
 wall.queue_free();await frames(4)
 check(actor.use_talisman_review(owner,lease,disposable_game) and actor.snapshot().device_visible and actor.device_visual.find_children("*","MeshInstance3D",true,false).size()>0,"actual legitimate detached-owned original device model mounts on real yielded source")
 await frames(22)
 check(actor.motion=="stabilize" and actor._response_markers.has("connection"),"actual native original stabilization sequence begins keyed connection")
 check(await walk(owner,center+Vector3(0.,0.,4.2)),"actual owner physically retreats out of real device reach mid-animation")
 check(actor.motion=="" and actor.yielded and not actor.complete_review and not actor.snapshot().device_visible,"actual real range retreat cancels before seal, restores authentic yielded pose")
 check(await walk(owner,device_at),"actual owner physically returns to true native device reach")
 check(actor.use_talisman_review(owner,lease,disposable_game),"actual fresh deliberate owned original device use after valid return")
 check(await wait_response(),"actual native source stabilization roles finish")
 var done=actor.snapshot();print("FENGXI ACTUAL PHYSICAL DEVICE REVIEW ",done," detached ",disposable_game.marty_disturbance.row(1))
 check(done.complete_review and not done.awarded and not done.device_visible and done.response_markers==["connection","breath_peak","review_seal","review_finish"],"actual genuine native physical review last marker with device reach, no award or token")
 check(not actor.use_talisman_review(owner,lease,disposable_game) and disposable_game.marty_disturbance.row(1).has_talisman and disposable_game.marty_disturbance.row(1).stabilized_ids.is_empty(),"actual completed review refuses replay and leaves detached permanent device and actual receipt list unchanged")
 # Separate real Larry owner with its own actual lease and native body.
 # No character switch, no inherited P1 receipt/device, no live wallet.
 actor.abort_review();actor.queue_free();await frames(5)
 check(await walk(owner,center+Vector3(3.7,0.,2.0)),"original Stiffles physically leaves native second review body reserve")
 var old=owner;owner=passive;passive=old
 check(await walk(owner,center+Vector3(-2.8,0.,-.1)),"actual Larry owner uses ordinary native side approach")
 await frames(12)
 lease=RefCounted.new()
 actor=load("res://scripts/story/fengxi_native_tusk_contact_review.gd").new();actor.name="FengxiExplicitNativeContactReviewOnly";site.add_child(actor);actor.global_position=center
 made=actor.setup_review(scope,site,owner,2,lease,valid_lease,1)
 check(made and actor.active and actor.owner_slot==2 and actor.actual_player_contacts==0,"separate actual Larry owner native actor and lease, no inherited P1 contacts")
 if made:
  var scoot=await actual_ram(owner,true)
  print("FENGXI ACTUAL LARRY NATIVE RAM ",scoot," ",actor.snapshot())
  check(scoot.slide and scoot.hit and actor.actual_player_contacts==1 and actor.last_player_kind=="scoot" and actor.motion=="yield","actual unique original Larry scoot physical contact as separate true owner")
  check(await wait_response() and actor.yielded,"actual Larry attack starts native yielded pose")
  check(not actor.use_talisman_review(owner,lease,disposable_game) and not disposable_game.marty_disturbance.row(2).has_talisman,"actual separate P2 owner does not inherit P1's detached device")
 check(live_game.wallet_save()==before_wallet and not actor.snapshot().awarded and not actor.campaign_authorized,"entire live original Game wallet unchanged, all real native device/contact review only")
 await finish()

func actual_ram(p,owner_hit:bool)->Dictionary:
 var before=actor.actual_player_contacts;var aim=(actor.global_position-p.global_position).slide(Vector3.UP).normalized()
 var saw=false;var held=true
 p.forced={"move":aim,"action":true,"action_held":true}
 for i in 24:
  await physics_frame
  for k in p.get_slide_collision_count():
   if p.get_slide_collision(k).get_collider()==actor:saw=true
  if owner_hit and actor.actual_player_contacts>before:break
 if p.who=="stiffles":held=false
 p.forced={"move":aim,"action_held":held}
 for i in 110:
  await physics_frame
  for k in p.get_slide_collision_count():
   if p.get_slide_collision(k).get_collider()==actor:saw=true
  if owner_hit and actor.actual_player_contacts>before:break
  if not owner_hit and saw and actor.rejected_foreign_rams>0:break
 p.forced={"move":Vector3.ZERO,"action_held":false}
 var out={"slide":saw,"hit":actor.actual_player_contacts>before,"epoch":p.snow_ram_epoch,"kind":p.snow_ram_kind,"pos":p.global_position}
 await frames(4)
 return out
func real_owner_ram(p,approach:Vector3)->bool:
 if not await walk(p,approach):return false
 await frames(14)
 var result=await actual_ram(p,true)
 if not result.hit:print("FENGXI REAL OWNER RAM FAILED ",result," actor ",actor.snapshot())
 return result.hit and result.slide
func wait_response()->bool:
 for i in 240:
  if not actor.active:return false
  if actor.motion=="":return true
  await physics_frame
 return false
func finish():
 print("FENGXI NATIVE BATTLE REVIEW SUMMARY ",good,"/",good+bad)
 if is_instance_valid(actor):actor.abort_review()
 if is_instance_valid(disposable_game):disposable_game.free();disposable_game=null
 if is_instance_valid(scope):scope.queue_free()
 var fx=root.get_node_or_null("Sfx")
 if is_instance_valid(fx):
  for child in fx.get_children():
   if child is AudioStreamPlayer or child is AudioStreamPlayer3D:child.stop();child.stream=null
 for i in 12:await process_frame
 quit(int(bad>0))
