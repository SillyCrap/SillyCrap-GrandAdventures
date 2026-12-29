extends "res://tests/niu_native_battle_review_qa.gd"
## Real copied original region, original rig, real native body and controls.
## Telegraphed dimensional relocation isn't a charge, sprint or damage.
func approach(p,delta:Vector3,near:float=.20)->bool:
	var at=actor.global_position+delta
	var local=site.to_local(at);at.y=site.position.y+site.ground_y(local.x,local.z)
	return await go(p,at,near)
func dynamic_charge(p)->bool:
	var before:int=actor.snapshot().actual_pet_contacts
	var out:Vector3=(p.global_position-actor.global_position).slide(Vector3.UP).normalized()
	if out.length()<.5:out=Vector3.BACK
	if not await approach(p,out*2.85,.25):return false
	await frames(14)
	var aim:Vector3=(actor.global_position-p.global_position).slide(Vector3.UP).normalized()
	p.forced={"move":aim,"action":true,"action_held":true}
	for i in 24:await physics_frame
	p.forced={"move":aim,"action_held":false}
	for i in 110:
		await physics_frame
		if actor.snapshot().actual_pet_contacts>before:
			p.forced={"move":Vector3.ZERO};await frames(4);return true
	p.forced={"move":Vector3.ZERO};return false
func external_block(at:Vector3):
	var body=StaticBody3D.new();body.collision_layer=1;body.collision_mask=0
	var col=CollisionShape3D.new();var shape=BoxShape3D.new();shape.size=Vector3(.8,1.4,.8);col.shape=shape;body.add_child(col);site.add_child(body);body.global_position=at+Vector3.UP*.7
	return body
