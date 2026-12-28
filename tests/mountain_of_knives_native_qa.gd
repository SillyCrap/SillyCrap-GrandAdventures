extends SceneTree
## Native real authored scene, physics capsule, timed active hazard overlaps,
## walking crossings, earned fan receipt. No campaign player or inventory claim.
const SCENE=preload("res://dungeons/mountain_of_knives.tscn")
const POLICY=preload("res://scripts/dungeons/dungeon_entry_policy.gd")
var hall:Node3D
var p:CharacterBody3D
var checks:=0
var failures:=0
var receipts:Array=[]
var blade_hits:=0
var wind_frames:=0
var falls:=0
var total_walk:=0.
var last_position:=Vector3.INF
class Hero extends CharacterBody3D:
	var drive:=Vector3.ZERO
	var push:=Vector3.ZERO
	var last_interact_t:=1.
	func _physics_process(dt:float)->void:
		velocity.x=drive.x*4.+push.x;velocity.z=drive.z*4.+push.z;velocity.y-=9.8*dt
		move_and_slide()
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1
	if ok:print("PASS ",label)
	else:failures+=1;push_error("FAIL "+label)
func tick()->void:
	await physics_frame
	if hall==null or p==null:return
	if last_position.is_finite() and last_position.distance_to(p.global_position)<.40:total_walk+=last_position.distance_to(p.global_position)
	last_position=p.global_position
	var answer:Dictionary=hall.observe_actor(1,p)
	p.push=answer.get("push_velocity",Vector3.ZERO)
	if p.push.length()>0.1:wind_frames+=1
	var blade:Variant=hall.hazard_recovery_position(1,p)
	var fall:Variant=hall.fall_recovery_position(1,p)
	if blade is Vector3:
		blade_hits+=1
		var pad:Dictionary=POLICY.inspect_landing(hall.get_node("EntryMarker"),[p.get_rid()])
		check(not pad.is_empty() and pad.floor.distance_to(blade)<.12,"real blade hazard floor recovery checked")
		if not pad.is_empty():p.global_position=pad.floor+Vector3.UP*.05;p.velocity=Vector3.ZERO;p.drive=Vector3.ZERO;p.push=Vector3.ZERO
	elif fall is Vector3:
		falls+=1
		var marker:Node3D=hall.get_node("FirstRefuge") if fall.distance_to(hall.get_node("FirstRefuge").global_position)<.15 else hall.get_node("EntryMarker")
		var pad:Dictionary=POLICY.inspect_landing(marker,[p.get_rid()])
		check(not pad.is_empty() and pad.floor.distance_to(fall)<.12,"actual ravine fall recovery checked native floor")
		if not pad.is_empty():p.global_position=pad.floor+Vector3.UP*.05;p.velocity=Vector3.ZERO;p.drive=Vector3.ZERO;p.push=Vector3.ZERO
func ticks(n:int)->void:
	for i in range(n):await tick()
func walk(x:float,z:float,max_ticks:=600)->bool:
	var target:=hall.to_global(Vector3(x,0.,z))
	for i in range(max_ticks):
		var d:=target-p.global_position;d.y=0.
		if d.length()<.07:
			p.drive=Vector3.ZERO;await ticks(2);return true
		p.drive=d.normalized();await tick()
	p.drive=Vector3.ZERO;return false
func wait_phase(name:String,target:String)->void:
	for i in range(1200):
		if str(hall.call(name))==target:return
		await tick()
