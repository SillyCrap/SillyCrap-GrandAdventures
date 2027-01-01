extends SceneTree
# Native production interior; fixture actors exercise movement and B edges.
# Does not substitute the actual full game Pet, or certify a world placement.
const HALL:=preload("res://dungeons/hall_of_mirrors.tscn")
class Walker extends CharacterBody3D:
	var controlled:=true
	var puppet:=false
	var last_interact_t:float=0.0
	var hall:Node3D
	var seat:int=1
	var result:String=""
	var travel:float=0.0
	func _physics_process(delta:float)->void:
		var before:=position
		var d:=Input.get_vector("left","right","back","forward")
		velocity=Vector3(d.x*5.0,velocity.y-18.0*delta,d.y*5.0)
		move_and_slide()
		travel+=Vector2(position.x-before.x,position.z-before.z).length()
		if Input.is_action_just_pressed("interact"):
			last_interact_t+=1.0;result=hall.interact(seat,self)
var hall:Node3D
var actor:Walker
var checks:int=0
var failures:int=0
var receipts:Array=[]
func _initialize()->void:call_deferred("_run")
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1
	print("PASS " if ok else "FAIL ",label)
func ticks(count:int)->void:
	for i:int in range(count):await physics_frame
func walk(x:float,z:float,label:String)->void:
	var goal:=Vector2(x,z)
	for i:int in range(1000):
		var here:=Vector2(actor.position.x,actor.position.z)
		var d:=goal-here
		if d.length()<0.10:break
		Input.action_release("left");Input.action_release("right");Input.action_release("back");Input.action_release("forward")
		if absf(d.x)>0.065:Input.action_press("right" if d.x>0 else "left",minf(1,absf(d.x)*5.0))
		if absf(d.y)>0.065:Input.action_press("forward" if d.y>0 else "back",minf(1,absf(d.y)*5.0))
		await physics_frame
	for action:String in ["left","right","back","forward"]:Input.action_release(action)
	await ticks(3)
	check(Vector2(actor.position.x,actor.position.z).distance_to(goal)<0.20 and actor.is_on_floor() and absf(actor.position.y)<0.15,label+" "+str(actor.position))
func press()->String:
	actor.result=""
	Input.action_press("interact");await ticks(2);Input.action_release("interact");await ticks(4)
	return actor.result
