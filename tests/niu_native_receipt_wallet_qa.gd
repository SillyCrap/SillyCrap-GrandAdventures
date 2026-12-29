extends SceneTree
## Isolated real copied Lantern geometry, real Pet controller/slide,
## native source animation and original player injury paths. MainScope
## is not full Main, no campaign entry or immutable capture ownership.
var ACTOR:Script
var SITE:Script
var SEQUENCE:Script
class Seat extends RefCounted:
	var slot:int
	var pet
	var remote=false
	var leaving=false
class MainScope extends Node3D:
	var players:Array=[]
	var guest=false
	var net
	var state=1
	var in_cutscene=false
	var level
	var exploration_map
	func player(slot:int):
		for s in players:
			if s.slot==slot:return s
		return null
	func all_pets()->Array:return players.map(func(s):return s.pet)
	func menu_for(_slot:int):return null
	func is_playing()->bool:return true
	func impact(_at:Vector3,_f:float)->void:pass
	func _flash(_msg:String)->void:pass
var main:MainScope
var site:Node3D
var actor:Node3D
var game:Node
var checks=0
var failed=0
func _initialize():call_deferred("run")
func check(ok:bool,label:String)->bool:
	checks+=1
	if not ok:failed+=1
	print("NIU BATTLE NATIVE ",("PASS " if ok else "FAIL "),label);return ok
func frames(n:int)->void:
	for i in n:await physics_frame
func real_pet(slot:int,at:Vector3):
	var p=load("res://scripts/pet.gd").new()
	p.setup("stiffles","p%d_"%slot);p.controlled=true;p.forced={"move":Vector3.ZERO}
	main.add_child(p);p.global_position=at;p.velocity=Vector3.ZERO
	var seat=Seat.new();seat.slot=slot;seat.pet=p;main.players.append(seat)
	return p
func floor_here(z:float,x:float=0.)->Vector3:
	return site.to_global(Vector3(x,site.ground_y(x,z),z))
func go(p,at:Vector3,near=.20)->bool:
	var smallest=INF;var stalled=0
	for n in 480:
		var gap=(at-p.global_position).slide(Vector3.UP)
		if gap.length()<near:
			p.forced={"move":Vector3.ZERO};await frames(10);return true
		if gap.length()<smallest-.01:smallest=gap.length();stalled=0
		else:stalled+=1
		if stalled>100:
			print("NATIVE move stalled ",p.global_position," toward ",at);return false
		p.forced={"move":gap.normalized()*.55};await physics_frame
	return false
func wait_role_empty(n:int=180)->bool:
	for i in n:
		if actor.snapshot().role.is_empty():return true
		await physics_frame
	return actor.snapshot().role.is_empty()
func real_charge(p)->bool:
	var before:int=actor.snapshot().actual_pet_contacts
	if not await go(p,floor_here(2.75),.30):return false
	await frames(16)
	var aim=(actor.global_position-p.global_position).slide(Vector3.UP).normalized()
	p.forced={"move":aim,"action":true,"action_held":true}
	for i in 24:
		await physics_frame
		if actor.snapshot().actual_pet_contacts>before:break
	p.forced={"move":aim,"action_held":false}
	for i in 95:
		await physics_frame
		if actor.snapshot().actual_pet_contacts>before:
			p.forced={"move":Vector3.ZERO};await frames(4);return true
	p.forced={"move":Vector3.ZERO};print("REAL charge failed ",p.global_position," epoch ",p.snow_ram_epoch," kind ",p.snow_ram_kind," slide count ",p.get_slide_collision_count()," ",actor.snapshot());return false
func foreign_slide(p)->bool:
	var aim=(actor.global_position-p.global_position).slide(Vector3.UP).normalized()
	p.forced={"move":aim,"action":true,"action_held":true}
	var saw=false
	for i in 24:
		await physics_frame
		for k in p.get_slide_collision_count():
			if p.get_slide_collision(k).get_collider()==actor:saw=true
	p.forced={"move":aim,"action_held":false}
	for i in 95:
		await physics_frame
		for k in p.get_slide_collision_count():
			if p.get_slide_collision(k).get_collider()==actor:saw=true
		if saw:break
	p.forced={"move":Vector3.ZERO};await frames(8)
	return saw