func run()->void:
	seed(42);game=root.get_node("Game")
	ACTOR=load("res://scripts/story/niu_native_battle_review.gd");SITE=load("res://scripts/story/niu_mirror_lantern_site.gd");SEQUENCE=load("res://scripts/story/niu_capture_battle_sequence.gd")
	main=MainScope.new();main.name="Main";root.add_child(main);current_scene=main
	site=SITE.new();main.add_child(site);site.position=Vector3(1800.,50.,1800.);main.level=site
	if not check(site.build(),"actual original Lantern mirror native terrain and structures"):await finish();return
	await frames(3)
	var p=real_pet(1,floor_here(5.8)+Vector3.UP*.25)
	var p2=real_pet(2,floor_here(-4.,-6.)+Vector3.UP*.25)
	await frames(45)
	var lease=RefCounted.new();var auth=func(o,t):return o==p and t==lease and main.player(1).pet==p
	game.marty_disturbance.restore_row(1,{"stage":2,"has_talisman":true});var before=economy()
	actor=ACTOR.new();site.add_child(actor);actor.global_position=site.arena_center.global_position+Vector3.UP*.05
	if not check(actor.setup_review(main,p,1,lease,auth,site.native_ground,6,2.35,2.5) and actor.set_review_render_mask(1<<10) and actor.enable_engaging_review(),"actual original actor and stronger six-contact native review setup"):await finish();return
	await frames(6)
	var initial=actor.global_position;var passive_initial=p2.global_position
	check(actor.begin_phase_step_review(),"actual native candidate with physically certified original source reserve")
	var phase=actor.phase_step
	if not phase.busy():await finish();return
	print("PHASE NATIVE FIRST ",phase.state())
	check(is_instance_valid(phase.origin_fx) and is_instance_valid(phase.target_fx) and phase.origin_fx.find_children("*","VisualInstance3D",true,false).all(func(n):return n.layers==(1<<10)) and phase.target_fx.find_children("*","VisualInstance3D",true,false).all(func(n):return n.layers==(1<<10)),"actual paired jade/magenta anticipation FX use exact private owner render layer")
	check(not actor.begin_attack_review(),"no actual attack until phase anticipation/arrival recovery completes")
	await frames(20)
	check(actor.global_position.distance_to(initial)<.001 and phase.busy() and not phase.moved,"visible anticipation before any body relocation")
	var block=external_block(phase.target);await frames(5)
	await frames(45)
	check(not phase.busy() and phase.cancelled==1 and phase.completed==0 and actor.global_position.distance_to(initial)<.001,"new genuine destination solid obstruction cancels rebase with no actor teleport")
	check(p.get_injury_health(ACTOR.HEALTH_SOURCE)==3 and p2.get_injury_health(ACTOR.HEALTH_SOURCE)==3,"blocked phase causes no damage")
	check(not actor.begin_phase_step_review(),"actual phase cooldown after cancelled warning")
	block.queue_free();await process_frame;await frames(175)
	check(actor.begin_phase_step_review(),"fresh physically certified phase after cooldown")
	if not phase.busy():await finish();return
	var target=phase.target;var source=actor.global_position
	await frames(35)
	check(actor.global_position.distance_to(source)<.001 and not phase.moved,"full visible warning retained before genuine transition")
	await frames(15)
	check(phase.moved and phase.completed==1 and actor.global_position.distance_to(target)<.015 and actor.global_position.distance_to(source)>1.8,"phase has actual source body relocated to exact certified native destination only after warning")
	var floor=actor._floor(actor.global_position)
	check(not floor.is_empty() and floor.collider==site.native_ground and actor.global_position.distance_to(floor.position)<.015,"actual relocated original actor grounded on correct native support")
	check(p.global_position.distance_to(actor.global_position)>=2.4 and p.get_injury_health(ACTOR.HEALTH_SOURCE)==3 and p2.global_position.distance_to(passive_initial)<.1,"no proximity-only damage, no owner overlap and passive seat unmoved")
	check(not actor.begin_attack_review(),"actual recovery protects owner from instant post-phase attack")
	await frames(25)
	check(not phase.busy() and not is_instance_valid(phase.origin_fx) and not is_instance_valid(phase.target_fx),"actual paired anticipation effects dissipate")
	# The relocated original body must still emit actual weighted planted
	# paw attack contacts and readable jump dodge, not damage by blink.
	var lane:Vector3=(p.global_position-actor.global_position).slide(Vector3.UP).normalized()*1.95
	check(await approach(p,lane,.20),"actual owner enters native relocated source strike lane")
	await frames(10)
	check(actor.begin_attack_review(),"actual genuine authored stamp after phase recovery")
	for i in 150:
		if actor.snapshot().actual_beast_hits==1:break
		await physics_frame
	check(actor.snapshot().actual_beast_hits==1 and actor.snapshot().real_stamp_gap<.025 and p.get_injury_health(ACTOR.HEALTH_SOURCE)==2,"relocated actual weighted paw impact genuinely injures only grounded owner")
	await wait_role_empty();await frames(30)
	check(await approach(p,lane,.20),"actual owner returns to same native strike lane")
	check(actor.begin_attack_review(),"actual second authored relocated stamp for jump evasion")
	await frames(45)
	p.forced={"move":Vector3.ZERO,"jump":true,"hold":true};await frames(14)
	var airborne=p.global_position.y-actor.global_position.y>.5
	p.forced={"move":Vector3.ZERO}
	check(airborne,"actual mapped character jump during readable authored warning")
	await wait_role_empty()
	check(actor.snapshot().actual_beast_hits==1 and p.get_injury_health(ACTOR.HEALTH_SOURCE)==2,"genuine airborne dodge avoids actual grounded stamp, no unavoidable hit")
	await frames(50)
	# Actual owner deliberately follows the relocated body. Six genuine
	# mapped contacts, real stance and native yielded/checkpoint guard.
	var alive=true
	for i in 6:
		if not await dynamic_charge(p):check(false,"strong native mapped attack "+str(i+1));alive=false;break
		check(actor.snapshot().actual_pet_contacts==i+1,"strong native mapped attack "+str(i+1))
		check(not actor.accept_player_ram(p,p.facing,1.4,p.snow_ram_epoch),"single physical gesture epoch "+str(i+1))
		await wait_role_empty();await frames(20)
		if i<5:check(actor.snapshot().sequence.remaining_review_contacts==5-i and actor.snapshot().sequence.phase==SEQUENCE.Phase.READY,"stronger native battle has remaining contacts and recovery "+str(i+1))
	if not alive:await finish();return
	check(actor.snapshot().sequence.phase==SEQUENCE.Phase.YIELDED,"six actual hits reach genuine authored yield, no direct grant")
	check(await approach(p,(p.global_position-actor.global_position).slide(Vector3.UP).normalized()*2.2,.18),"actual relocated owner physically reaches yielded native source")
	check(actor.use_talisman_review(p),"authentic personal device starts real source stabilizing motion")
	await wait_role_empty()
	check(actor.snapshot().sequence.complete_review and not game.marty_disturbance.has_stabilized_niu(1),"native stronger encounter reaches actual final marker, no live receipt")
	check(before==economy() and p2.get_injury_health(ACTOR.HEALTH_SOURCE)==3,"other owner, quest wallet and ordinary checkpoint unchanged")
	actor.abort_review();await frames(3)
	check(not phase.busy() and not is_instance_valid(phase.origin_fx) and not is_instance_valid(phase.target_fx),"actual native encounter abort clears phase state")
	await finish()
