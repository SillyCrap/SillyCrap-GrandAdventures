extends "res://tests/jui_contact_qa.gd"
## godot --headless --fixed-fps 60 -s tests/casey_footing_qa.gd
## Real Pet, local input, default Jolt collision, weighted bottom 15 mm of
## each hoof. All heights are world metres. The stage has no save or map.
var driver
var footing
var lip: Vector3
var wall_z := -9.0
var stage := ""
var samples: Array = []
const ANGLE := .11
const STEP := .105


func run():
	setup_stage()
	m.add_to_group("stiffles_graphics_host")
	var ramp := box(Vector3(9,.8,0),Vector3(6,.4,9))
	ramp.rotation.x = ANGLE
	box(Vector3(18,.5*STEP,-2),Vector3(6,STEP,4))
	box(Vector3(27,1.5,wall_z-.1),Vector3(6,3,.2))
	await spawn(Characters.named("Casey"))
	setup_feet()
	driver = p._casey_overdrive
	footing = driver.footing
	lip = sk.get_bone_global_rest(driver._head).affine_inverse()*Acting.PROFILES.casey[0]
	driver.modification_processed.connect(mark_pose)
	sk.skeleton_updated.connect(measure)
	await frames(25)
	await reversal()
	await slope()
	await step_up()
	await obstacle()
	s.cam.free()
	m.queue_free()
	await frames(3)
	print("CASEY FOOTING QA ",checks-failures,"/",checks)
	quit(1 if failures else 0)


func measure():
	if not marked: return
	marked = false
	if stage.is_empty(): return
	var head := sk.global_transform*sk.get_bone_global_pose(driver._head)
	if stage=="wall":
		samples.append([p.position.z-wall_z,(head*lip).z-wall_z,footing.brace,driver.drive,driver.face_plant])
		return
	var poses: Array[Transform3D] = []
	for id in sk.get_bone_count():
		poses.append(sk.global_transform*sk.get_bone_global_pose(id))
	var gaps := Vector4(INF,INF,INF,INF)
	for i in 4:
		for point in soles[i]:
			var v := Vector3.ZERO
			for link in point:
				v += (poses[link[0]]*link[1])*link[2]
			var surface := .8+.2/cos(ANGLE)-v.z*tan(ANGLE) if stage=="ramp" else (STEP if v.z<=0.0 else 0.0)
			gaps[i] = minf(gaps[i],v.y-surface)
	samples.append(gaps)


func reversal():
	p.forced={"move":Vector3.FORWARD*.45}
	await frames(23)
	var before: float = p.model_root.rotation.y
	var initial: float = p.velocity.z
	p.forced={"move":Vector3.BACK}
	var worst := 0.0
	var idle := 0
	var anticipation := 0.0
	for i in 34:
		await physics_frame
		var yaw: float = p.model_root.rotation.y
		worst = maxf(worst,absf(wrapf(yaw-before,-PI,PI)))
		before = yaw
		anticipation = maxf(anticipation,absf(footing.lead))
		if i==0:
			verify(p.facing.z>.99 and p.velocity.z>initial and p.velocity.z<0.0,"controller reverses immediately while mass decelerates")
		if p.cur_anim=="idle": idle+=1
	print("REVERSAL max degrees/tick ",rad_to_deg(worst)," idle ticks ",idle," final ",before," lead ",anticipation)
	verify(worst<.205 and absf(wrapf(before,-PI,PI))<.05,"bounded turn completes")
	verify(idle==0 and anticipation>.22 and absf(footing.lead)<.05,"short recovery stride and neck lead")
	verify(p.velocity.z>6.0 and p.cur_anim=="run","normal acceleration through turn")


func reset_at(at: Vector3):
	stage = ""
	p.forced={"move":Vector3.ZERO}
	p.position=at
	p.velocity=Vector3.ZERO
	p.facing=Vector3.FORWARD
	p.model_root.rotation.y=PI
	p.prev_yaw=PI
	p.idle_t=0.0
	await frames(38)
	verify(p.is_on_floor(),"test body grounded")
	samples.clear()


