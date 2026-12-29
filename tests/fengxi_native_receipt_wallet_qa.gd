extends "res://tests/fengxi_native_battle_review_qa.gd"
## Genuine original native source final marker -> exact detached wallet token.
## No actual live Game capture, production gate, reward or character unlock.
var foreign_game:Node
var restored_game:Node
func run():
 seed(42)
 scope=ReviewScope.new();scope.name="FengxiNativeReviewScope";root.add_child(scope)
 high=load("res://scripts/high_mountain.gd").new();high.name="ActualOriginalHighMountainSource";scope.add_child(high)
 high.w=int((high.X1-high.X0)/high.STEP)+1;high.d=int((high.Z1-high.Z0)/high.STEP)+1
 high.rock=ResourceLoader.load("res://assets/land/high_mountain.res","",ResourceLoader.CACHE_MODE_IGNORE);high.rock.ours();high.fine=high.rock.h;high.fine_x=roundi((high.X0-high.rock.from.x)/high.rock.step);high.fine_z=roundi((high.Z0-high.rock.from.y)/high.rock.step)
 check(high.fine.size()==high.rock.w*high.rock.d and absf(high.land_face_y(128.,-368.)-48.73757)<.02,"exact actual baked city source field and known original shoulder")
 site=load("res://scripts/story/fengxi_tabletop_mirror_review.gd").new();scope.add_child(site)
 check(site.build(high) and root.get_node_or_null("Main")==null and not is_instance_valid(scope.get_node_or_null("ActualNativeFengxiLiveBattleReview")),"actual original native copied city in explicit detached review, no actual Main")
 if not is_instance_valid(site.native_arena):await finish();return
 await frames(6);space=site.get_world_3d().direct_space_state
 var center=site.native_arena.global_position
 owner=make_pet("stiffles",1,center+Vector3(2.5,0,.05));passive=make_pet("larry",2,center+Vector3(-2.6,0.,2.4))
 var live=root.get_node("Game");before_wallet=live.wallet_save()
 var game_source=load("res://scripts/game.gd")
 disposable_game=game_source.new();foreign_game=game_source.new();restored_game=game_source.new()
 var state=load("res://scripts/story/marty_disturbance_state.gd")
 disposable_game.marty_disturbance.restore_row(1,{"stage":1,"has_talisman":true,"stabilized_ids":[state.TRACE_ID]})
 disposable_game.marty_disturbance.restore_row(2,{"stage":1,"has_talisman":true})
 foreign_game.marty_disturbance.restore_row(1,{"stage":1,"has_talisman":true})
 check(disposable_game.marty_disturbance.has_stabilized_niu(1) and not disposable_game.marty_disturbance.has_stabilized_fengxi(1),"explicit detached prior genuine canonical Niu Hu saved row, no Fengxi receipt")
 await frames(18)
 lease=RefCounted.new()
 actor=load("res://scripts/story/fengxi_native_tusk_contact_review.gd").new();actor.name="FengxiExplicitNativeContactReviewOnly";site.add_child(actor);actor.global_position=center
 var made=actor.setup_review(scope,site,owner,1,lease,valid_lease,2)
 check(made and actor.active and actor._native_grounded(),"actual exact weighted source boar, native owner/lease")
 if not made:await finish();return
 check(actor.sealed_fengxi_receipt_for_disposable_fixture(disposable_game)==null,"no sealed receipt before actual physical final marker")
 check(not live.marty_disturbance.record_verified_fengxi(actor,owner,lease,RefCounted.new()),"detached source actor has no live Game campaign authority")
 check(await real_owner_ram(owner,center+Vector3(2.8,0,.05)),"first actual native Stiffles mapped charge and genuine recoil")
 await wait_response()
 check(await real_owner_ram(owner,center+Vector3(2.8,0,.05)),"second distinct actual native mapped charge")
 await wait_response()
 check(actor.actual_player_contacts==2 and actor.yielded and actor._response_markers==["bow_begin","bow_settled","yielded"],"true native source settled yield, no premature token")
 check(await walk(owner,center+Vector3(0.,0.,1.8)),"physical native owner near original yielded head/device")
 check(actor.use_talisman_review(owner,lease,disposable_game),"actual detached SAME owned device starts real original source")
 check(actor.sealed_fengxi_receipt_for_disposable_fixture(disposable_game)==null,"no receipt before actual native final marker")
 await wait_response()
 check(actor.complete_review and actor._response_markers==["connection","breath_peak","review_seal","review_finish"] and not actor.snapshot().awarded and live.wallet_save()==before_wallet,"exact actual final native marker, no live or detached grant yet")
 var token=actor.sealed_fengxi_receipt_for_disposable_fixture(disposable_game)
 check(is_instance_valid(token) and actor.sealed_fengxi_receipt_for_disposable_fixture(foreign_game)==null,"exact actual token bound to SAME real detached wallet used by original native device")
 check(not live.marty_disturbance.record_verified_fengxi(actor,owner,lease,token) and not live.marty_disturbance.record_verified_fengxi_disposable_fixture(live,actor,owner,lease,token),"live Game cannot receive review token or masquerade as detached")
 check(not foreign_game.marty_disturbance.record_verified_fengxi_disposable_fixture(foreign_game,actor,owner,lease,token),"different detached wallet cannot replay current source owner's token")
 check(not disposable_game.marty_disturbance.record_verified_fengxi_disposable_fixture(disposable_game,actor,passive,lease,token),"actual foreign separate Pet cannot consume owner marker")
 check(not disposable_game.marty_disturbance.record_verified_fengxi_disposable_fixture(disposable_game,actor,owner,RefCounted.new(),token),"wrong actual native realm lease denies")
 check(not disposable_game.marty_disturbance.record_verified_fengxi_disposable_fixture(disposable_game,actor,owner,lease,RefCounted.new()),"arbitrary invented token denied")
 check(disposable_game.marty_disturbance.row(1).stabilized_ids==[state.TRACE_ID],"invalid requests never mint current receipt or disturb prior Niu Hu")
 check(disposable_game.marty_disturbance.record_verified_fengxi_disposable_fixture(disposable_game,actor,owner,lease,token),"verified exact actual owner/device/lease/native final marker records Fengxi into SAME detached wallet")
 var both=[state.TRACE_ID,state.FENGXI_ID]
 check(disposable_game.marty_disturbance.row(1).stabilized_ids==both and disposable_game.marty_disturbance.row(1).has_talisman and disposable_game.marty_disturbance.row(2).stabilized_ids.is_empty(),"both canonical saved personal IDs, retained permanent device, no separate seat receipt")
 check(not disposable_game.marty_disturbance.record_verified_fengxi_disposable_fixture(disposable_game,actor,owner,lease,token) and actor.sealed_fengxi_receipt_for_disposable_fixture(disposable_game)==null,"exact opaque marker consumes once, duplicate denied")
 restored_game.restore_wallets(JSON.parse_string(JSON.stringify(disposable_game.wallet_save())))
 check(restored_game.marty_disturbance.row(1).stabilized_ids==both and restored_game.marty_disturbance.row(2).stabilized_ids.is_empty(),"actual detached Game wallet JSON reload preserves both canonical personal receipts and separate seat")
 check(state.journal_rows(restored_game.marty_disturbance.row(1))[0].detail.contains("Three disturbances remain"),"actual journal separates two completed disturbances and three remaining")
 check(live.wallet_save()==before_wallet and foreign_game.marty_disturbance.row(1).stabilized_ids.is_empty(),"entire live Game and foreign detached wallet unchanged, no capture reward")
 await finish()
func finish():
 print("FENGXI NATIVE RECEIPT WALLET SUMMARY ",good,"/",good+bad)
 if is_instance_valid(actor):actor.abort_review()
 for game in [disposable_game,foreign_game,restored_game]:
  if is_instance_valid(game):game.free()
 if is_instance_valid(scope):scope.queue_free()
 var fx=root.get_node_or_null("Sfx")
 if is_instance_valid(fx):
  for child in fx.get_children():
   if child is AudioStreamPlayer or child is AudioStreamPlayer3D:child.stop();child.stream=null
 for i in 12:await process_frame
 quit(int(bad>0))
