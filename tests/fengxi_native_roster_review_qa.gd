extends "res://tests/fengxi_native_battle_review_qa.gd"
## Actual original roster model contact adapter against existing authentic
## weighted Fengxi body. Explicit detached review only; no live receipt.
class RosterScope extends ReviewScope:
 var guest=false
 var net
 var folk
 var state=1
 var in_cutscene=false
 var level
 var exploration_map
 func local_split_menu_mode()->bool:return false
func make_roster_hero(def:Dictionary,at:Vector3):
 var p=load("res://scripts/pet.gd").new()
 p.setup(def,"p1_");p.controlled=true;p.forced={"move":Vector3.ZERO}
 scope.add_child(p);p.global_position=Vector3(at.x,site.ground_y(at.x,at.z)+.18,at.z);p.velocity=Vector3.ZERO
 var s=Seat.new();s.slot=1;s.pet=p;scope.players.append(s)
 return p
func real_roster_contact(p,center:Vector3)->bool:
 var before=actor.actual_player_contacts
 var side:bool=p.who in ["stiffles","larry","super_slug"]
 var aim_point=center+Vector3(2.8,0.,.05) if side else center+Vector3(0.,0.,1.39)
 if not await walk(p,aim_point):return false
 await frames(14)
 for i in 480:
  if actor.actual_player_contacts>before:
   print("FENGXI ROSTER NATIVE ",p.who," real kind=",actor.last_player_kind," epoch=",actor.last_player_epoch," clip=",p.moves.clip," actual=",actor.actual_player_contacts)
   p.forced={"move":Vector3.ZERO};await frames(4);return true
  var delta=(actor.global_position-p.global_position).slide(Vector3.UP)
  var distance=delta.length();var aim=delta.normalized();var move=aim
  var press=false;var held=false
  if p.who=="larry":
   press=not p.scooting and i%17==0;held=true
  elif p.who=="stiffles":
   press=i%36==0;held=i%36<24
  elif p.who=="super_slug":press=i%47==0
  elif p.who=="casey":
   press=p._casey_arc<0. and p.power_t>=p._casey_ready and distance<1.65 and i%4==0
   if distance<1.25:move=Vector3.ZERO
  elif p.who=="carl":
   if not p.moves.clip.is_empty():move=Vector3.ZERO
   elif distance<1.45 and p.power_t>=p.moves.next_attack:
    move=-aim;press=p.facing.dot(-aim)>.6
  elif not p.moves.clip.is_empty():move=Vector3.ZERO
  elif p.power_t>=p.moves.next_attack and distance<1.4:
   press=true
   if p.who!="alf":move=Vector3.ZERO if p.facing.dot(aim)>.85 else aim
  if p.who=="carl" and distance>1.65:move=aim
  p.forced={"move":move,"action":press,"action_held":held,"sprint":false}
  await physics_frame
  if i%80==0:print("FENGXI ROSTER TRACE ",p.who," tick=",i," gap=",distance," kind=",p.snow_ram_kind," clip=",p.moves.clip," epoch=",p.snow_ram_epoch)
 p.forced={"move":Vector3.ZERO};return false
func expected_kind(who:String,kind:String)->bool:
 match who:
  "stiffles":return kind in ["charge","butt"]
  "larry":return kind in ["scoot","glide"]
  "super_slug":return kind=="slug_check"
  "casey":return kind=="bottle"
  _:return kind=="roster"