func slope():
	await reset_at(Vector3(9,1.08,0))
	stage = "ramp"
	await frames(24)
	verify(footing.active and footing._valid==15 and samples.size()>6,"four ramp contacts")
	var error := Vector4.ZERO
	for gaps in samples:
		for i in 4: error[i] = maxf(error[i],absf(gaps[i]))
	print("SLOPE max absolute sole error mm ",error*1000," heights ",footing._height," body ",p.position)
	verify(error[error.max_axis_index()]<.015,"all four weighted soles follow ramp")
	samples.clear()
	p.forced={"move":Vector3.FORWARD*.20}
	await frames(36)
	report_stride("UPHILL")
	verify(p.position.y>1.115 and p.cur_anim=="walk","walk uphill under input")
	p.forced={"jump":true,"hold":true}
	await frames(4)
	verify(not p.is_on_floor() and p.velocity.y>0.0 and not footing.active and footing._height==Vector4.ZERO,"jump drops targets")


func step_up():
	await reset_at(Vector3(18,.03,-.14))
	stage = "step"
	await frames(18)
	var error := Vector4.ZERO
	for gaps in samples:
		for i in 4: error[i] = maxf(error[i],absf(gaps[i]))
	print("STEP max absolute sole error mm ",error*1000," heights ",footing._height," body ",p.position)
	verify(samples.size()>4 and error[error.max_axis_index()]<.015,"front and rear hooves on different treads")
	await reset_at(Vector3(18,.03,1.65))
	stage = "step"
	p.forced={"move":Vector3.FORWARD*.32}
	await frames(70)
	report_stride("CLIMB")
	verify(p.position.z<-.65 and absf(p.position.y-STEP)<.01,"controller still climbs the step")
	verify(footing._height==Vector4.ZERO,"level ground releases adaptation")
	p.forced={"signature":true,"move":Vector3.RIGHT}
	await frames(3)
	verify(p.moves.evading and not footing.active,"dodge takes priority")


func report_stride(label: String):
	var worst := Vector4(INF,INF,INF,INF)
	var best := -worst
	var near_ground := 0
	for gaps in samples:
		if gaps[gaps.min_axis_index()]<.02: near_ground+=1
		for i in 4:
			worst[i] = minf(worst[i],gaps[i])
			best[i] = maxf(best[i],gaps[i])
	print(label," low / high mm ",worst*1000," / ",best*1000)
	verify(samples.size()>10 and worst[worst.min_axis_index()]>-.005,label+" weighted toes clear the surface")
	verify(near_ground>.80*samples.size(),label+" a supporting hoof remains near the floor")
	verify(best[best.min_axis_index()]>.022,label+" all four hooves still swing")


func obstacle():
	await reset_at(Vector3(27,.03,0))
	var other_pet = load("res://scripts/pet.gd").new()
	other_pet.setup(Characters.named("Casey"),"p2_")
	other_pet.forced={"move":Vector3.ZERO}
	other_pet.position=Vector3(32,.03,0)
	m.add_child(other_pet)
	stage = "wall"
	p.forced={"move":Vector3.FORWARD,"sprint":true}
	await frames(98)
	var early := false
	var skidded := false
	var closest := INF
	for row in samples:
		if row[2]>.35 and row[0]>1.0 and row[3]==0.0: early = true
		if row[4]>.9: skidded = true
		closest = minf(closest,row[1])
	print("WALL min lip gap ",closest," settled ",samples.back()," skid ",skidded," anticipation ",early)
	verify(early and skidded,"exits the chin skid in advance of collision")
	verify(p.is_on_wall() and absf(p.position.z-wall_z-p.col.shape.size.z*.5)<.01,"controller still stops at the wall")
	verify(not samples.is_empty() and driver.drive==0.0 and footing.brace>.97 and closest>.06,"muzzle clears wall")
	var second = other_pet._casey_overdrive.footing
	verify(second!=footing and second.active and second.brace==0.0 and second.lead==0.0,"nearby Casey independent")
	other_pet.queue_free()
	p.forced={"move":Vector3.BACK}
	await frames(32)
	verify(p.position.z>wall_z+2.0 and footing.brace==0.0 and p.velocity.z>6.0,"releases when steering away")
	p.forced={"action":true}
	await frames(3)
	verify(p._casey_arc>=0. and not footing.active and footing.lead==0.0,"cast takes priority")
