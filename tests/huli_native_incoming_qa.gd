extends "res://tests/xianhe_native_hover_contact_qa.gd"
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
var disposable_game:Node
func _initialize():
 create_timer(900.).timeout.connect(quit.bind(2));call_deferred("run")
func passive_real_contact()->bool:
 if not await walk(owner,Vector3(3.,0.,2.8)):return false
 passive=make_pet("larry",2,Vector3(-2.7,0.,1.5));await frames(20)
 if not await walk(passive,Vector3(0.,0.,2.8)):return false
 var before:int=actor.foreign_contact_rejections
 for i in 260:
  if actor.foreign_contact_rejections>before:break
  var aim=(-passive.global_position).slide(Vector3.UP).normalized()
  passive.forced={"move":aim,"action":not passive.scooting and i%17==0,"action_held":true}
  await physics_frame
 passive.forced={"move":Vector3.ZERO,"action_held":false}
 var rejected:bool=actor.foreign_contact_rejections>before
 check(rejected and actor.achieved_contacts==0 and actor.remaining_contacts==2 and not actor.yielded,"actual unrelated mapped Larry contacts genuine weighted native receiver, no owner progress")
 if not await walk(passive,Vector3(-2.7,0.,1.5)):return false
 scope.players.pop_back();passive.queue_free();passive=null;await frames(5)
 return rejected
func verify_real_device_cancel()->bool:
 if not actor.use_talisman_review(owner,lease,disposable_game):return false
 await until_age(.33)
 # Real owner uses ordinary mapped movement; the native distance check
 # must cancel the current original device sequence before final seal.
 owner.forced={"move":Vector3.BACK}
 for i in 110:
  if actor.motion=="":break
  await physics_frame
 owner.forced={"move":Vector3.ZERO};await frames(8)
 var cancelled:bool=actor.yielded and not actor.complete_review and actor.motion=="" and actor.device_cancellations==1 and not is_instance_valid(actor.device_visual)
 check(cancelled,"genuine mapped native owner retreats out of device reach, cancels without capture")
 if not cancelled:return false
 if not await walk(owner,Vector3(0.,0.,1.55)):return false
 if not actor.use_talisman_review(owner,lease,disposable_game):return false
 await until_age(.66)
 disposable_game.marty_disturbance.restore_row(1,{"stage":1,"has_talisman":false})
 await frames(4)
 var revoked:bool=actor.yielded and not actor.complete_review and actor.device_cancellations==2 and not is_instance_valid(actor.device_visual) and actor.motion==""
 check(revoked,"actual detached entitlement revocation cancels before seal")
 disposable_game.marty_disturbance.restore_row(1,{"stage":1,"has_talisman":true})
 return revoked
func make_roster_hero(def:Dictionary,at:Vector3):
 var p=load("res://scripts/pet.gd").new()
 p.setup(def,"p1_");p.controlled=true;p.forced={"move":Vector3.ZERO}
 scope.add_child(p);p.global_position=at+Vector3.UP*.12;p.velocity=Vector3.ZERO
 var s=Seat.new();s.slot=1;s.pet=p;scope.players.append(s)
 return p