func actual_overlap(p,origin:Vector3,radius:float)->bool:
	var q=PhysicsShapeQueryParameters3D.new();var shape=CylinderShape3D.new();shape.radius=radius;shape.height=.4;q.shape=shape;q.collision_mask=p.collision_layer;q.exclude=[site.native_ground.get_rid(),actor.get_rid()]
	q.transform=Transform3D(Basis.IDENTITY,origin+Vector3.UP*.2)
	for hit in p.get_world_3d().direct_space_state.intersect_shape(q,32):
		if hit.collider==p:return true
	return false
func find_breakaway_site(house:Node3D)->Vector3:
	var body=house.get_node_or_null("Body") as StaticBody3D
	if body==null:return Vector3.INF
	var shapes=body.find_children("*","CollisionShape3D",true,false)
	var space=site.get_world_3d().direct_space_state
	for dx_i:int in range(-20,21):
		for dz_i:int in range(-20,21):
			var xy=Vector2(float(dx_i)*.4,float(dz_i)*.4)
			if xy.length()<2. or xy.length()>8.:continue
			var at=house.global_position+Vector3(xy.x,0.,xy.y)
			var local=site.to_local(at);at.y=site.position.y+site.ground_y(local.x,local.z)
			var floor=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.5,at-Vector3.UP*.5,1))
			if floor.is_empty() or floor.collider!=site.native_ground or floor.normal.y<.98:continue
			var highest=floor.position.y;var support=true
			for i:int in 8:
				var angle=float(i)*TAU/8.
				var edge=floor.position+Vector3(cos(angle),0.,sin(angle))*1.912606
				var f=space.intersect_ray(PhysicsRayQueryParameters3D.create(edge+Vector3.UP*.5,edge-Vector3.UP*.5,1))
				if f.is_empty() or f.collider!=site.native_ground or f.normal.y<.96:support=false;break
				highest=maxf(highest,f.position.y)
			if not support or highest-floor.position.y>.09:continue
			var stance=PhysicsShapeQueryParameters3D.new();var cylinder=CylinderShape3D.new();cylinder.radius=1.912606;cylinder.height=2.009409;stance.shape=cylinder;stance.collision_mask=1|8|(1<<22)
			stance.transform=Transform3D(Basis.IDENTITY,Vector3(floor.position.x,highest+cylinder.height*.5+.018,floor.position.z))
			if not space.intersect_shape(stance,1).is_empty():continue
			var paw=floor.position+Vector3(.413,0.,.364)
			var pf=space.intersect_ray(PhysicsRayQueryParameters3D.create(paw+Vector3.UP*.3,paw-Vector3.UP*.3,1))
			if pf.is_empty() or pf.collider!=site.native_ground or absf(pf.position.y-floor.position.y)>.015:continue
			var q=PhysicsShapeQueryParameters3D.new();var wave=CylinderShape3D.new();wave.radius=3.8;wave.height=.4;q.shape=wave;q.collision_mask=1|8;q.exclude=[site.native_ground.get_rid()]
			q.transform=Transform3D(Basis.IDENTITY,pf.position+Vector3.UP*.2)
			var overlap=false
			for item in space.intersect_shape(q,32):
				if item.collider==body:overlap=true;break
			if not overlap:continue
			for collision in shapes:
				var target=collision.global_position
				var los=space.intersect_ray(PhysicsRayQueryParameters3D.create(pf.position+Vector3.UP*.22,Vector3(target.x,pf.position.y+.22,target.z),1|8,[site.native_ground.get_rid()]))
				if not los.is_empty() and los.collider==body:return floor.position
	return Vector3.INF
func economy()->Dictionary:
	var points=[]
	for i in range(1,6):points.append(game.checkpoint_for(i))
	return {"wallet":game.wallet_save(),"tarot":game.tarot_save(),"checkpoint":points}
