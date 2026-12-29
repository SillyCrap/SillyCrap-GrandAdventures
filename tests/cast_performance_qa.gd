extends SceneTree
## Exercise the actual instantiated meshes, clips and host/guest state.
var checks := 0
var failures := 0
var stage := Node3D.new()


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",what)


func mount(a):
	a.process_mode = Node.PROCESS_MODE_DISABLED
	stage.add_child(a)
	return a


func npc(label: String):
	var source = load("res://scripts/folk.gd").CAST.filter(func(d): return d.name==label)[0]
	return mount(load("res://scripts/npc.gd").new().setup(source.duplicate(),null))


func fighter(large: bool):
	var a = load("res://scripts/snow_enemy.gd").new().build(stage,"test",Vector3.ZERO,large,1)
	mount(a)
	a.emerge_left = 0.
	a.mesh_root.position = Vector3.ZERO
	a._play("idle")
	return a


func rig(a) -> Skeleton3D:
	return a.find_children("*","Skeleton3D",true,false)[0]


func sample(a, clip: String, time: float, modifier = null, frames := 1) -> void:
	var sk := rig(a)
	var ap: AnimationPlayer = a.anim
	ap.play(clip,0.)
	for i in frames:
		sk.reset_bone_poses()
		ap.seek(time,true)
		ap.advance(0.)
		if modifier:
			modifier._process_modification_with_delta(1./60.)


func bone(a, joint: String) -> Transform3D:
	var sk := rig(a)
	return sk.get_bone_global_pose(sk.find_bone(joint))


func check_materials(a, key: String) -> void:
	var mat = rig(a).get_node_or_null("CastMaterials")
	check(mat!=null,key+" has physics")
	if not mat:return
	check(mat.chest>=0,key+" has motion anchor")
	if key in ["ralph","bear"]:
		var hull: MeshInstance3D = mat.body
		check(hull!=null and hull.get_blend_shape_count()==2,key+" has two cloth modes")
		check(hull.mesh.surface_get_array_index_len(0)==(8271 if key=="ralph" else 11439)*3,key+" fitted surface installed")
		for i in hull.mesh.get_surface_count():
			check(hull.get_active_material(i)!=null,key+" retained source material "+str(i))
		var cloth: Array = hull.mesh.surface_get_blend_shape_arrays(0)
		for mode in cloth:
			var pinned := 0
			var moving := 0
			for v: Vector3 in mode[Mesh.ARRAY_VERTEX]:
				if v.is_zero_approx(): pinned+=1
				elif v.length()>.001: moving+=1
			check(pinned>100 and moving>60,key+" anchored cloth with loose hem")
	if key!="ralph":
		var coat: MeshInstance3D = mat.coat
		check(coat!=null and coat.get_blend_shape_count()==3,key+" has three coat modes")
		if not coat:return
		var locks: int = {"alf":585,"bear":530,"pom_eye":590,"general_pom_kai":305}[key]
		check(coat.mesh.surface_get_array_index_len(0)==9*locks,key+" complete coat")
		check(coat.skin!=null and coat.get_node(coat.skeleton)==rig(a),key+" shares animated skeleton")
		for mode in coat.mesh.surface_get_blend_shape_arrays(0):
			var delta: PackedVector3Array = mode[Mesh.ARRAY_VERTEX]
			var pinned := true
			for i in range(0,delta.size(),5):
				pinned = pinned and delta[i].is_zero_approx() and delta[i+1].is_zero_approx() and delta[i+4].length()>.001
			check(pinned,key+" fixed roots, flexible tips")
	var reference: Array = []
	for hz in [30,60,120]:
		mat._reset()
		for i in hz/2:
			mat.step(1./hz,Vector3(3.,1.,-5.),Vector3.ZERO,1.,0.)
		if reference.is_empty():reference = [mat._cloth,mat._fur]
		check(reference[0].distance_to(mat._cloth)<.002 and reference[1].distance_to(mat._fur)<.002,key+" motion stable at "+str(hz))
		if mat.body:check(mat.body.get_blend_shape_value(1)>.4,key+" cloth lifts in wind")
		if mat.coat:check(mat.coat.get_blend_shape_value(1)>.6,key+" coat streams in wind")
	mat._reset()
	mat.step(1./60.,Vector3.ZERO,Vector3(1.,-7.,1.),-2.,1.)
	check(mat._cloth.y>.1 and mat._fur.x>.1,key+" impact lifts and bristles")
	for i in 120:mat.step(1./60.,Vector3.ZERO,Vector3.ZERO,0.,0.)
	check(mat._cloth.length()<.001 and mat._fur.length()<.001,key+" settles in still air")
	mat._process_modification_with_delta(1./60.)
	a.velocity = Vector3(5.,1.,2.)
	mat._process_modification_with_delta(1./60.)
	check(mat._fur.length()>.01 and mat._cloth.length()>.01,key+" actor acceleration drives motion")
	a.rotation.y += .45
	mat._process_modification_with_delta(1./60.)
	check(absf(mat._cloth.x)>.001,key+" responds to turn")
	a.position.x += 30.
	mat._process_modification_with_delta(1./60.)
	check(mat._fur.is_zero_approx() and mat._cloth.is_zero_approx(),key+" teleport resets springs")
	a.velocity = Vector3.ZERO


