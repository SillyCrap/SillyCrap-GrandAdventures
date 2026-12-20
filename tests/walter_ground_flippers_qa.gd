extends SceneTree
## Actual gameplay Pet movement and original flight, with separate local rigs.
func _initialize() -> void: call_deferred("run")
func check(ok: bool, msg: String) -> bool:
	if not ok:
		printerr("WALTER FLOPPY WALK FAIL: ",msg)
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
	box.size=Vector3(34,1,120)
	col.shape=box
	col.position.y=-.5
	floor.add_child(col)
	room.add_child(floor)
	var seats:Array=[]
	for i in 2:
		var pet=load("res://scripts/pet.gd").new()
		pet.setup(Characters.named("Walter"),"p%d_"%(i+1))
		pet.controlled=true
		pet.position=Vector3(-3.0+i*6.0,0.10,-14.0)
		pet.facing=Vector3.BACK
		pet.forced={"move":Vector3.ZERO}
		room.add_child(pet)
		seats.append(pet)
	await frames(20)
	var a=seats[0]
	var b=seats[1]
	var mods:Array[Node]=[]
	for pet in seats:
		var m: Array=pet.find_children("WalterGroundFlippers","SkeletonModifier3D",true,false)
		if not check(m.size()==1 and pet.is_on_floor(),"separate grounded mod not installed"):return
		mods.append(m[0])
	var a_col: Transform3D=a.col.transform
	var wing_peak:=0.0
	var tip_peak:=0.0
	var changes:=0
	var previous:=0
	a.forced={"move":Vector3.BACK*.31}
	for j in 100:
		await frames(1)
		var state: Array=mods[0].angles
		if j>20:
			wing_peak=maxf(wing_peak,state[0].length())
			tip_peak=maxf(tip_peak,state[1].length())
			var both: float=state[0].z+state[2].z
			var sign_now:=1 if both>.035 else (-1 if both<-.035 else previous)
			if sign_now!=0 and sign_now!=previous:
				changes+=1
				previous=sign_now
		if not check(mods[1].angles[0].length()<.002,"flippers leak to other seat"):return
	if not check(a.cur_anim=="walk" and wing_peak>.08 and tip_peak>.05 and changes>=3,"both hinges must alternate on the waddle"):return
	a.forced={"move":Vector3.ZERO}
	await frames(45)
	if not check(mods[0].angles[0].length()<.025,"ground flippers did not settle"):return
	a.forced={"move":Vector3.ZERO,"jump":true,"hold":true}
	await frames(8)
	a.forced.jump=true
	await frames(8)
	if not check(a.cur_anim=="flap" and a.walter_flight>0.0 and mods[0].angles[0].length()<.002
			and b.walter_flight==0.0 and a.col.transform.is_equal_approx(a_col),"flight override / collision / other slot"):return
	print("WALTER FLOPPY WALK PASS shoulder=",wing_peak," tip=",tip_peak," alternations=",changes)
	quit()
