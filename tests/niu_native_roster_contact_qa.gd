extends "res://tests/niu_native_battle_review_qa.gd"
## Actual original Pet roster models and mapped actions against copied-site
## native boss; not generic get_hit, no synthetic accepted damage or receipts.
class RosterMain extends MainScope:
	var folk
	func local_split_menu_mode()->bool:return false
func hero(def:Dictionary,slot:int,at:Vector3):
	var p=load("res://scripts/pet.gd").new()
	p.setup(def,"p%d_"%slot);p.controlled=true;p.forced={"move":Vector3.ZERO}
	main.add_child(p);p.global_position=at;p.velocity=Vector3.ZERO
	var seat=Seat.new();seat.slot=slot;seat.pet=p;main.players.append(seat)
	return p
func action_contact(p)->bool:
	var before:int=actor.snapshot().actual_pet_contacts
	var far:float=2.8 if p.who in ["stiffles","larry","super_slug"] else 1.3
	if not await go(p,floor_here(far),.20):return false
	await frames(12)
	for i in range(400):
		if actor.snapshot().actual_pet_contacts>before:
			p.forced={"move":Vector3.ZERO};await frames(4);return true
		var delta:Vector3=(actor.global_position-p.global_position).slide(Vector3.UP)
		var distance:float=delta.length();var aim:Vector3=delta.normalized()
		var move:Vector3=aim
		var press=false;var held=false
		if p.who=="larry":
			press=not p.scooting and i%17==0;held=true
		elif p.who=="stiffles":
			press=i%36==0;held=i%36<24
		elif p.who=="super_slug":
			press=i%47==0
		elif p.who=="casey":
			press=p._casey_arc<0. and p.power_t>=p._casey_ready and distance<1.65 and i%4==0
			if distance<1.25:move=Vector3.ZERO
		elif p.who=="carl":
			if not p.moves.clip.is_empty():move=Vector3.ZERO
			elif distance<1.45 and p.power_t>=p.moves.next_attack:
				move=-aim;press=p.facing.dot(-aim)>.6
		elif not p.moves.clip.is_empty():move=Vector3.ZERO
		elif p.power_t>=p.moves.next_attack and distance<1.40:
			press=true
			if p.who!="alf":move=Vector3.ZERO if p.facing.dot(aim)>.85 else aim
		if p.who=="carl" and distance>1.65:move=aim
		p.forced={"move":move,"action":press,"action_held":held,"sprint":false}
		await physics_frame
		if i%80==0:print("ROSTER TRACE ",p.who," frame=",i," gap=",distance," move=",p.moves.clip," kind=",p.snow_ram_kind," epoch=",p.snow_ram_epoch," actual=",actor.snapshot().actual_pet_contacts)
	p.forced={"move":Vector3.ZERO};return false
func run()->void:
	seed(42);game=root.get_node("Game")
	ACTOR=load("res://scripts/story/niu_native_battle_review.gd");SITE=load("res://scripts/story/niu_mirror_lantern_site.gd");SEQUENCE=load("res://scripts/story/niu_capture_battle_sequence.gd")
	main=RosterMain.new();main.name="Main";root.add_child(main);current_scene=main
	main.add_to_group("stiffles_graphics_host")
	site=SITE.new();main.add_child(site);site.position=Vector3(1800.,50.,1800.);main.level=site
	if not check(site.build(),"actual copied Lantern geometry"):await finish();return
	await frames(3)
	var roster=load("res://scripts/characters.gd");var defs:Array=roster.STARTERS.duplicate(true);defs.append(roster.SLUG.duplicate(true))
	for def in defs:
		if not OS.get_environment("NIU_ROSTER_MODEL").is_empty() and OS.get_environment("NIU_ROSTER_MODEL")!=def.model:continue
		print("NIU ROSTER START ",def.model)
		var p=hero(def,1,floor_here(3.1)+Vector3.UP*.25)
		await frames(45)
		var lease=RefCounted.new();var auth=func(o,t):return o==p and t==lease and main.player(1).pet==p
		game.marty_disturbance.restore_row(1,{"stage":2,"has_talisman":true})
		var before=economy()
		actor=ACTOR.new();site.add_child(actor);actor.global_position=floor_here(0.)+Vector3.UP*.05
		var mounted=check(actor.setup_review(main,p,1,lease,auth,site.native_ground,2,1.8,2.2),def.model+" real solo native body and exact owner lease")
		if mounted:
			await frames(9)
			check(p.is_on_floor() and is_instance_valid(p.model),def.model+" actual grounded original rig")
			check(not actor.accept_player_ram(p,Vector3.FORWARD,1.0,p.snow_ram_epoch),def.model+" passive proximity / inactive epoch refuses")
			var hit1=check(await action_contact(p),def.model+" first actual mapped native attack contact")
			if hit1:
				check(actor.snapshot().actual_pet_contacts==1 and actor.snapshot().role=="recoil",def.model+" genuine single contact starts authored recoil")
				check(not actor.accept_player_ram(p,p.facing,1.0,p.snow_ram_epoch),def.model+" stale/duplicate native attack denied")
				await wait_role_empty();await frames(30)
				var hit2=check(await action_contact(p),def.model+" second distinct actual mapped native attack")
				if hit2:
					await wait_role_empty()
					check(actor.snapshot().sequence.phase==SEQUENCE.Phase.YIELDED and actor.snapshot().actual_pet_contacts==2,def.model+" genuine native yielded hold")
					check(await go(p,floor_here(2.2),.22),def.model+" owner walks within actual native device reach")
					check(actor.use_talisman_review(p),def.model+" deliberate owned device stabilizes actual native source")
					await wait_role_empty()
					check(actor.snapshot().sequence.complete_review and not game.marty_disturbance.has_stabilized_niu(1),def.model+" final genuine native marker but live campaign no receipt")
			check(before==economy(),def.model+" no capture/reward/checkpoint")
			actor.abort_review()
		actor.queue_free();main.players.clear();p.queue_free();await process_frame;await frames(8)
	await finish()