func run():
 seed(42)
 scope=RosterScope.new();scope.name="FengxiNativeReviewScope";root.add_child(scope);current_scene=scope;scope.add_to_group("stiffles_graphics_host")
 high=load("res://scripts/high_mountain.gd").new();high.name="ActualOriginalHighMountainSource";scope.add_child(high)
 high.w=int((high.X1-high.X0)/high.STEP)+1;high.d=int((high.Z1-high.Z0)/high.STEP)+1
 high.rock=load(ROCK.FILE);high.rock.ours();high.fine=high.rock.h;high.fine_x=roundi((high.X0-high.rock.from.x)/high.rock.step);high.fine_z=roundi((high.Z0-high.rock.from.y)/high.rock.step)
 site=load("res://scripts/story/fengxi_tabletop_mirror_review.gd").new();scope.add_child(site);scope.level=site
 check(site.build(high) and root.get_node_or_null("Main")==null and not is_instance_valid(scope.get_node_or_null("ActualNativeFengxiLiveBattleReview")),"actual original copied tabletop native terrain, review only")
 if not is_instance_valid(site.native_arena):await finish();return
 await frames(6)
 space=site.get_world_3d().direct_space_state
 var center:Vector3=site.native_arena.global_position
 var roster=load("res://scripts/characters.gd");var defs:Array=roster.STARTERS.duplicate(true);defs.append(roster.SLUG.duplicate(true))
 var live=root.get_node("Game");before_wallet=live.wallet_save()
 disposable_game=load("res://scripts/game.gd").new()
 for def in defs:
  if not OS.get_environment("FENGXI_ROSTER_MODEL").is_empty() and OS.get_environment("FENGXI_ROSTER_MODEL")!=def.model:continue
  print("FENGXI ROSTER START ",def.model)
  owner=make_roster_hero(def,center+Vector3(3.05,0.,.15))
  await frames(30)
  lease=RefCounted.new()
  disposable_game.marty_disturbance.restore_row(1,{"stage":1,"has_talisman":true})
  actor=load("res://scripts/story/fengxi_native_tusk_contact_review.gd").new();actor.name="FengxiExplicitNativeContactReviewOnly";site.add_child(actor);actor.global_position=center
  var made=actor.setup_review(scope,site,owner,1,lease,valid_lease,2)
  check(made and actor.active and actor._native_grounded(),def.model+" native original owner body, exact weighted boar and current lease")
  if made:
   await frames(8)
   check(owner.is_on_floor() and is_instance_valid(owner.model),def.model+" actual original hero rig grounded")
   check(not actor.accept_player_ram(owner,owner.facing,1.0,owner.snow_ram_epoch),def.model+" stale/passive/native inactive contact denied")
   var hit=await real_roster_contact(owner,center)
   check(hit,def.model+" first genuine mapped native move contact")
   if hit:
    var epoch=actor.last_player_epoch
    check(actor.actual_player_contacts==1 and actor.motion=="recoil" and expected_kind(owner.who,actor.last_player_kind),def.model+" own unique native contact starts actual authored recoil")
    check(not actor.accept_player_ram(owner,owner.facing,1.0,epoch),def.model+" duplicate actual epoch denied")
    await wait_response();await frames(25)
    var second=await real_roster_contact(owner,center)
    check(second,def.model+" second distinct real native mapped move")
    if second:
     check(actor.actual_player_contacts==2 and actor.last_player_epoch>epoch and actor.motion=="yield",def.model+" genuine second contact starts real original yielding bow")
     await wait_response()
     check(actor.yielded and actor._response_markers==["bow_begin","bow_settled","yielded"] and not actor.complete_review,def.model+" actual native settled yield markers")
     check(await walk(owner,center+Vector3(0.,0.,1.8)),def.model+" real owner physically approaches native original head")
     check(actor.use_talisman_review(owner,lease,disposable_game),def.model+" deliberate actual detached personal original device")
     await wait_response()
     check(actor.complete_review and not actor.snapshot().awarded and actor._response_markers==["connection","breath_peak","review_seal","review_finish"] and disposable_game.marty_disturbance.row(1).stabilized_ids.is_empty(),def.model+" actual native source last marker, no granted capture")
   check(live.wallet_save()==before_wallet,def.model+" no real live wallet/checkpoint mutation")
   actor.abort_review()
  actor.queue_free();scope.players.clear();owner.queue_free();await frames(8)
 await finish()
func finish():
 print("FENGXI NATIVE ROSTER REVIEW SUMMARY ",good,"/",good+bad)
 if is_instance_valid(actor):actor.abort_review()
 if is_instance_valid(disposable_game):disposable_game.free();disposable_game=null
 if is_instance_valid(scope):scope.queue_free()
 var fx=root.get_node_or_null("Sfx")
 if is_instance_valid(fx):
  for child in fx.get_children():
   if child is AudioStreamPlayer or child is AudioStreamPlayer3D:child.stop();child.stream=null
 for i in 12:await process_frame
 quit(int(bad>0))
