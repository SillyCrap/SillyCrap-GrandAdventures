extends SceneTree
var failures := 0
var terrain_samples := 0
var max_slop := 0.
class Survey extends Node3D:
	var high: Node
	func land_face_y(x: float,z: float) -> float: return high.call("height_at",x,z)

func _initialize() -> void: run.call_deferred()
func check(ok: bool, message: String) -> void:
	if not ok:
		failures+=1
		print("FAIL ",message)

func run() -> void:
	var scr := load("res://scripts/bear_east_expedition_harbor.gd") as GDScript
	if not scr.can_instantiate():
		quit(1)
		return
	var stage := Node3D.new()
	root.add_child(stage)
	var survey := Survey.new()
	survey.high=(load("res://scripts/high_mountain.gd") as GDScript).new()
	stage.add_child(survey)
	var plan := load("res://scripts/circuit_dock_landform.gd") as GDScript
	var sad: Vector3=plan.BEAR_SADDLE
	var land: Vector3=plan.BEAR_LAND
	var port: Node3D=(load("res://scripts/circuit_passenger_port.gd") as GDScript).new().build(survey,sad,land,PI,&"bear_east")
	stage.add_child(port)
	var harbor: Node3D=scr.new().build(survey,sad,port.path_anchor())
	stage.add_child(harbor)
	await physics_frame
	await physics_frame
	var space := stage.get_world_3d().direct_space_state
	var rays := 0
	var annex_bays: PackedVector3Array=harbor.service_berths()
	check(annex_bays.size()==2,"two scenic bays")
	check(annex_bays[0].distance_to(annex_bays[1])>90.,"width target")
	for p in annex_bays:
		check(Vector2(p.x,p.z).distance_to(Vector2(sad.x,sad.z))>40.,"wingtip spacing")
		for x in range(-12,13,2):
			for z in range(5,23,2):
				var q := p+Vector3(x,0.,z)
				_terrain(survey,q)
				if absf(x)>1.95:continue
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(q+Vector3.UP*.60,q-Vector3.UP*.45))
				check(not hit.is_empty(),"central loading plaza floor %s"%q)
				rays+=1
		for x in [-3.60,0.,3.60]:
			var q := p+Vector3(x,0.,1.9)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(q+Vector3.UP*.64,q-Vector3.UP*.57))
			check(not hit.is_empty(),"loading finger floor %s"%q)
			rays+=1
	# Any new furniture in this generous active ferry box would be unsafe.
	# The original landing geometry is excluded, so test with it temporarily removed.
	var tie: Vector3=port.path_anchor()
	stage.remove_child(port)
	await physics_frame
	await physics_frame
	for x in range(-16,17,4):
		for z in [-10.,-6.,0.,4.,10.]:
			var q := sad+Vector3(x,0.,z)
			check(space.intersect_ray(PhysicsRayQueryParameters3D.create(q+Vector3.UP*10.,q-Vector3.UP*20.)).is_empty(),
				"active flight envelope empty %s"%q)
	stage.add_child(port)
	await physics_frame
	await physics_frame
	for p: Vector3 in harbor.footing_seats:
		check(p.y<survey.land_face_y(p.x,p.z)-.73,"foundation seated %s"%p)
	for line: PackedVector3Array in harbor.walk_paths:
		for i in line.size()-1:
			var a := line[i]
			var b := line[i+1]
			for fraction in [.04,.52,.96]:
				var p: Vector3=a.lerp(b,fraction)
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.40,p-Vector3.UP*.42))
				check(not hit.is_empty(),"connected concourse floor at %s"%p)
				rays+=1
				var side := (b-a).cross(Vector3.UP).normalized()
				for s in [-1.80,0.,1.80]:
					var q: Vector3=p+side*s
					_terrain(survey,q)
	print("BEAR EAST EXPEDITION ",annex_bays," ACTIVE ",sad," TIE ",tie," SUPPORTS ",harbor.footing_seats.size()," RAYS ",rays," HEIGHTS ",terrain_samples," MIN GAP ",max_slop)
	if not OS.get_cmdline_user_args().is_empty():
		await render(stage,survey,OS.get_cmdline_user_args()[0])
	print("BEAR EXPEDITION FAILURES=",failures)
	var origin: Node=survey.high
	origin.free()
	stage.queue_free()
	await process_frame
	quit(int(failures>0))

func _terrain(survey: Survey,q: Vector3) -> void:
	var climb := survey.land_face_y(q.x,q.z)-q.y
	terrain_samples+=1
	max_slop = maxf(max_slop,climb)
	check(climb<.045,"soil intrusion %.2f at %s"%[climb,q])

func render(stage: Node3D,survey: Survey,path: String) -> void:
	root.size=Vector2i(1440,810)
	var world := WorldEnvironment.new()
	world.environment=Environment.new()
	world.environment.background_mode=Environment.BG_COLOR
	world.environment.background_color=Color("#adc8df")
	world.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color=Color("#d4e7f5")
	world.environment.ambient_light_energy=.72
	stage.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-29.,-33.,0.)
	sun.light_energy=1.2
	sun.light_color=Color("#fbe3ca")
	sun.shadow_enabled=true
	stage.add_child(sun)
	var t:=SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(-37,169,2):
		for z in range(-996,-884,2):
			var a:=Vector2(x,z)
			var b:=a+Vector2(2,0)
			var c:=a+Vector2(2,2)
			var d:=a+Vector2(0,2)
			for v: Vector2 in [a,b,c,a,c,d]:
				t.set_uv(v*.32)
				t.add_vertex(Vector3(v.x,survey.land_face_y(v.x,v.y),v.y))
	t.generate_normals()
	var terrain_mesh:=MeshInstance3D.new()
	terrain_mesh.mesh=t.commit()
	var mats:=load("res://scripts/mats.gd") as GDScript
	terrain_mesh.material_override=mats.snowy(mats.stone_texture(),.48,.85,Color("#899499"),true,.94,.97)
	stage.add_child(terrain_mesh)
	var camera:=Camera3D.new()
	stage.add_child(camera)
	camera.fov=56.
	camera.look_at_from_position(Vector3(94.,258.,-1038.),Vector3(63.,200.,-945.),Vector3.UP)
	camera.make_current()
	for i in 7:
		await process_frame
		await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_jpg(path,.93)==OK,"saved native screenshot")
