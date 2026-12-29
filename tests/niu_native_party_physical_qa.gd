extends "res://tests/niu_native_roster_contact_qa.gd"
## Real original weighted source Niu Hu and actual distinct native hero
## rigs/mapped controls in actual copied Lantern arena. Detached review
## only; no network membership authority or live wallet receipt.
func _initialize():create_timer(200.).timeout.connect(quit.bind(2));run.call_deferred()
func run():
 seed(42);game=root.get_node("Game")
 ACTOR=load("res://scripts/story/niu_native_party_battle_review.gd");SITE=load("res://scripts/story/niu_mirror_lantern_site.gd");SEQUENCE=load("res://scripts/story/niu_capture_battle_sequence.gd")
 if not check(ACTOR!=null and ACTOR.can_instantiate(),"detached native party actor parses"):quit(1);return
 main=RosterMain.new();main.name="Main";root.add_child(main);current_scene=main;main.add_to_group("stiffles_graphics_host")
 site=SITE.new();main.add_child(site);site.position=Vector3(1800.,50.,1800.);main.level=site
 if not check(site.build(),"actual copied original Lantern geometry"):await finish();return
 await frames(3)
 var roster=load("res://scripts/characters.gd")
 var p1=hero(roster.named("Stiffles"),1,floor_here(3.2,1.3)+Vector3.UP*.25)
 var p2=hero(roster.named("Larry"),2,floor_here(3.2,-1.3)+Vector3.UP*.25)
 var idle=hero(roster.named("Carl"),3,floor_here(-3.65,1.8)+Vector3.UP*.25)
 var outsider=hero(roster.named("Alf"),4,floor_here(2.95,3.2)+Vector3.UP*.25)
 await frames(40)
 if not check([p1,p2,idle,outsider].all(func(p):return p.is_on_floor() and is_instance_valid(p.model)),"four actual distinct native Pet rigs and grounded body fits"):await finish();return
 var lease=RefCounted.new();var membership={1:p1,2:p2,3:idle}
 var auth=func(p,t):return p==p1 and t==lease and main.player(1).pet==p1
 var members=func(p,slot,t):return t==lease and membership.get(slot)==p and main.player(slot).pet==p
 for slot in [1,2,3]:game.marty_disturbance.restore_row(slot,{"stage":2,"has_talisman":true})
 var before=economy();var wallets=game.wallet_save()
 actor=ACTOR.new();site.add_child(actor);actor.global_position=floor_here(0.)+Vector3.UP*.05
 if not check(actor.setup_detached_party_review(main,p1,1,lease,auth,members,site.native_ground,2,2.35,2.2),"actual original weighted rig/native party sequence and primary lease"):await finish();return
 check(actor.add_actual_member(p2,2,lease) and actor.add_actual_member(idle,3,lease) and not actor.add_actual_member(outsider,4,lease),"actual current two additional bodies, ordinary outsider denied")
 membership[4]=outsider
 check(not actor.add_actual_member(outsider,4,lease),"current otherwise-authorized physical body without owned Talisman cannot enroll")
 membership.erase(4)
 check(not actor.accept_player_ram(idle,Vector3.FORWARD,1.0,idle.snow_ram_epoch) and not actor.accept_player_ram(outsider,Vector3.FORWARD,1.0,outsider.snow_ram_epoch),"no mapped native body action from idle/outsider, no fake damage")
 var poses=await go(p1,floor_here(1.65,1.),.18) and await go(p2,floor_here(1.65,-1.),.18) and await go(outsider,floor_here(.7,1.8),.20)
 if not check(poses,"actual physical two members and outsider near original paw stamp"):await finish();return
 var hp1=p1.get_injury_health(actor.HEALTH_SOURCE);var hp2=p2.get_injury_health(actor.HEALTH_SOURCE);var outside_hp=outsider.get_injury_health(actor.HEALTH_SOURCE)
 check(actor.begin_attack_review(),"actual original authored party stamp begins")
 for i in 180:
  if actor.motion.is_empty():break
  await physics_frame
 print("NIU PARTY ACTUAL STAMP ",actor.member_strikes," health ",actor.party_health," positions ",p1.global_position," / ",p2.global_position," outsider ",outsider.global_position)
 check(p1.get_injury_health(actor.HEALTH_SOURCE)==hp1-1 and p2.get_injury_health(actor.HEALTH_SOURCE)==hp2-1 and int(actor.member_strikes.get(1,0))==1 and int(actor.member_strikes.get(2,0))==1,"actual same authored weighted stamp physically hits each overlapping member once")
 check(outsider.get_injury_health(actor.HEALTH_SOURCE)==outside_hp and not actor.member_strikes.has(4),"actual nonmember physical overlap has no boss injury")
 check(await go(p2,floor_here(2.7,3.4),.22) and await go(outsider,floor_here(3.4,3.8),.22),"actual members separate for distinct native attacks")
 if not check(await action_contact(p1),"actual Stiffles real mapped charge contact owns primary contribution"):await finish();return
 check(actor.contribution.contributions(1)==1 and actor.contribution.contributions(2)==0 and actor.contribution.contributions(3)==0,"actual primary distinct native contribution only")
 await wait_role_empty();await frames(20)
 check(await go(p1,floor_here(2.8,-3.6),.22),"actual primary clears real secondary attack lane")
 if not check(await action_contact(p2),"actual Larry real mapped scoot contact owns secondary contribution"):await finish();return
 await wait_role_empty();check(actor.member_contacts=={1:1,2:1} and actor.snapshot().sequence.phase==SEQUENCE.Phase.YIELDED and actor.contribution.contributions(2)==1 and actor.contribution.contributions(3)==0,"actual distinct Stiffles and Larry native contributions cause genuine original bow, idle no credit")
 if not check(await go(p2,floor_here(2.2),.22) and actor.use_talisman_review(p2),"actual secondary owned person physically reaches and uses original native Talisman after genuine yield"):await finish();return
 await wait_role_empty()
 check(actor.snapshot().sequence.complete_review and actor.qualified==[1,2],"native final marker qualifies two actual contributors, not passive or outsider")
 var t1=actor.contribution.sealed_for(p1,1,lease);var t2=actor.contribution.sealed_for(p2,2,lease)
 check(t1!=null and t2!=null and t1!=t2 and actor.contribution.sealed_for(idle,3,lease)==null and actor.contribution.sealed_for(outsider,4,lease)==null,"independent native source marker tokens only actual qualified member bodies")
 check(not actor.contribution.consume(p1,1,lease,t2,actor.generation) and actor.contribution.consume(p1,1,lease,t1,actor.generation) and not actor.contribution.consume(p1,1,lease,t1,actor.generation),"wrong token rejected and own marker witness one-use")
 check(actor.remove_actual_member(p2,2,lease) and not actor.contribution.consume(p2,2,lease,t2,actor.generation),"actual departing member old token invalidated")
 check(game.wallet_save()==wallets and economy()==before and range(1,5).all(func(n):return not game.marty_disturbance.has_stabilized_niu(n)),"entire live Game untouched; detached actual party review no persistent receipt")
 actor.abort_review();await frames(3)
 check(p1.get_injury_health(actor.HEALTH_SOURCE)==3 and p2.get_injury_health(actor.HEALTH_SOURCE)==3 and not actor.active,"actual private party revocation clears transient native source injuries")
 await finish()
