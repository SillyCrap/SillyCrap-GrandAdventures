extends SceneTree
## Camera-local fill, shared-world isolation, and world-space render masks.
## godot --headless -s res://tests/subterranean_lighting_qa.gd
var failed := false


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed=true


func run() -> void:
	var light = load("res://scripts/subterranean_lighting.gd")
	var env := Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#c7d5ee")
	env.ambient_light_energy=.34
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_sky_contribution=.22
	var world := WorldEnvironment.new()
	world.environment=env
	root.add_child(world)
	var pets: Array[Node3D]=[]
	var cams: Array[Node3D]=[]
	for n in 2:
		var pet = load("res://scripts/pet.gd").new()
		pet.setup("stiffles" if n==0 else "larry", "p%d_" % (n+1))
		pet.process_mode=Node.PROCESS_MODE_DISABLED
		pet.position=Vector3(-40,-203,-75) if n==0 else Vector3(0,1,5)
		root.add_child(pet)
		var cam = load("res://scripts/pet_camera.gd").new().setup(pet, "p%d_" % (n+1))
		cam.process_mode=Node.PROCESS_MODE_DISABLED
		root.add_child(cam)
		pets.append(pet)
		cams.append(cam)
	for n in 2:
		cams[n].global_position=pets[n].global_position+Vector3.UP*1.3
		cams[n]._gusts(2.0) # run the camera's production per-seat classification
	var mine_view: Environment = cams[0].cam.environment
	check(mine_view!=null and mine_view!=env,"P1 must have a private mine environment")
	check(is_equal_approx(mine_view.ambient_light_energy,light.MINE_FLOOR),"Mine ambient should be near the local bounce floor")
	check(is_zero_approx(mine_view.ambient_light_sky_contribution),"Sky must not fill the sealed mine")
	check(mine_view.reflected_light_source==Environment.REFLECTION_SOURCE_DISABLED and env.reflected_light_source==Environment.REFLECTION_SOURCE_SKY,"Do not reflect outdoor sky off sealed mine props")
	check(cams[1].cam.environment==null and is_equal_approx(env.ambient_light_energy,.34),"Surface P2 and world light unchanged")
	env.ambient_light_energy=.30
	env.ambient_light_color=Color("#a5bbda")
	cams[1]._local_view(0.0,.1)
	check(cams[1].cam.environment.ambient_light_color==env.ambient_light_color,"Outdoor overrides must track the changing exterior tint")
	cams[0]._local_view(.5,0.0,0.0,0.0,.5)
	check(mine_view.ambient_light_energy>light.MINE_FLOOR and mine_view.ambient_light_energy<.30,"Threshold must be continuous")
	pets[0].position=Vector3(0,1.,8.)
	cams[0].global_position=pets[0].position+Vector3.UP*1.3
	cams[0]._gusts(2.0)
	check(cams[0].cam.environment==null and cams[0]._outside_far==0.0,"Leaving mine restores the outdoor environment and far plane")
	var valley = load("res://scripts/valley.gd")
	pets[0].position=valley.CAVE+Vector3.UP*2.0
	cams[0]._local_view(1.0,0.0)
	check(cams[0].cam.environment!=cams[1].cam.environment,"Two regional views must not share an override")
	check(is_equal_approx(cams[0].cam.environment.ambient_light_energy,light.COURT_FLOOR),"Queen's Court keeps its own low fill")
	var assembly:=Node3D.new()
	root.add_child(assembly)
	var positioned:=MeshInstance3D.new()
	positioned.mesh=BoxMesh.new()
	positioned.position.y=-180.
	assembly.add_child(positioned)
	# Mine models can bake world-space vertices without moving their origin.
	var source:=SurfaceTool.new()
	source.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector3 in [Vector3(-2,-199,-5),Vector3(2,-199,-5),Vector3(0,-199,1)]:
		source.add_vertex(p)
	var baked:=MeshInstance3D.new()
	baked.mesh=source.commit()
	assembly.add_child(baked)
	var doorway:=MeshInstance3D.new()
	doorway.mesh=BoxMesh.new()
	doorway.position.y=160.0
	assembly.add_child(doorway)
	var exposed:=OmniLight3D.new()
	exposed.position.y=-200.0
	assembly.add_child(exposed)
	var wagon:=AnimatableBody3D.new()
	wagon.position.y=-193.
	var deck:=MeshInstance3D.new()
	deck.mesh=BoxMesh.new()
	wagon.add_child(deck)
	assembly.add_child(wagon)
	check(light.shield_deep_meshes(assembly,2)==2,"Only two fully buried static meshes should be marked")
	check(deck.layers==1,"A cart that travels into daylight keeps its regular render layer")
	check(positioned.layers==2 and baked.layers==2,"Local and baked world-space coordinates get the same shielding")
	check(doorway.layers==1 and (exposed.light_cull_mask&2)!=0,"Surface parts and local point lights remain unchanged")
	print("SUBTERRANEAN LIGHTING ", "FAIL" if failed else "PASS", ": private sky fill, two seats, exit reset, buried geometry masks")
	quit(1 if failed else 0)