func finish():
	if is_instance_valid(main):main.queue_free()
	await process_frame;await physics_frame;await process_frame
	SITE.LAND.old=Callable();SITE.LAND._land=null;SITE.LOWER._it=null
	print("NIU NATIVE RECEIPT WALLET SUMMARY ",checks-failed,"/",checks)
	quit(0 if failed==0 else 1)
func run():
	seed(42);game=root.get_node("Game")
	ACTOR=load("res://scripts/story/niu_native_battle_review.gd");SITE=load("res://scripts/story/niu_mirror_lantern_site.gd");SEQUENCE=load("res://scripts/story/niu_capture_battle_sequence.gd")
	main=MainScope.new();main.name="Main";root.add_child(main);current_scene=main
	site=SITE.new();main.add_child(site);site.position=Vector3(1800.,50.,1800.);main.level=site
	if not check(site.build(),"real source-derived mirrored Lantern geometry"):await finish();return
	await frames(3)
	var p=real_pet(1,floor_here(3.1)+Vector3.UP*.25)
	var p2=real_pet(2,floor_here(1.2,3.2)+Vector3.UP*.25)
	await frames(45)
	check(p.is_on_floor() and p2.is_on_floor(),"two real native Pet bodies on copied floor")
	var lease=RefCounted.new()
	var auth=func(o,token):return o==p and token==lease and main.player(1).pet==p
	game.marty_disturbance.restore_row(1,{"stage":2,"has_talisman":true})
	var before=economy()
	actor=ACTOR.new();site.add_child(actor);actor.global_position=floor_here(0.)+Vector3.UP*.05
	if not check(actor.setup_review(main,p,1,lease,auth,site.native_ground,2,1.8,2.2),"real new motion library, source body and exact owner lease"):await finish();return
	await frames(6)
	check(await go(p,floor_here(2.)) and await go(p2,floor_here(1.2,1.9)),"both actual pets physically approach only after source envelope admission")
	check(not actor.use_talisman_review(p) and not actor.use_talisman_review(p2),"owned device cannot stabilize unyielded beast; passive seat refused")
	check(not actor.accept_player_ram(p,Vector3.FORWARD,1.4,p.snow_ram_epoch),"no real active native ram slide, no contact")
	check(actor.begin_attack_review(),"actual authored source attack begins")
	await frames(35)
	check(actor.snapshot().role=="attack" and actor.snapshot().owner_hp==3 and actor._ring.visible,"visible native telegraph precedes all actual damage")
	for i in 100:
		if actor.snapshot().owner_hp==2:break
		await physics_frame
	print("NATIVE ATTACK SNAPSHOT ",actor.snapshot()," owner ",p.global_position," p2 ",p2.global_position)
	check(actor.snapshot().actual_beast_hits==1 and actor.snapshot().owner_hp==2 and p.get_injury_health(ACTOR.HEALTH_SOURCE)==2,"actual original paw stamp physical overlap injures real owner exactly once")
	check(actor.snapshot().real_stamp_gap<.025 and actor.snapshot().stamp_origin.is_finite(),"actual source weighted paw touchdown on native mirror floor")
	check(actual_overlap(p2,actor.snapshot().stamp_origin,1.8) and p2.get_injury_health(ACTOR.HEALTH_SOURCE)==3,"passive second real Pet physically intersects actual max wave volume but receives no injury")
	check(await wait_role_empty(),"actual authored attack completes")
	await frames(30)
	check(await go(p,floor_here(2.)),"real injured player physically returns to attack lane")
	check(actor.begin_attack_review(),"second actual attack for evasion")
	await frames(45)
	p.forced={"move":Vector3.ZERO,"jump":true,"jump_held":true}
	await frames(14)
	var y=p.global_position.y-floor_here(2.).y
	check(y>.5,"actual mapped Pet jump places body above ground-wave volume")
	p.forced={"move":Vector3.ZERO}
	check(await wait_role_empty(),"jump evade attack finishes")
	check(actor.snapshot().actual_beast_hits==1 and p.get_injury_health(ACTOR.HEALTH_SOURCE)==2,"actual airborne player avoids physical grounded stamp, no extra damage")
	await frames(50)
	check(await go(p,floor_here(2.)),"real player returns to native floor")
	var wall=StaticBody3D.new();wall.collision_layer=1;wall.collision_mask=0
	var col=CollisionShape3D.new();var w=BoxShape3D.new();w.size=Vector3(1.65,1.5,.12);col.shape=w;wall.add_child(col);site.add_child(wall);wall.global_position=floor_here(1.18,.17)+Vector3.UP*.7
	await frames(5)
	check(actor.begin_attack_review(),"actual attack with native external wall intervening")
	check(await wait_role_empty(),"wall attack finishes")
	check(actor.snapshot().actual_beast_hits==1 and p.get_injury_health(ACTOR.HEALTH_SOURCE)==2,"actual native line obstruction prevents stamp damage")
	wall.queue_free();await process_frame;await frames(4)
	check(await go(p,floor_here(4.4),.25),"owner physically leaves attack lane")
	check(await go(p2,floor_here(2.75),.26),"passive second seat physically takes charge approach")
	check(await foreign_slide(p2) and actor.snapshot().actual_pet_contacts==0,"actual second-seat mapped charge physically slides into body but does not accept an unrelated receipt")
	check(await go(p2,floor_here(1.2,3.2),.30),"second actor walks clear")
	check(await real_charge(p),"actual mapped Stiffles charge collides with native body")
	print("REAL RAM SNAPSHOT ",actor.snapshot())
	check(actor.snapshot().actual_pet_contacts==1 and actor.snapshot().role=="recoil","actual owner native slide starts authored recoil")
	check(not actor.accept_player_ram(p,p.facing,1.4,p.snow_ram_epoch),"duplicate/stale native ram receipt refused")
	check(not actor.use_talisman_review(p),"actual recoil does not allow early stabilization")
	check(await wait_role_empty(),"authored recoil physically plays to completion")
	check(await real_charge(p),"second distinct actual Stiffles mapped charge")
	check(actor.snapshot().actual_pet_contacts==2 and actor.snapshot().role=="yield","second actual native owner slide starts genuine yielded animation")
	check(not actor.use_talisman_review(p),"yield motion must finish before talisman")
	check(await wait_role_empty(),"actual yielded hold reached")
	check(actor.snapshot().sequence.phase==SEQUENCE.Phase.YIELDED,"host sequence awaits deliberate device")
	check(await go(p,floor_here(2.45),.18),"owner walks to real device reach")
	game.marty_disturbance.restore_row(1,{"stage":2,"has_talisman":false})
	check(not actor.use_talisman_review(p),"actual personal device entitlement required")
	game.marty_disturbance.restore_row(1,{"stage":2,"has_talisman":true})
	var device_wall=StaticBody3D.new();device_wall.collision_layer=1;device_wall.collision_mask=0
	var device_col=CollisionShape3D.new();var device_box=BoxShape3D.new();device_box.size=Vector3(1.55,1.5,.10);device_col.shape=device_box;device_wall.add_child(device_col);site.add_child(device_wall);device_wall.global_position=floor_here(1.3)+Vector3.UP*.7
	await frames(4)
	check(not actor.use_talisman_review(p),"actual wall prevents owned device reach/LOS to yielded beast")
	device_wall.queue_free();await process_frame;await frames(4)
	check(not actor.use_talisman_review(p2),"foreign player's device request denied")
	check(actor.use_talisman_review(p) and actor.snapshot().device_visible,"deliberate actual owned original device model on real yielded source")
	await frames(22)
	p.forced={"move":Vector3.BACK,"sprint":true};await frames(45)
	p.forced={"move":Vector3.ZERO}
	check(await wait_role_empty(),"native stabilization returns/finishes")
	print("STABILIZE INTERRUPT ",actor.snapshot()," distance ",p.global_position.distance_to(actor.global_position))
	check(actor.snapshot().sequence.phase==SEQUENCE.Phase.YIELDED and not actor.snapshot().sequence.complete_review and actor.sealed_receipt_for_disposable_fixture()==null,"walking out of real device reach interrupts before seal; no receipt")
	check(await go(p,floor_here(1.95),.20),"actual owner reapproaches on native feet")
	check(actor.use_talisman_review(p),"fresh genuine owned-device stabilization attempt")
	check(await wait_role_empty(),"all actual native stabilization motion markers completed")
	check(actor.snapshot().sequence.complete_review and not actor.snapshot().device_visible and not actor.snapshot().awarded,"finished physical review only; no actual capture award")
	check(not actor.use_talisman_review(p) and economy()==before,"no double action or wallet/Tarot/checkpoint mutation")
	# The only token comes from that completed real final marker. The
	# live campaign Game remains unchanged; actual Game wallet code is
	# exercised by an explicit detached/disposable instance.
	var token=actor.sealed_receipt_for_disposable_fixture()
	check(is_instance_valid(token),"actual completed native device marker issues one opaque personal review receipt")
	check(not game.marty_disturbance.record_verified_niu(actor,p,lease,token) and not game.marty_disturbance.has_stabilized_niu(1),"public campaign guard blocks live Game even with genuine completed native marker")
	check(not game.marty_disturbance.record_verified_niu_disposable_fixture(game,actor,p,lease,token),"live Game cannot masquerade as disposable fixture")
	var game_script=load("res://scripts/game.gd")
	var detached=game_script.new()
	detached.restore_wallets(game.wallet_save())
	var wrong=RefCounted.new()
	check(not detached.marty_disturbance.record_verified_niu_disposable_fixture(detached,actor,p2,lease,token),"actual unrelated second Pet cannot consume native receipt")
	check(not detached.marty_disturbance.record_verified_niu_disposable_fixture(detached,actor,p,wrong,token),"wrong actual realm lease cannot consume native receipt")
	check(not detached.marty_disturbance.record_verified_niu_disposable_fixture(detached,actor,p,lease,wrong),"arbitrary locally invented token cannot consume real receipt")
	check(not detached.marty_disturbance.has_stabilized_niu(1) and detached.marty_disturbance.row(1).has_talisman,"all false requests leave disposable owner device and progress unchanged")
	check(detached.marty_disturbance.record_verified_niu_disposable_fixture(detached,actor,p,lease,token),"verified exact live owner/lease/device/final marker records personal receipt in detached actual Game wallet only")
	check(detached.marty_disturbance.has_stabilized_niu(1) and not detached.marty_disturbance.has_stabilized_niu(2) and detached.marty_disturbance.row(1).stage==2 and detached.marty_disturbance.row(1).has_talisman,"Niu Hu-only owner receipt, original quest stage and permanent device intact")
	check(not detached.marty_disturbance.record_verified_niu_disposable_fixture(detached,actor,p,lease,token) and actor.sealed_receipt_for_disposable_fixture()==null,"single-use genuine marker token and no duplicate receipt")
	var serialized=JSON.parse_string(JSON.stringify(detached.wallet_save()))
	var loaded=game_script.new();loaded.restore_wallets(serialized)
	check(loaded.marty_disturbance.row(1)==detached.marty_disturbance.row(1) and not loaded.marty_disturbance.has_stabilized_niu(2),"actual Game wallet JSON save/restore preserves only owner's canonical receipt")
	check(loaded.gold_for(1)==game.gold_for(1) and loaded.honey_for(1)==game.honey_for(1) and loaded.jui_conversions.row(1)==game.jui_conversions.row(1),"actual wallet restore preserves currency and Jui independently")
	check(not game.marty_disturbance.has_stabilized_niu(1) and not game.marty_disturbance.has_stabilized_niu(2),"normal live Game remains unawarded after debug review and detached fixture")
	detached.free();loaded.free();actor.abort_review()
	check(not actor.snapshot().active and p.get_injury_health(ACTOR.HEALTH_SOURCE)==3 and p2.get_injury_health(ACTOR.HEALTH_SOURCE)==3,"review actor abort releases own transient injury and leaves passive seat unchanged")
	actor.queue_free();await process_frame;await frames(3)
	# Test actual breakaway only at a physically screened floor outside
	# the copied house and with real ring/body/LOS evidence. Source normal
	# town is never in the test. No arbitrary destruction call.
	var house=site.get_node("BoozeShop")
	var house_rid=house.get_node("Body").get_rid()
	var break_at=find_breakaway_site(house)
	print("NATIVE BREAKAWAY SURVEY ",break_at)
	check(break_at.is_finite(),"real copied source house wave-reachable from clear native terrain reserve")
	if break_at.is_finite():
		actor=ACTOR.new();site.add_child(actor);actor.global_position=break_at+Vector3.UP*.05
		if check(actor.setup_review(main,p,1,lease,auth,site.native_ground,2,3.8,2.2),"actual repeat source actor at certified copied house location"):
			await frames(5)
			check(actor.begin_attack_review(),"real authored source stamp near copied house")
			await frames(35)
			check(site.has_node("BoozeShop") and actor.snapshot().actual_breakaways==0,"telegraph/ordinary proximity cannot break copied house")
			check(await wait_role_empty(),"actual authored physical ground impact near house completes")
			await frames(8)
			check(actor.snapshot().actual_breakaways==1 and not site.has_node("BoozeShop") and site.has_node("MirrorBreakaway_BoozeShop"),"actual weighted impact and physical native overlap/LOS remove exactly copied house and create real breakaway")
			check(site.has_node("WestGate") and site.has_node("LanternSquare") and site.has_node("NoodleHouse") and not is_instance_valid(house),"unrelated source landmarks and central ground remain")
			check(actor.begin_attack_review() and await wait_role_empty(),"actual repeat stamp at same copied location")
			check(actor.snapshot().actual_breakaways==1,"removed copied source cannot duplicate breakaway")
			actor.abort_review()
		actor.queue_free();await process_frame;await frames(3)
	# Native actual lethal health route; this scope verifies Pet.die, not
	# campaign return/respawn, already separately proven in mirror Main.
	check(await go(p,floor_here(3.1),.22),"actual owner clears fresh source-envelope spawn reserve")
	actor=ACTOR.new();site.add_child(actor);actor.global_position=floor_here(0.)+Vector3.UP*.05
	if check(actor.setup_review(main,p,1,lease,auth,site.native_ground,2,1.8,2.2),"fresh actual source actor starts own independent review state"):
		await frames(6)
		check(await go(p,floor_here(2.),.22),"actual owner approaches after fresh actor source reserve admission")
		check(actor.snapshot().owner_hp==3 and actor.snapshot().actual_pet_contacts==0 and not actor.snapshot().device_visible,"fresh source attempt no leaked prior hit/held device")
		for hit in 3:
			if hit>0:
				await frames(25)
				check(await go(p,floor_here(2.),.22),"actual owner returns physically to native stamp lane")
			check(actor.begin_attack_review(),"actual authored stamp attack "+str(hit+1))
			for i in 120:
				if actor.snapshot().actual_beast_hits>hit:break
				await physics_frame
			check(actor.snapshot().actual_beast_hits==hit+1,"one real physical native injury per authored strike "+str(hit+1))
			if hit<2:check(await wait_role_empty(),"native attack recovers before next strike")
		check(actor.snapshot().owner_hp==0 and p.death_active and not actor.snapshot().active and not actor.snapshot().device_visible,"actual third physical source impact invokes native lethal Pet.die and aborts review actor")
		check(not p2.death_active and p2.get_injury_health(ACTOR.HEALTH_SOURCE)==3 and economy()==before,"lethal review leaves unrelated passive seat and all progression unchanged")
	await finish()
