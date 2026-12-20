extends SceneTree
## Local independent spring rigs on two real controllable Pets.
func _initialize() -> void: call_deferred("run")
func check(ok: bool, msg: String) -> bool:
	if not ok:
		printerr("BELTON SPRING FAIL: ",msg)
		quit(1)
	return ok
func frames(n: int) -> void:
	for j in n:
		await physics_frame
		await process_frame
func run() -> void:
	var room:=Node3D.new()
	root.add_child(room)
	current_scene=room
	var floor:=StaticBody3D.new()
	var col:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3(32,1,120)
	col.shape=box
	col.position.y=-.5
	floor.add_child(col)
	room.add_child(floor)
	var seats:Array=[]
	for i in 2:
		var pet=load("res://scripts/pet.gd").new()
		pet.setup(Characters.named("Belton"),"p%d_"%(i+1))
		pet.controlled=true
		pet.global_position=Vector3(-3.0+i*6.0,0.11,-14.0)
		pet.facing=Vector3.BACK
		pet.forced={"move":Vector3.ZERO}
		room.add_child(pet)
		seats.append(pet)
	await frames(20)
	var a=seats[0]
	var b=seats[1]
	var springs:Array=[]
	for p in seats:
		var probe: Array = p.find_children("BeltonSecondarySpring","SkeletonModifier3D",true,false)
		if not check(probe.size()==1 and p.is_on_floor(),"spring missing or feet off floor"):return
		springs.append(probe[0])
	var a_col: Transform3D=a.col.transform
	var b_at: Vector3=b.global_position
	var detail_peak:=0.0
	var tail_peak:=0.0
	a.forced={"move":Vector3.BACK*.82}
	for k in 32:
		await frames(1)
		detail_peak=maxf(detail_peak,springs[0].offset.length())
		tail_peak=maxf(tail_peak,springs[0].tail_angle.length())
	a.forced={"move":Vector3.ZERO,"jump":true,"hold":true}
	await frames(7)
	a.forced={"move":Vector3.ZERO}
	var impact:=0.0
	for k in 104:
		await frames(1)
		if a.is_on_floor():impact=maxf(impact,springs[0].offset.length())
	if not check(detail_peak>.0015 and detail_peak<=.036 and impact>.003,"detail response or bounds"):return
	if not check(tail_peak>.035 and tail_peak<=.35 and springs[0].tail_angle.length()<.013,"tail swing or settling"):return
	if not check(springs[0].offset.length()<.007 and springs[1].offset.length()<.002
		and springs[1].tail_angle.length()<.002 and a.col.transform.is_equal_approx(a_col)
		and b.global_position.distance_to(b_at)<.01,"drift into stance, other seat or collider"):return
	print("BELTON SPRING PASS detail=",detail_peak," tail=",tail_peak," landing=",impact)
	quit()
