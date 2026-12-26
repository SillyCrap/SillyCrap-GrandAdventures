extends SceneTree
## Physical and signal regression at Claude's actual passenger berth coordinates.
## Only the authored gangway footprint + production saddle are assembled.
## Pet in the isolated run is an explicit controller/CharacterBody fixture;
## the full authored docks and their approach routes still require Main QA.

const CLOUD_SADDLE := Vector3(297,37.31,-108.4)
const CLOUD_LANDING := Vector3(297,37.31,-102.4)
const GANGWAY_ORIGIN := Vector3(297,37.31,-90.0) # PIERS.Passengers back + 14.2 m
const GANGWAY_WIDTH := 6.0
const GANGWAY_LENGTH := 15.7
const SADDLES := [CLOUD_SADDLE,Vector3(-204,84,-500),Vector3(-157,225,-911.45),Vector3(65,205,-972)]
const LANDINGS := [CLOUD_LANDING,Vector3(-198,84,-500),Vector3(-157,225,-905.45),Vector3(65,205,-966)]
const YAW := [PI,-PI*0.5,PI,PI]
var bob := 0.0
var failed := 0
var checks := 0

class Host extends Node3D:
	var pets: Array = []
	var narrator = null
	# Explicit fare consent from the isolated test seat, not production auto-pay.
	func ferry_offer(boat,pet):return boat.accept_fare(pet)
	func ferry_close_offer(_boat,_pet):pass
	func all_pets() -> Array: return pets

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failed += 1
	print("PASS " if ok else "FAIL ", message)

func spin(n: int) -> void:
	for i in n:
		await physics_frame

func add_capsule(p: CharacterBody3D) -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.23
	capsule.height = 0.8
	shape.shape = capsule
	p.collision_layer = 2
	p.collision_mask = 1
	p.floor_snap_length = 0.4
	p.add_child(shape)

func run() -> void:
	var WAYFIND=load("res://scripts/world/cloud_ferry_wayfinding.gd")
	var ferry_type=load("res://scripts/props/dolphin_ferry.gd")
	var capsule_pet:=GDScript.new()
	capsule_pet.source_code="extends \"res://scripts/pet.gd\"\nfunc _ready(): set_physics_process(false)"
	assert(capsule_pet.reload()==OK)
	root.get_node("Game").restore_wallets({"1":{"gold":30},"2":{"gold":30}})
	var world := Host.new()
	root.add_child(world)
	var island := Node3D.new()
	world.add_child(island)
	var pier := Node3D.new()
	pier.position = Vector3(297,37.31,-75.8)
	island.add_child(pier)
	var gangway := Node3D.new()
	gangway.transform = Transform3D(Basis(Vector3.UP, PI),GANGWAY_ORIGIN)
	island.add_child(gangway)
	# Exact harbour.gd.wharf solid dimensions for a front_of gangway.
	var floor_ := StaticBody3D.new()
	var slab := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(GANGWAY_WIDTH,.34,GANGWAY_LENGTH+.3)
	slab.shape = box
	slab.position = Vector3(0,-.17,GANGWAY_LENGTH*.5-.15)
	floor_.add_child(slab)
	gangway.add_child(floor_)
	WAYFIND.island_pier("Passengers",pier,gangway,GANGWAY_WIDTH,GANGWAY_LENGTH)
	var signal_ := gangway.get_node("BerthSignal")
	check(signal_ != null and not signal_._seek,"authored passenger signal attached without seeker")
	check(gangway.to_global(signal_.saddle).distance_to(CLOUD_SADDLE)<.001,"signal points to exact authored Cloud saddle")
	check(signal_.position.distance_to(Vector3(2.62,0,14.75))<.001,"exact existing static post location")
	var freight_pier := Node3D.new()
	var freight_gangway := Node3D.new()
	island.add_child(freight_pier)
	island.add_child(freight_gangway)
	WAYFIND.island_pier("Freight",freight_pier,freight_gangway,6,12.2)
	check(freight_gangway.get_node_or_null("BerthSignal")==null,"stationary freight has no passenger signal")
	check(freight_pier.get_child(0).get_meta("heading")=="FREIGHT ONLY","freight labels explicit")
	WAYFIND.mainland(freight_pier,freight_gangway)
	check(freight_pier.get_child(1).get_meta("detail").contains("Cross BOTH"),"mainland directs players over both bridges")
	check(gangway.get_node("FerryWayfinding").get_meta("detail").contains("Accept fare"),"actual confirmation boarding instructions")
	var ferry = ferry_type.new().build_circuit(world,PackedVector3Array(SADDLES),PackedVector3Array(LANDINGS),
		{"berth_yaws":YAW,"arc_heights":[145.,200.,185.,175.],"mid_offsets":[Vector3(-70,0,0),Vector3(70,0,-35),Vector3(0,0,-70),Vector3(182,0,0)],
		"air_leads":[220.,215.,230.,215.],"cruise_speed":36.,"dwell":11.,"berth_offset":func(i):return Vector3.UP*bob if i==0 else Vector3.ZERO})
	check(ferry != null,"actual four-stop route coordinates accepted")
	world.add_child(ferry)
	var kids: Array = []
	for i in 2:
		# Full project Pet is a real actor; create a separate native shape
		# only for the isolated fixture (no hero mesh needed for this proof).
		var pet = capsule_pet.new()
		pet.controlled=true;pet.prefix="p%d_"%(i+1)
		world.add_child(pet)
		add_capsule(pet)
		kids.append(pet)
		world.pets.append(pet)
	for altitude in [0.0,2.2,-2.2]:
		bob=altitude
		island.position.y=bob
		ferry.at_stop=0
		ferry.flying=-1
		ferry.cooldown=1000
		ferry.position=ferry.dock_saddle(0)
		ferry.rotation.y=PI
		for i in 2:
			var p=kids[i]
			p.global_position=CLOUD_LANDING+Vector3((i-.5)*1.3,bob+.44,0)
			p.velocity=Vector3.ZERO
		await spin(4)
		signal_._look()
		check(signal_.open and gangway.to_global(signal_.saddle).distance_to(ferry.global_position)<.001,
			"exact moving berth green at bob "+str(altitude))
		var floor_steps := 0
		for step in 126:
			await physics_frame
			for p in kids:
				p.velocity.z=-3.0
				p.velocity.y-=0.30
				p.move_and_slide()
				if p.is_on_floor():
					floor_steps+=1
		check(floor_steps>220 and kids[0].global_position.distance_to(ferry.global_position)<2.0 and kids[1].global_position.distance_to(ferry.global_position)<2.0,
			"two physical capsules walk to actual saddle at bob "+str(altitude))
		ferry.cooldown=0.0
		ferry._wait_at_dock(.016667)
		check(ferry.riders.size()==2 and kids[0].frozen and kids[1].frozen,
			"both riders auto board on timetable at bob "+str(altitude))
		signal_._look()
		check(not signal_.open,"signal red after departure")
		for p in kids:
			ferry._release_passenger(p)
		ferry.riders.clear()
	# Explicitly non-passenger legacy player-visible freight dolphin.
	var cargo = ferry_type.new().build(null,Vector3(58,32,-99.5),Vector3(58,32,-99.5),Vector3(58,32,-99.5),Vector3(58,32,-99.5))
	world.add_child(cargo)
	cargo.set_physics_process(false)
	check(not cargo.boards(cargo.global_position),"mainland static cargo does not pretend to take fares")
	print("AUTHORED COORDINATE SIGNAL SCOPE ",checks-failed,"/",checks)
	world.queue_free()
	await process_frame
	quit(1 if failed else 0)