func check_ralph(a) -> void:
	var sk := rig(a)
	var driver = sk.get_node_or_null("RalphMotion")
	check(driver!=null,"Ralph performance installed")
	if not driver:return
	var other = npc("Ralph")
	var textile = sk.get_node("CastMaterials")
	var second = rig(other).get_node("CastMaterials")
	textile.step(1./30.,Vector3.RIGHT,Vector3.UP,0.,1.)
	check(textile.body.mesh==second.body.mesh and is_zero_approx(second.body.get_blend_shape_value(1)),"shared robe, independent weights")
	sample(a,"idle",.12,driver,30)
	var pocket := bone(a,"wrist.R").origin
	sample(a,"run",.12,driver,30)
	var relaxed := bone(a,"gesture_tip.L").origin
	var free := bone(a,"wrist.R").origin
	a.extra.mark = other
	sample(a,"run",.12,driver,30)
	var rude := bone(a,"gesture_tip.L").origin
	print("Ralph pocket ",pocket," free ",free," low ",relaxed," rude ",rude)
	check(pocket.distance_to(free)>.06,"Ralph frees right hand")
	check(rude.y>relaxed.y+.12 and driver.heckle>.9,"Ralph raises left gesture on approach")
	a.extra.erase("mark")
	preload("res://scripts/visual/ralph_poses.gd").apply(a.anim,sk)
	a.clock = 4.
	sample(a,"float",.75,driver,5)
	check(is_zero_approx(driver.inversion),"ordinary float preserved")
	a.set_meta("inverted_drifter",true)
	var lip: Node3D = a.face_pose.smoke_socket()
	check(lip.get_parent().bone_name==&"rolled_honey_weed","smoke stays on roll")
	var clearance := INF
	var separation := INF
	for i in 121:
		a.clock = 1.9+i/15.
		sample(a,"float",fposmod(a.clock,4.),driver,45 if i==0 else 1)
		var tip := bone(a,"rolled_honey_weed")*lip.position
		clearance = minf(clearance,tip.y)
		separation = minf(separation,bone(a,"foot.R").origin.y-bone(a,"head").origin.y)
	print("Ralph float minimum tip ",clearance," feet over head ",separation)
	check(clearance>.01 and separation>.32,"feet up, smoke clear of honey")
	a.clock = 12.
	sample(a,"float",.1,driver,45)
	check(is_zero_approx(driver.inversion),"returns to original float")


func check_mooring() -> void:
	var bog = load("res://tests/cast_mooring_fixture.gd").new()
	bog.process_mode = Node.PROCESS_MODE_DISABLED
	stage.add_child(bog)
	bog._make(["Moored Ralph",1.02,.88,[["float",0.,Vector3.ZERO,.35]],
		{"inverted":true,"tied":Vector3(.15,.50,2.85)}])
	var a = bog.frogs[0]
	check(a.toe>=0 and a.bones.skeleton_updated.is_connected(a._tied),"mooring samples final pose")
	check(a.bones.has_node("SmokeLip") and a.bones.get_node("SmokeLip").bone_name==&"rolled_honey_weed","early smoke mount before first puff")
	a.clock = 4.
	var driver = a.bones.get_node("RalphMotion")
	sample(a,"float",.5,driver,45)
	a._tied()
	var end: Vector3 = a.tie.global_transform*Vector3(0.,3.,2.6)
	var toe: Vector3 = a.bones.global_transform*bone(a,"foot.R").origin
	check(toe.distance_to(end)<.002,"mooring ends on inverted right foot")
	a._scan = 1.
	a._notice(.016)
	check(a.extra.get("inverted_puff",-1)==0,"single scheduled puff while inverted")
	var next: float = a.extra.next_puff
	a._notice(.016)
	check(next==a.extra.next_puff,"no repeated timer within lap")