func run()->void:
	hall=SCENE.instantiate();root.add_child(hall)
	hall.connect("dungeon_finished",func(seat:int,receipt:String):receipts.append([seat,receipt]))
	p=Hero.new();root.add_child(p);p.collision_layer=8;p.collision_mask=1;p.position=hall.entry_position()+Vector3.UP*.05
	var col:=CollisionShape3D.new();var shape:=CapsuleShape3D.new();shape.radius=.32;shape.height=1.25;col.shape=shape;col.position.y=.64;p.add_child(col)
	check(hall.begin(1),"auth owner accepted")
	check(not hall.begin(2),"other seat cannot acquire active challenge")
	await ticks(12)
	check(p.is_on_floor(),"actual entry on native floor")
	check(not POLICY.inspect_landing(hall.get_node("EntryMarker"),[p.get_rid()]).is_empty(),"real entry conservative pad clearance")
	check(not POLICY.inspect_landing(hall.get_node("FirstRefuge"),[p.get_rid()]).is_empty(),"real safe refuge physical pad clearance")
	check(hall.interact(2,p)=="" and hall.interact(1,p)=="","no foreign seat or premature fan receipt")
	check(await walk(0.,8.),"native approach to first timed crossing")
	await wait_phase("blade_phase","warning")
	check(hall.blade_phase()=="warning","visibly telegraphed warning before actual danger")
	await wait_phase("blade_phase","danger")
	# Move physically toward center timed to meet actual sweeping carriage.
	var old_hits:=blade_hits
	p.drive=Vector3(0.,0.,1.)
	for i in range(165):
		if blade_hits>old_hits:break
		await tick()
	p.drive=Vector3.ZERO;await ticks(6)
	check(blade_hits==old_hits+1,"native actual moving blade contact detected")
	check(p.global_position.distance_to(hall.entry_position())<.25,"blade failure recovered to actual entry, no reward")
	check(receipts.is_empty(),"failed hazard cannot award fan")
	check(await walk(0.,8.),"walk to first timed crossing again")
	await wait_phase("blade_phase","danger");await wait_phase("blade_phase","safe")
	check(await walk(0.,17.5),"native safe-window first bridge crossed")
	check(await walk(0.,23.8),"native ledge walk to second crossing")
	await wait_phase("wind_phase","danger");await wait_phase("wind_phase","safe")
	check(await walk(0.,29.),"native walk to wind region center")
	# Stay in active wind overlap; actual host path applies side velocity.
	var prevfalls:=falls;var wind_before:=wind_frames
	await wait_phase("wind_phase","warning")
	check(hall.wind_phase()=="warning","wind streamer warning window observed")
	await wait_phase("wind_phase","danger")
	for i in range(320):
		if falls>prevfalls:break
		await tick()
	check(wind_frames>wind_before,"actual native wind region supplied side push")
	check(falls==prevfalls+1 and p.global_position.distance_to(hall.get_node("FirstRefuge").global_position)<.30,"physical gust fall recovers to reached refuge")
	check(await walk(0.,23.8),"native retry from refuge")
	await wait_phase("wind_phase","danger");await wait_phase("wind_phase","safe")
	check(await walk(0.,36.),"native safe window reaches reward ledge")
	await ticks(125)
	check(await walk(0.,40.0),"native physically open gate shrine crossing")
	p.last_interact_t+=1
	check(hall.interact(1,p)=="mountain_jade_fan_preview","actual earned jade fan preview receipt")
	check(receipts==[[1,"mountain_jade_fan_preview"]],"exactly one owner preview receipt")
	p.last_interact_t+=1
	check(hall.interact(1,p)=="" and hall.interact(2,p)=="","no duplicate or foreign receipt")
	# Return across both native bridges during safe windows, no handholding.
	check(await walk(0.,35.8),"return through opened temple gate")
	await wait_phase("wind_phase","danger");await wait_phase("wind_phase","safe")
	check(await walk(0.,23.5),"physical safe return across wind bridge")
	check(await walk(0.,16.7),"walk refuge to first bridge")
	await wait_phase("blade_phase","danger");await wait_phase("blade_phase","safe")
	check(await walk(0.,7.6),"physical safe return across blade bridge")
	check(await walk(0.,1.6),"actual departure at original exit marker")
	check(hall.end(1),"authenticated owner releases puzzle")
	check(hall.begin(2),"fresh next seat can retry")
	check(hall.interact(2,p)=="","fresh visit has no automatic reward")
	print("Mountain of Knives native ",checks-failures,"/",checks," checks, measured body route ",snappedf(total_walk,.001),"m")
	quit(0 if failures==0 else 1)