func real_roster_contact(p,center:Vector3)->bool:
 var before:int=actor.achieved_contacts
 # A crouched Larry at a real weighted hovering limb may not have clearance to
 # stand directly above. Actual lateral mapped steering releases him
 # before ordinary retreat; do not force a stand or modify the creature.
 if p.who=="larry" and p.scooting:
  var start:Vector3=p.global_position
  for tick in 85:
   if not p.scooting:break
   p.forced={"move":Vector3.RIGHT,"action_held":false}
   await physics_frame
  p.forced={"move":Vector3.ZERO,"action_held":false}
  await frames(5)
  print("HULI ACTUAL LARRY SCOOT RELEASE native ",start," -> ",p.global_position," still scooting ",p.scooting)
  if p.scooting:return false
 var side:bool=p.who in ["stiffles","larry","super_slug"]
 var aim_point=center+Vector3(0.,0.,2.8 if side else 1.32)
 if not await walk(p,aim_point):return false
 await frames(12)
 var interrupt_generation=-1
 if p.who=="stiffles" and before==0:
  var attack_started:bool=actor.begin_attack_review("bite",p,lease)
  check(attack_started and actor.motion=="bite","actual source jaw attack begins before owner controlled charge")
  if attack_started:interrupt_generation=actor.generation
 for i in 440:
  if actor.achieved_contacts>before:
   print("HULI ACTUAL ROSTER ",p.who," actual kind ",actor.last_player_kind," epoch ",actor.last_player_epoch," receiver ",actor.last_receiver," weighted point ",actor.last_receiver_point)
   if interrupt_generation>=0:check(actor.motion=="recoil" and actor.generation>interrupt_generation and not actor.contact_open and actor.actual_strikes==0,"actual mapped owner charge interrupts genuine high source jaw, closes old contact")
   p.forced={"move":Vector3.ZERO};await frames(3);return true
  var delta=(actor.global_position-p.global_position).slide(Vector3.UP)
  var distance=delta.length();var aim=delta.normalized();var move=aim
  var press=false;var held=false
  if p.who=="larry":press=not p.scooting and i%17==0;held=true
  elif p.who=="stiffles":press=i%36==0;held=i%36<24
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
  if i%80==0:print("HULI ACTUAL ROSTER TRACE ",p.who," tick ",i," gap ",distance," kind ",p.snow_ram_kind," clip ",p.moves.clip," pos ",p.global_position)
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
 scope=CombatScope.new();scope.name="HuliNativePhantomScope";root.add_child(scope);current_scene=scope;scope.add_to_group("stiffles_graphics_host")
 floor_body=StaticBody3D.new();floor_body.name="DisposableNativeFoxFloor";floor_body.collision_layer=1;floor_body.collision_mask=0;scope.add_child(floor_body)
 var c=CollisionShape3D.new();var box=BoxShape3D.new();box.size=Vector3(12.,.40,12.);c.shape=box;c.position.y=-.20;floor_body.add_child(c)
 space=scope.get_world_3d().direct_space_state;await frames(6)
 var live=root.get_node("Game");baseline=live.wallet_save()
 disposable_game=load("res://scripts/game.gd").new()
 var roster=load("res://scripts/characters.gd");var defs:Array=roster.STARTERS.duplicate(true);defs.append(roster.SLUG.duplicate(true))
 for def in defs:
  if not OS.get_environment("HULI_ROSTER_MODEL").is_empty() and OS.get_environment("HULI_ROSTER_MODEL")!=def.model:continue
  print("HULI ACTUAL START ",def.model)
  owner=make_roster_hero(def,Vector3(0.,0.,3.05));await frames(30)
  lease=RefCounted.new();permitted=true
  disposable_game.marty_disturbance.restore_row(1,{"stage":1,"has_talisman":true})
  var source=load("res://scripts/story/huli_native_incoming_review.gd") as Script
  if source==null or not source.can_instantiate():check(false,"incoming source compile");await finish();return
  actor=source.new();actor.name="HuliExplicitNativeIncomingReviewOnly";scope.add_child(actor)
  var made:bool=actor.setup_incoming_review(scope,floor_body,owner,1,lease,valid_lease,2)
  check(made and actor.active and actor._native_hover_clear(),def.model+" real weighted vulnerable source and actual owner lease")
  if not made:print("HULI INCOMING FAIL CLOSED ",actor.incoming_setup_failure," receiver count ",actor.receivers.size())
  if made:
   print("HULI ACTUAL RECEIVER COUNT ",actor.receivers.size())
   check(owner.is_on_floor() and owner.model!=null,def.model+" actual original native controllable hero")
   check(not actor.accept_player_ram(owner,owner.facing,1.,owner.snow_ram_epoch),def.model+" stale/non-contact epoch denied")
   check(not actor.use_talisman_review(owner,lease,disposable_game),def.model+" device is premature before actual yield")
   if def.model=="stiffles":check(await passive_real_contact(),"actual passive rig leaves private native receiver route")
   var hit=await real_roster_contact(owner,Vector3.ZERO)
   check(hit,def.model+" first genuine mapped native move intersects actual source receiver")
   if hit:
    var epoch:int=actor.last_player_epoch
    check(actor.achieved_contacts==1 and actor.motion=="recoil" and expected_kind(owner.who,actor.last_player_kind),def.model+" exact own move starts genuine source recoil")
    check(not actor.accept_player_ram(owner,owner.facing,1.,epoch),def.model+" duplicate actual epoch denied")
    await complete_attack();await frames(25)
    check(actor.response_markers==["impact_recoil","recover"],def.model+" exact native recoil markers")
    var second=await real_roster_contact(owner,Vector3.ZERO)
    check(second,def.model+" second distinct actual mapped move")
    if second:
     check(actor.achieved_contacts==2 and actor.last_player_epoch>epoch and actor.motion=="yield",def.model+" actual second native move starts genuine yielding bow")
     await complete_attack()
     check(actor.yielded and actor.response_markers==["bow_begin","bow_settled","yielded"] and not actor.complete_review,def.model+" exact native yield markers, no arbitrary capture")
     check(await walk(owner,Vector3(0.,0.,1.55)),def.model+" actual owner physically approaches source head")
     check(not actor.use_talisman_review(owner,lease,live) and not actor.use_talisman_review(owner,RefCounted.new(),disposable_game),def.model+" live wallet/wrong lease denied")
     disposable_game.marty_disturbance.restore_row(1,{"stage":1,"has_talisman":false})
     check(not actor.use_talisman_review(owner,lease,disposable_game),def.model+" actual detached owner without device denied")
     disposable_game.marty_disturbance.restore_row(1,{"stage":1,"has_talisman":true})
     if def.model=="stiffles":check(await verify_real_device_cancel(),"actual owner returns from native cancellation with restored detached device")
     var started:bool=actor.use_talisman_review(owner,lease,disposable_game)
     check(started and is_instance_valid(actor.device_visual),def.model+" personally held original device actual scene visible")
     if started:
      await complete_attack()
      check(actor.complete_review and actor.response_markers==["connection","breath_peak","review_seal","review_finish"] and disposable_game.marty_disturbance.row(1).stabilized_ids.is_empty(),def.model+" native last marker without any granted capture")
      check(not actor.use_talisman_review(owner,lease,disposable_game),def.model+" no duplicate device completion")
   check(live.wallet_save()==baseline,def.model+" no actual live wallet/checkpoint effects")
   actor.abort_review()
  actor.queue_free();scope.players.clear();owner.queue_free();await frames(8)
 await finish()

func finish()->void:
 print("HULI ACTUAL INCOMING ROSTER SUMMARY ",good,"/",good+bad)
 if is_instance_valid(disposable_game):disposable_game.free();disposable_game=null
 if is_instance_valid(actor):actor.abort_review()
 if is_instance_valid(scope):scope.queue_free()
 owner=null;passive=null;actor=null;scope=null;floor_body=null;space=null;lease=null
 _finish_exit.call_deferred(int(bad>0))
