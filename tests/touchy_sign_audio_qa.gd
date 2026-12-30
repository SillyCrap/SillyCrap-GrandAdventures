extends SceneTree
## Focused actual touchy-sign lifecycle and 3D Sfx pool, no art/world startup.
const SIGN = preload("res://scripts/props/touchy_sign.gd")
class Target extends Node3D:
	var roster_dormant := false
	var smacks := 0
	func flattened(_secs: float) -> void: smacks += 1
var passed := 0
var failed := 0
func _initialize() -> void: _run.call_deferred()
func check(ok: bool, what: String) -> void:
	if ok: passed+=1;print("PASS ",what)
	else: failed+=1;push_error("FAIL "+what)
func wait_frames(n:int) -> void:
	for i in n: await physics_frame
func _run() -> void:
	var sfx = root.get_node("Sfx")
	var world := Node3D.new();root.add_child(world);current_scene=world
	var floor := StaticBody3D.new();var shape:=CollisionShape3D.new();var box:=BoxShape3D.new();box.size=Vector3(60,1,60);shape.shape=box;shape.position.y=-.5;floor.add_child(shape);world.add_child(floor)
	var sign_=SIGN.new();sign_.build(Node3D.new(),Node3D.new(),Node3D.new());world.add_child(sign_)
	sign_.position=Vector3(4,0,4);sign_.rotation.y=.43
	var target:=Target.new();world.add_child(target);target.add_to_group("pet");target.position=sign_.to_global(Vector3(0,.1,2.4))
	var received := []
	sign_.smacked.connect(func(p):received.append(p))
	await wait_frames(3)
	for i in 2:
		sign_.knock(Vector3.INF,Vector3.FORWARD,false)
		await wait_frames(16)
	check(sign_.state=="stands" and target.smacks==0 and received.is_empty(),"first two knocks don't flatten/bonk")
	var index:int=sfx.next
	sign_.knock(Vector3.INF,Vector3.FORWARD,false)
	await wait_frames(12)
	var creaks:=0
	for p in sfx.pool:
		if is_instance_valid(p.stream) and p.stream.resource_path==(SIGN.SIGN_CREAK if ResourceLoader.exists(SIGN.SIGN_CREAK) else SIGN.WOOD_CREAK[0]) and p.volume_db==-9.:
			creaks+=1;check(p.global_position.distance_to(sign_.to_global(Vector3(0,.65,0)))<.01 and p.max_distance==13. and p.volume_db==-9.,"wood strain at physical post")
	check(creaks==1 and sign_.state=="looks","one recorded windup, no frame-repeat")
	var n=0
	while sign_.state!="lies" and n<120:
		await physics_frame;n+=1
	# physics_frame is emitted before _physics_process; wait one frame if needed.
	check(sign_.state=="lies" and target.smacks==1 and received.size()==1 and received[0].has(target),"native third hit flattens player once")
	var impact=sfx.pool[posmod(sfx.next-2,sfx.pool.size())]
	var squash=sfx.pool[posmod(sfx.next-1,sfx.pool.size())]
	var landed:Vector3=sign_.to_global(Basis(Vector3.UP,sign_._to)*Basis(Vector3.RIGHT,sign_._flat)*sign_._middle)
	check(is_instance_valid(impact.stream) and (impact.stream.resource_path==SIGN.WOOD_IMPACT or impact.stream is AudioStreamWAV) and impact.global_position.distance_to(landed)<.01 and impact.volume_db==-6. and impact.max_distance==15.,"wood bonk only at landed board")
	check(squash.stream.resource_path.begins_with("res://assets/sfx/squish") and squash.global_position.distance_to(landed)<.01 and squash.volume_db==-12.,"quieter squash at same physical contact")
	index=sfx.next;await wait_frames(15)
	check(sfx.next==index and target.smacks==1,"no duplicate sound or damage while lying")
	await wait_frames(85)
	check(sign_.state=="stands" and sign_.hits==0,"existing rise resets sign")
	var rise:=0
	for p in sfx.pool:
		if is_instance_valid(p.stream) and p.stream.resource_path==(SIGN.SIGN_CREAK if ResourceLoader.exists(SIGN.SIGN_CREAK) else SIGN.WOOD_CREAK[1]) and p.volume_db==-14.: rise+=1;check(p.volume_db==-14. and p.max_distance==13.,"gentle return creak")
	check(rise==1,"return sound fires once")
	target.position=Vector3(20,0,20)
	for i in 3:
		sign_.knock(Vector3.INF,Vector3.FORWARD,false)
		if i<2:await wait_frames(16)
	n=0
	while sign_.state!="lies" and n<120:
		await physics_frame;n+=1
	check(received.size()==2 and received[1].is_empty() and target.smacks==1,"miss doesn't hit a player")
	var miss=sfx.pool[posmod(sfx.next-1,sfx.pool.size())]
	check(miss.stream.resource_path.begins_with("res://assets/sfx/thud") and miss.volume_db==-13.,"miss gets softer ground thump; no player bonk")
	world.queue_free();await process_frame
	for p in sfx.pool:p.stop();p.stream=null
	await create_timer(2.0).timeout
	print("TOUCHY SIGN AUDIO SUMMARY ",passed,"/",passed+failed)
	quit(1 if failed else 0)