func check_fighter(a, source, large: bool) -> void:
	var label: String = a.name
	var fx = a.dimensional_fx
	var driver = rig(a).get_node_or_null("CombatPerformance")
	check(driver!=null,label+" performance installed")
	if not driver:return
	a.target = source
	a.clock = 4.
	var hp: int = a.life
	check(a.take_ram(source,Vector3.BACK,1) and fx.phase=="impact",label+" impact")
	check(not a.take_ram(source,Vector3.BACK,1) and hp==a.life+1,label+" one damage per contact")
	a.clock += .65
	a._play("idle")
	# A surviving hit primes a counter. Only a real, planted defensive
	# action shows the guard, otherwise a player would see a false block.
	check(fx.phase=="idle" and a._can_answer() and not a.is_guarding(),label+" recovery keeps counter without false guard")
	a.clock += .50
	var pad := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var tile := BoxShape3D.new()
	tile.size=Vector3(10.,1.,10.)
	col.shape=tile
	pad.add_child(col)
	pad.position=Vector3(30.,-.5,0.)
	stage.add_child(pad)
	a.disable_mode=CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE
	a.global_position=Vector3(30.,.035,0.)
	a.mesh_root.rotation.y=0.
	var old_pos: Vector3=source.global_position
	source.global_position=a.global_position+Vector3.BACK*1.5
	await physics_frame
	await physics_frame
	a.velocity=Vector3.DOWN*4.
	a.move_and_slide()
	a.apply_floor_snap()
	check(a.is_on_floor() and not a._begin_guard(source,2,Vector3.FORWARD),label+" grounded, no rear guard")
	check(a._begin_guard(source,2,Vector3.BACK) and fx.phase=="guard" and a.is_guarding(),label+" braces for incoming contact")
	a.clock+=a.GUARD_LEAD+.01
	check(a._guard_blocks(source,Vector3.FORWARD,2) and not a._guard_blocks(source,Vector3.RIGHT,2),label+" real guard direction")
	source.global_position=old_pos
	pad.queue_free()
	var joint := "hand.L" if large else "claw.L"
	sample(a,"idle",.2)
	var rest := bone(a,joint)
	if large:a._fit_staff_contact()
	var staff := bone(a,"staff") if large else Transform3D.IDENTITY
	sample(a,"idle",.2,driver,16)
	check(not rest.is_equal_approx(bone(a,joint)),label+" actual defensive pose")
	if large:check(staff.is_equal_approx(bone(a,"staff")),"guard preserves staff contact")
	a.clock += a.GUARD_HOLD+a.GUARD_RECOVER
	if large:a._begin_staff_swing(Vector3.BACK)
	else:a._eye_begin_attack(Vector3.BACK)
	check(fx.phase=="counter" and not a._can_answer(),label+" counter consumed by real strike")
	fx.advance(.08)
	check(fx._power("staff_low" if large else "cheek_l",0)>.1,label+" charged arc")
	var contact := .68 if large else .48
	fx.advance(contact-.08)
	sample(a,"attack",contact)
	rest = bone(a,joint)
	if large:staff = bone(a,"staff")
	sample(a,"attack",contact,driver,12)
	check(not rest.is_equal_approx(bone(a,joint)),label+" answering gesture")
	if large:check(staff.is_equal_approx(bone(a,"staff")),"counter preserves staff contact")
	var packet: Array = a.network_row()
	var replica = fighter(large)
	replica.make_network_replica()
	check(packet.size()==14 and packet[9]=="counter" and replica.apply_network_row(packet,1),label+" host phase")
	check(replica.dimensional_fx.phase=="counter" and absf(replica.dimensional_fx.phase_time-contact)<.02,label+" late join uses clip time")
	check(not replica.apply_network_row(packet,1) and not replica.take_ram(source,Vector3.BACK,2),label+" no duplicate or guest hit")
	a._remember_attacker(source)
	a.target = replica
	check(not a._can_answer(),label+" no other player inherits response")
	a.target = source
	a.clock += 3.
	check(a._strike_pose()=="attack",label+" response expires")


func run() -> void:
	root.add_child(stage)
	var ralph = npc("Ralph")
	var bear = npc("The Bear")
	check_materials(ralph,"ralph")
	check_materials(bear,"bear")
	check_ralph(ralph)
	check_mooring()
	var boxer = rig(bear).get_node_or_null("CombatPerformance")
	check(boxer!=null,"Bear boxing motion installed")
	for clip in ["bear_boxing_jab","bear_boxing_hook"]:
		check(bear.anim.has_animation(clip),clip+" available")
		if not boxer or not bear.anim.has_animation(clip): continue
		var joint := "glove.R" if clip=="bear_boxing_jab" else "glove.L"
		sample(bear,clip,.21)
		var punch := bone(bear,joint)
		var plant := bone(bear,"toe_pad.L")
		sample(bear,clip,.21,boxer)
		check(bone(bear,joint).origin.z>punch.origin.z+.009,clip+" extends lead glove")
		check(bone(bear,"toe_pad.L").is_equal_approx(plant),clip+" preserves plant")
	for large in [false,true]:
		var enemy = fighter(large)
		check_materials(enemy,"general_pom_kai" if large else "pom_eye")
		await check_fighter(enemy,ralph,large)
	stage.queue_free()
	await process_frame
	print("CAST PERFORMANCE QA ",checks-failures,"/",checks)
	quit(1 if failures else 0)
