extends SceneTree
## Runs without creating Main. Samples actual HighMountain shape and exact
## station collision on the two configured regional prototypes.
var _stage: Node3D
var _fails := 0

class SurveyTerrain extends Node3D:
	var high: Node
	func land_face_y(x: float,z: float) -> float: return high.call("height_at",x,z)

func _initialize() -> void: run.call_deferred()

func run() -> void:
	var show := OS.get_cmdline_user_args()
	var high := (load("res://scripts/high_mountain.gd") as GDScript).new() as Node3D
	var script := load("res://scripts/circuit_passenger_port.gd") as GDScript
	if not script.can_instantiate():
		quit(1)
		return
	_stage = Node3D.new()
	root.add_child(_stage)
	var terrain := SurveyTerrain.new()
	terrain.high = high
	_stage.add_child(terrain)
	var dims := [["Lantern Ridge",Vector3(-204,84,-500),Vector3(-198,84,-500),-PI*.5,&"middle"],
		["Bear East",Vector3(65,205,-968),Vector3(65,205,-962),PI,&"bear_east"]]
	var ports: Array[Node3D] = []
	for spec: Array in dims:
		var port := script.new().build(terrain,spec[1],spec[2],spec[3],spec[4]) as Node3D
		_stage.add_child(port)
		ports.append(port)
		if not show.is_empty(): terrain_patch(high,spec[1],spec[3])
	await physics_frame
	await physics_frame
	for k in ports.size():
		var p: Node3D=ports[k]
		var spec: Array=dims[k]
		var world := p.get_world_3d().direct_space_state
		var landing: Vector3 = spec[2]
		for x: float in [-1.50,-.75,0.,.75,1.50]:
			for z: float in [-1.48,0.,1.48]:
				var offset := p.global_basis*Vector3(x,0.,z)
				var spot := landing+offset
				var h := ray(world,spot+Vector3.UP*.9,spot-Vector3.UP*.45)
				check(not h.is_empty() and absf(h.get("position",Vector3.ZERO).y-spot.y)<.02,"%s flat landing %s"%[spec[0],offset])
		for x:float in [-2.9,0.,2.9]:
			for z:float in [-2.52,0.,2.52,5.]:
				var q := p.global_transform*Vector3(x,.01,z)
				check(ray(world,q+Vector3.UP*3.,q-Vector3.UP*.28).is_empty(),"%s saddle and nose clear: %s / %s"%[spec[0],x,z])
		var tie: Vector3=p.path_anchor()
		check(tie.distance_to(p.global_transform*Vector3(0.,0.,-23.2))<.03,"%s reported trail endpoint"%spec[0])
		for s:float in [-1.,1.]:
			var a := p.global_transform * Vector3(s*9.2,.65,-10.)
			var b := p.global_transform * Vector3(s*11.2,.65,-10.)
			check(not ray(world,a,b).is_empty(),"%s guarded edge %s"%[spec[0],s])
		var toe := p.global_transform * Vector3(0.,0.,-22.2)
		check(not ray(world,toe+Vector3.UP,toe-Vector3.UP).is_empty(),"%s real walkable path tie-in"%spec[0])
		check(await walk_port(p),"%s physical capsule walks from arrival to trail ramp and back"%spec[0])
		for point: Vector3 in p.get("footing_seats"):
			check(point.y <= terrain.land_face_y(point.x,point.z)+.02,"%s footing keyed into terrain"%spec[0])
		print(spec[0]," exact port test: ",p.get("footing_seats").size()," keyed supports; landing ",landing," path ",tie)
	if not show.is_empty(): await capture(ports,show[0])
	high.free()
	_stage.queue_free()
	await process_frame
	print("PORT_FIXTURE FAILURES=",_fails)
	quit(0 if _fails==0 else 1)

