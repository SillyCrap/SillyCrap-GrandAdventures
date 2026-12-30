extends SceneTree
## Isolated native production-code fixture with authentic imported adult rat and
## coil. Floor rectangles reproduce the published port geometrical envelopes,
## not a claim that the complete world or actual Ferry was instantiated.
const CREW := preload("res://scripts/world/dock_rat_crew.gd")
var checks := 0
var failed := 0
var world: Node3D
var net: TestNetwork
var pet: TestPet
var host: TestHost
var boats: Array[TestBoat] = []
var crews: Array[Node3D] = []

class TestPet extends Node3D:
	var roster_dormant := false
	var bubble_visit := false

class TestHost extends Node:
	var players: Array = []
	var playing := true
	func is_playing() -> bool:
		return playing

class TestBoat extends Node3D:
	var at_stop := 0
	var flying := -1.0

class TestNetwork extends Node3D:
	var saddles := PackedVector3Array([Vector3(0,0,0),Vector3(230,0,0),Vector3(460,0,0),Vector3(690,0,0)])
	var yaws := PackedFloat32Array([PI,PI*.5,PI,0])
	var ferries: Array = []
	var _main: Node
	var ready_ports := [true,true,true,true]
	var bob := 0.0
	func _motion_offset(i: int) -> Vector3: return Vector3.UP*bob if i == 0 else Vector3.ZERO
	func is_port_ready(i: int) -> bool: return ready_ports[i]

func _initialize() -> void:
	_run.call_deferred()

func ck(ok: bool,label: String) -> void:
	checks += 1
	if ok: print("PASS ",label)
	else:
		failed += 1
		push_error("FAIL "+label)

func _frames(count: int) -> void:
	for i in count:
		await physics_frame
		await process_frame

