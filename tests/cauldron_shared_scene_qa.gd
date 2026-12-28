extends SceneTree
const DUNGEON=preload("res://dungeons/cauldron_of_reincarnation.tscn")
var d:Node3D
var good:=0
var fail_count:=0
var receipts:Array=[]
class CapsuleProbe extends CharacterBody3D:
	var last_interact_t:=0.0
	var drive:=Vector3.ZERO
	func _physics_process(dt:float)->void:
		velocity.x=drive.x*5.;velocity.z=drive.z*5.
		velocity.y=-.1 if is_on_floor() else velocity.y-15.*dt
		move_and_slide()
func _initialize()->void:call_deferred("run")
func check(ok:bool,msg:String)->void:
	if ok:good+=1;print("PASS ",msg)
	else:fail_count+=1;push_error("FAIL "+msg)
func ticks(n:int)->void:
	for i in range(n):await physics_frame
func body(p:Vector3)->CapsuleProbe:
	var actor:=CapsuleProbe.new();root.add_child(actor)
	actor.collision_layer=2;actor.collision_mask=1
	var col:=CollisionShape3D.new();var shape:=CapsuleShape3D.new();shape.radius=.32;shape.height=1.2;col.shape=shape;col.position.y=.6;actor.add_child(col)
	actor.position=p
	return actor
func walk(actor:CapsuleProbe,x:float,z:float)->bool:
	for i in range(480):
		var delta:=Vector3(x,0,z)-actor.position;delta.y=0
		if delta.length()<.10:actor.drive=Vector3.ZERO;await ticks(3);return actor.is_on_floor()
		actor.drive=delta.normalized()
		await physics_frame
		if actor.position.y<-.8:break
	actor.drive=Vector3.ZERO
	return false
func run()->void:
	d=DUNGEON.instantiate();root.add_child(d)
	d.dungeon_finished.connect(func(slot:int,receipt:String):receipts.append([slot,receipt]))
	var p1:=body(Vector3(0,0.05,1.6))
	var p2:=body(Vector3(-1.8,0.05,2.7))
	var p3:=body(Vector3(1.8,0.05,2.7))
	await ticks(20)
	check(p1.is_on_floor() and p2.is_on_floor() and p3.is_on_floor(),"all native capsule probes grounded")
	check(d.begin_shared_group("scope"),"explicit shared group begins")
	check(not d.begin(1) and not d.begin_shared_group("other"),"exclusive or second group cannot overwrite active group")
	check(d.add_shared_member("scope",1,p1,101,true) and d.add_shared_member("scope",2,p2,102,true),"two authenticated room member tokens")
	check(not d.add_shared_member("scope",3,p1,103,true) and not d.add_shared_member("scope",2,p3,103,true),"same actor and occupied seat rejected")
	check(not d.shared_member_valid("wrong",1,p1,101) and not d.shared_member_valid("scope",1,p2,101) and not d.shared_member_valid("scope",1,p1,102),"exact key actor and token required")
	check(not d.end(1) and not d.abort_empty_shared_group("scope"),"exclusive end or occupied abort cannot reset group")
	for pt:Vector2 in [Vector2(0,6.5),Vector2(4.8,11.2),Vector2(4.9,13.),Vector2(9.8,13.)]:
		check(await walk(p1,pt.x,pt.y),"P1 real dry east bell route")
	p1.last_interact_t=1.
	check(d.interact(2,p1)=="" and d._step==0,"wrong seat cannot ring P1's real bell")
	check(d.interact(1,p1)=="bell_rung" and d._step==1,"P1 physical low east bell opens first shared channel")
	check(await walk(p2,0.,6.5),"P2 native shared center bell approach")
	p2.last_interact_t=1.
	check(d.interact(2,p2)=="bell_rung" and d._step==2,"same timestamp on independent P2 ring accepted")
	check(d.interact(1,p1)=="" and d._step==2,"old P1 timestamp cannot reset collective progress after P2")
	for pt:Vector2 in [Vector2(4.9,13),Vector2(4.8,11.2),Vector2(0,6.5),Vector2(-4.8,11.2),Vector2(-4.9,13),Vector2(-9.8,13)]:
		check(await walk(p1,pt.x,pt.y),"P1 actual physical route to final west bell")
	p1.last_interact_t=2.
	check(d.interact(1,p1)=="bell_rung" and d._opened,"collective valid sequence opens physical gate")
	await ticks(180)
	check(d._gate.position.y>4.45 and not d.shared_challenge_complete("scope"),"puzzle gate open but campaign still needs actual bound combat")
	for pt:Vector2 in [Vector2(-4.9,13),Vector2(-4.9,16.6),Vector2(-1.7,19.8),Vector2(0,25.4)]:
		check(await walk(p1,pt.x,pt.y),"native walk to visible real bell tool")
	p1.last_interact_t=3.
	check(d.interact(1,p1)=="" and d._tool.visible and receipts.is_empty(),"strict unbound guardian denies actual physical tool; nothing emitted")
	check(d.add_shared_member("scope",3,p3,103,false) and not d.shared_reward_eligible("scope",3,p3,103),"controller-declared spectator is never reward eligible")
	# The actual admitted spectator falls under gravity; wrong identity cannot
	# claim its recovery and only the validated room entry is provided.
	check(await walk(p3,2.25,2.0),"spectator native entry lip approach")
	p3.drive=Vector3.RIGHT
	for i in range(150):
		if p3.position.y < -1.05:break
		await physics_frame
	p3.drive=Vector3.ZERO
	check(p3.position.y< -1.0 and d.fall_recovery_position(1,p3)==null,"other seat cannot borrow actual falling actor recovery")
	var recovered:Variant=d.fall_recovery_position(3,p3)
	check(recovered is Vector3 and recovered.distance_to(d.entry_position()+Vector3.UP*.06)<.01,"own physics fall resolves only safe room entry without checkpoint write")
	check(not d.remove_shared_member("scope",1,p1,999),"wrong enter token cannot remove another seat")
	check(d.remove_shared_member("scope",1,p1,101) and d._opened and d._gate.position.y>4.45 and d._tool.visible,"first eligible member leaves, shared puzzle and other eligible tool stay")
	check(d.remove_shared_member("scope",2,p2,102) and d._opened and not d._tool.visible and d.shared_member_seats()==[3],"only spectator left: collective puzzle preserved, no eligible tool visible")
	check(d.add_shared_member("scope",1,p1,104,true) and d._tool.visible and d._opened,"same eligible actor re-enters group with new token, collective room retained")
	check(not d.shared_member_valid("scope",1,p1,101) and d.shared_member_valid("scope",1,p1,104),"old native entry token invalid")
	check(d.remove_shared_member("scope",1,p1,104) and d.remove_shared_member("scope",3,p3,103),"all members can independently leave")
	check(d.shared_group_key().is_empty() and d._step==0 and not d._opened and is_equal_approx(d._gate.position.y,1.8) and d._tool.visible,"only last departure resets authored room for next group")
	check(d.begin_shared_group("next") and d.abort_empty_shared_group("next") and d.shared_group_key().is_empty(),"empty failed admission only resets own group")
	check(receipts.is_empty(),"no preview, early departure, or unsupported combat grants")
	print("CAULDRON SHARED SCENE QA ",good,"/",good+fail_count)
	quit(1 if fail_count else 0)