func _run()->void:
	for key:String in ["left","right","back","forward","interact"]:InputMap.add_action(key)
	hall=HALL.instantiate();root.add_child(hall);hall.dungeon_finished.connect(func(seat:int,receipt:String):receipts.append([seat,receipt]))
	await ticks(6)
	actor=Walker.new();actor.hall=hall;actor.collision_layer=2;actor.collision_mask=1
	var capsule:=CapsuleShape3D.new();capsule.radius=0.32;capsule.height=1.25
	var col:=CollisionShape3D.new();col.shape=capsule;col.position.y=0.625;actor.add_child(col)
	root.add_child(actor);actor.position=hall.entry_position()+Vector3.UP*0.04
	await ticks(12)
	check(actor.is_on_floor(),"authored EntryMarker grounded")
	var stats:Dictionary=hall.visual_batch_stats
	print("VISUAL BATCH ",stats)
	check(int(stats.instances_after)<int(stats.instances_before),"spatial material batches reduce actual mesh instances")
	check(int(stats.triangles_before)==int(stats.triangles_after),"visual batching preserves all triangle counts")
	check(hall.begin(1) and not hall.begin(2),"single owner acquired; second visitor busy")
	check(not hall._open and hall._lit==[false,false],"unsolved native optics and physical gate shut")
	var locked:=PhysicsRayQueryParameters3D.create(Vector3(0,1,27.3),Vector3(0,1,30),1)
	var lock_hit:=hall.get_world_3d().direct_space_state.intersect_ray(locked)
	check(not lock_hit.is_empty() and lock_hit.collider==hall._door,"closed doorway is real solid collision")
	check(hall.fall_recovery_position(1,actor)==null,"grounded actor is not relocated")
	hall.publish_interaction_hint(1,actor)
	check(preload("res://scripts/ui/context_interaction_offers.gd").choose(actor).is_empty(),"no mirror cue at distant chamber entry")
	check(await press()=="","entry position cannot rotate distant optics")
	await walk(0,9.8,"walk over first bridge to central mirror")
	actor.seat=2
	hall.publish_interaction_hint(2,actor)
	check(preload("res://scripts/ui/context_interaction_offers.gd").choose(actor).is_empty(),"non-owner sees no mirror cue")
	check(await press()=="","non-owner cannot manipulate actual nearby mirror");actor.seat=1
	hall.publish_interaction_hint(1,actor)
	check(preload("res://scripts/ui/context_interaction_offers.gd").choose(actor).get("verb","")=="Turn mirror","real owner sees actual mirror interact cue")
	check(await press()=="mirror_turned","first central mirror physical interaction")
	check(await press()=="mirror_turned","second central mirror physical interaction")
	check(not hall._open,"one correctly aligned mirror does not open gate")
	await walk(2.3,9.8,"walk around central plinth")
	await walk(2.3,12,"walk onto eastern bridge approach")
	await walk(6.0,12,"cross actual timber bridge to violet mirror")
	check(await press()=="mirror_turned" and await press()=="mirror_turned","two violet mirror B turns")
	await walk(6.0,14.1,"walk around violet plinth")
	await walk(8,14.1,"align with north timber bridge")
	await walk(8,20.8,"cross north timber bridge")
	check(await press()=="mirror_turned","north violet mirror B turn")
	check(hall._lit==[false,true] and not hall._open,"violet receiver lit alone; door remains locked")
	await walk(0,20.8,"walk to second gold mirror")
	check(await press()=="mirror_turned","north gold mirror B turn")
	check(hall._lit==[true,true] and hall._open,"both actual reflected ray chains open the real gate")
	await ticks(120)
	check(hall._door.position.y>5.0,"physical portcullis raised")
	check(hall.get_world_3d().direct_space_state.intersect_ray(locked).is_empty(),"raised portcullis leaves real clear passage")
	await walk(2.0,20.8,"around north gold plinth")
	await walk(2.0,26.8,"approach exit shrine")
	await walk(0,26.8,"align with real portcullis")
	await walk(0,30.0,"walk through opened physical gate into reward shrine")
	hall.publish_interaction_hint(1,actor)
	check(preload("res://scripts/ui/context_interaction_offers.gd").choose(actor).get("verb","")=="Collect jade fan","real open shrine displays tool pickup cue")
	check(await press()=="hall_mirror_optical_tool_preview","owner collects original modeled tool receipt")
	check(receipts==[[1,"hall_mirror_optical_tool_preview"]],"one owner receipt and no recipe")
	check(await press()=="" and receipts.size()==1,"no duplicate payout")
	await walk(0,26.8,"return through open gate")
	await walk(-2.0,26.8,"avoid central mirror pedestal")
	await walk(-2.0,20.8,"return around gold mirror")
	await walk(0,20.8,"align with central bridge")
	await walk(0,14.4,"return over central bridge")
	await walk(-2.0,14.4,"go around central plinth")
	await walk(-2.0,9.8,"return along central island")
	await walk(0,9.8,"align original bridge")
	await walk(0,1.6,"reach exit portal on real continuous floor")
	check(not hall.end(2) and hall.end(1) and hall.begin(2),"authorized exit releases and resets for next seat")
	await ticks(5)
	check(not hall._open and hall._lit==[false,false] and hall._tool.visible,"next visitor reset unsolved with tool restored")
	check(actor.travel>60.0,"continuous native movement over "+str(actor.travel)+"m")
	# Explicit fault injection after complete continuous route, not a shortcut.
	actor.position=Vector3(-2,-3,7)
	await ticks(2)
	check(hall.fall_recovery_position(1,actor)==null,"former owner cannot request recovery")
	check(hall.fall_recovery_position(2,actor)==hall.entry_position()+Vector3.UP*0.06,"current visitor fall yields checked arrival candidate")
	print("HALL NATIVE ",checks-failures,"/",checks)
	quit(1 if failures else 0)