func _floor(index: int,center: Vector3,dimensions: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "FixturePublishedDeck%d" % index
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	cs.shape = shape
	body.add_child(cs)
	var slab := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = dimensions
	slab.mesh=m
	body.add_child(slab)
	net.add_child(body)
	body.global_transform = Transform3D(Basis(Vector3.UP,net.yaws[index]),net.saddles[index])*Transform3D(Basis.IDENTITY,center)
	return body

func _run() -> void:
	world = Node3D.new()
	root.add_child(world)
	net=TestNetwork.new()
	world.add_child(net)
	host=TestHost.new()
	net.add_child(host)
	net._main=host
	pet=TestPet.new()
	world.add_child(pet)
	pet.position=Vector3(0,0,170)
	host.players=[{"remote":false,"leaving":false,"pet":pet}]
	for i in 2:
		var b:=TestBoat.new()
		b.at_stop=0 if i==0 else 2
		b.position=Vector3(0,0,300)
		net.add_child(b)
		boats.append(b)
		net.ferries.append(b)
	# Cloud wide passenger pier and narrower gangway, from harbour_place:
	# 17 x 14.2 pier, 15.7 long x 6 gangway, saddle (-108.4) vs pier back
	# (-75.8). Other quays use their published apron dimensions.
	var cloud_floor:=_floor(0,Vector3(0,-.17,-25.5),Vector3(17.0,.34,14.2))
	var gangway:=_floor(0,Vector3(0,-.17,-10.55),Vector3(6.0,.34,15.7))
	_floor(1,Vector3(0,-.24,(-19.35-2.74)*.5),Vector3(21,.48,19.35-2.74))
	_floor(2,Vector3(0,-.182,(-11.30-4.55)*.5),Vector3(12.4,.40,11.30-4.55))
	_floor(3,Vector3(0,-.24,(-19.35-2.74)*.5),Vector3(21,.48,19.35-2.74))
	for i in 4:
		var c:=CREW.new().setup(net,i)
		net.add_child(c)
		crews.append(c)
	await _frames(45)
	ck(crews.all(func(c):return c.crew.is_empty()),"all four crews remain absent out of local reach")
	var selected: Array = []
	for i in 4:
		pet.global_position=net.saddles[i] + Vector3.UP
		await _frames(45)
		var c = crews[i]
		ck(c.crew.size()==2,"site %d supports two dock-side workers"%i)
		if c.crew.size()!=2: continue
		ck(c.crew.all(func(a):return a.rig.get_bone_count()>=27 and a.anim.has_animation("idle") and absf(a.stand.x)>4.0),"site %d original adult rig and off-gangway stance"%i)
		ck(c.crew.all(func(a):return a.find_children("*","CollisionObject3D",true,false).is_empty()),"site %d no new passenger collision or boarding authority"%i)
		ck(c.crew[0].stand.distance_to(c.crew[1].stand)>2.6,"site %d two unobtrusive distinct work positions"%i)
		selected.append(i)
		await _frames(5)
		var worker = c.crew.filter(func(a):return a.job==0)[0]
		ck(worker.coil != null and worker.rope.mesh != null and worker.rope_points.size()==23 and worker.hemp.normal_enabled,"site %d real coil, normal-mapped physical lead"%i)
		ck(worker.rope_points[8].distance_to(worker.last_grips[0])<.00001 and worker.rope_points[14].distance_to(worker.last_grips[1])<.00001,"site %d tube passes through both sampled palm points"%i)
		ck(Array(worker.last_grips).all(func(p):return p.is_finite() and p.y>.22 and p.y<.9),"site %d hand contact above floor"%i)
		# Native moving hand spans, not merely rotating the whole body.
		var prev: Vector3 = worker.grip("L")
		var foot: Vector3 = worker.rig.get_bone_global_pose(worker.rig.find_bone("foot.L")).origin
		await _frames(15)
		ck(prev.distance_to(worker.grip("L"))>.003,"site %d actual articulated rope gathering changes palm"%i)
		ck(foot.distance_to(worker.rig.get_bone_global_pose(worker.rig.find_bone("foot.L")).origin)<.002,"site %d source lower stance held"%i)
	# Return to Cloud and check the actual bob-offset contract.
	pet.global_position=net.saddles[0] + Vector3.UP
	await _frames(45)
	var cloud = crews[0]
	if cloud.crew.size()==2:
		var a = cloud.crew[0]
		var y: float=a.global_position.y
		net.bob=2.2
		cloud_floor.position.y+=2.2
		gangway.position.y+=2.2
		await _frames(3)
		ck(absf(a.global_position.y-y-2.2)<.001,"Cloud crew follows moving deck offset exactly")
		var signaler = cloud.crew.filter(func(w):return w.job==1)[0]
		var sig_rest: Vector3=signaler.rig.get_bone_global_pose(signaler._arm_name("wrist","R")).origin
		var boat:=boats[0]
		boat.at_stop=3
		boat.flying=.82
		boat.global_position=net.saddles[0]+Vector3(30,30,55)
		await _frames(45)
		ck(cloud.phase==CREW.APPROACH and signaler.signal_amount>.95,"only genuine nearby incoming timetable raises signal")
		var waved: Vector3=signaler.rig.get_bone_global_pose(signaler._arm_name("wrist","R")).origin
		var shoulder: Vector3=signaler.rig.get_bone_global_pose(signaler._arm_name("upperarm","R")).origin
		var tip: Vector3=signaler.rig.get_bone_global_pose(signaler._arm_name("paw_digits","R")).origin
		print("WAVE POSE wrist rest ",sig_rest," raised ",waved," tip ",tip," shoulder ",shoulder)
		ck(waved.distance_to(sig_rest)>.045 and (waved.y>sig_rest.y+.025 or tip.y>shoulder.y+.02),"actual fitted right palm raised into shoulder-height signal")
		await _frames(12)
		ck(waved.distance_to(signaler.rig.get_bone_global_pose(signaler._arm_name("wrist","R")).origin)>.008,"actual arm articulates between signal frames")
		boat.at_stop=0
		boat.flying=-1.0
		boat.global_position=net.saddles[0]+Vector3.UP*net.bob
		await _frames(40)
		ck(cloud.phase==CREW.BERTHED and signaler.signal_amount<.001,"arrival drops the waving signal")
		boat.flying=.12
		boat.global_position+=Vector3(20,23,33)
		await _frames(12)
		ck(cloud.phase==CREW.DEPART and signaler.signal_amount<.001,"departing boat not mistaken for incoming")
		boat.at_stop=2
		boat.flying=.82
		boat.global_position=net.saddles[0]+Vector3(18,20,33)
		await _frames(12)
		ck(cloud.phase==CREW.WAIT,"close wrong-destination dolphin is not signaled")
	# No local viewer, and a true inactive/distant region must not mount.
	host.players[0].remote=true
	await _frames(50)
	ck(crews.all(func(c):return c.crew.is_empty()),"remote-only seats release the real models")
	host.players[0].remote=false
	net.ready_ports[0]=false
	await _frames(50)
	ck(cloud.crew.is_empty(),"unconstructed port cannot mount a crew")
	net.ready_ports[0]=true
	var frame:=Transform3D(Basis(Vector3.UP,net.yaws[0]),net.saddles[0]+Vector3.UP*net.bob)
	var space=net.get_world_3d().direct_space_state
	ck(not CREW.probe(space,frame,Vector3(9,0,-21.5),net,net.ferries,true).is_finite(),"off-edge sample fails closed")
	var obstacle:=StaticBody3D.new()
	var cs:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(.8,1.4,.8)
	cs.shape=shape
	obstacle.add_child(cs)
	net.add_child(obstacle)
	obstacle.global_position=frame*Vector3(-4.6,.7,-21.5)
	await _frames(3)
	ck(not CREW.probe(space,frame,Vector3(-4.6,0,-21.5),net,net.ferries,true).is_finite(),"existing obstruction fails stand admission")
	host.playing=false
	await _frames(45)
	ck(crews.all(func(c):return c.crew.is_empty()),"title/non-playing releases all scenic crews")
	world.queue_free()
	await _frames(3)
	print("DOCK RAT CREW SUMMARY ",checks-failed,"/",checks)
	quit(1 if failed else 0)