func walk_port(port:Node3D)->bool:
	var walker:=CharacterBody3D.new()
	walker.floor_snap_length=.35
	var collider:=CollisionShape3D.new()
	var capsule:=CapsuleShape3D.new()
	capsule.height=1.04
	capsule.radius=.33
	collider.shape=capsule
	collider.position.y=.52
	walker.add_child(collider)
	_stage.add_child(walker)
	walker.global_position=port.global_transform*Vector3(0.,.03,-5.6)
	var goal_a:=port.global_transform*Vector3(0.,0.,-22.38)
	var goal_b:=port.global_transform*Vector3(0.,0.,-5.6)
	var ok:=true
	for target:Vector3 in [goal_a,goal_b]:
		var reached:=false
		for t in 230:
			await physics_frame
			var d:Vector3=(target-walker.global_position).slide(Vector3.UP)
			if d.length()<.19 and walker.is_on_floor():
				reached=true
				break
			walker.velocity=d.normalized()*minf(8.0,d.length()*48.0)-Vector3.UP*2.0
			walker.move_and_slide()
			if walker.global_position.y < target.y-1.3:break
		ok=ok and reached
	walker.queue_free()
	await process_frame
	return ok

func ray(world: PhysicsDirectSpaceState3D,a: Vector3,b: Vector3) -> Dictionary:
	return world.intersect_ray(PhysicsRayQueryParameters3D.create(a,b))

func check(ok:bool, label_:String) -> void:
	if ok: return
	_fails+=1
	push_error(label_)

func terrain_patch(high: Node3D,center: Vector3,yaw:float)->void:
	var geom := SurfaceTool.new()
	geom.begin(Mesh.PRIMITIVE_TRIANGLES)
	var basis_:=Basis(Vector3.UP,yaw)
	for x in range(-40,40,2):
		for z in range(-42,17,2):
			var p:=center+basis_*Vector3(x,0,z)
			var q:=center+basis_*Vector3(x+2,0,z)
			var j:=center+basis_*Vector3(x+2,0,z+2)
			var t:=center+basis_*Vector3(x,0,z+2)
			for v:Vector3 in [p,q,j,p,j,t]:
				v.y=high.call("height_at",v.x,v.z)
				geom.set_uv(Vector2(v.x,v.z)*.35)
				geom.add_vertex(v)
	geom.generate_normals()
	var m:=MeshInstance3D.new()
	m.mesh=geom.commit()
	var mats:=load("res://scripts/mats.gd") as GDScript
	m.material_override=mats.snowy(mats.stone_texture(),.48,.88,Color("#82888e"),true,.94,.97)
	_stage.add_child(m)

func capture(ports:Array[Node3D],path:String)->void:
	root.size=Vector2i(1110,724)
	var clear := WorldEnvironment.new()
	clear.environment=Environment.new()
	clear.environment.background_mode=Environment.BG_COLOR
	clear.environment.background_color=Color("#b8d0e1")
	clear.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	clear.environment.ambient_light_color=Color("#d4e1ef")
	clear.environment.ambient_light_energy=.65
	_stage.add_child(clear)
	var sun:=DirectionalLight3D.new()
	sun.light_energy=1.15
	sun.light_color=Color("#ffe3c6")
	sun.rotation_degrees=Vector3(-34.,-48.,0.)
	sun.shadow_enabled=true
	_stage.add_child(sun)
	var c:=Camera3D.new()
	_stage.add_child(c)
	c.fov=48.
	c.make_current()
	for i in ports.size():
		var p:=ports[i]
		var display := p.global_transform*Vector3(-15.0,8.0,8.0)
		c.look_at_from_position(display,p.global_transform*Vector3(0.,-.2,-10.3),Vector3.UP)
		for f in 5:
			await process_frame
			await RenderingServer.frame_post_draw
		var image:=root.get_texture().get_image()
		var filename:=path.path_join("CircuitDocks-%s.jpg"%["LanternRidge","BearEast"][i])
		check(image.save_jpg(filename,.95)==OK,"Save native rendered "+filename)
