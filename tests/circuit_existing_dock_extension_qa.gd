extends SceneTree
var faults := 0
var rays := 0
class Slope extends Node3D:
	var floor_y := 20.
	func land_face_y(x: float,z: float) -> float: return floor_y+sin(x*.06)*2.8+cos(z*.17)*1.8

func _initialize() -> void: run.call_deferred()

func run() -> void:
	var scr := load("res://scripts/circuit_existing_dock_extension.gd") as GDScript
	if not scr.can_instantiate():
		quit(1);return
	var world := Node3D.new()
	root.add_child(world)
	var test := [
		[&"cloud",Vector3(58,32.15,-87),-4.17038970259736,Vector3(58.15,32,-72),24.],
		[&"gloom",Vector3(-161.1337,172.99,-911.4509),3.40762441772072,Vector3(-166.5,172.84,-909.8),152.],
	]
	for q in test:
		var ground := Slope.new()
		ground.floor_y=q[4]
		world.add_child(ground)
		var s: Vector3=q[1]
		var y: float=q[2]
		var i := Basis(Vector3.UP,y)
		var landing: Vector3=s+i*Vector3(0.,0.,-6.)
		var dock: Node3D=scr.new().build(ground,q[3],s,landing,y,q[0])
		world.add_child(dock)
		await physics_frame
		await physics_frame
		assert(dock.path_anchor().distance_to(q[3])<.002)
		assert(dock.landing_point().distance_to(landing)<.002)
		var points: PackedVector3Array=dock.deck_centerline()
		var space:=world.get_world_3d().direct_space_state
		var feet: Array[Vector3]=dock.footing_seats
		for p in feet:
			if p.y>ground.land_face_y(p.x,p.z)-.55:
				faults+=1;print("FAIL unseated ",p)
		for x in [-2.0,-.8,0.,.8,2.0]:
			for z in [-2.43,-3.71,-5.1,-6.,-7.28,-8.35]:
				check_surface(space,s+i*Vector3(x,0.,z),.065)
		for n in range(2,points.size()-1):
			for t in [.0,.25,.5,.75,.94]:
				check_surface(space,points[n].lerp(points[n+1],t),.105)
		for x in [-2.85,-1.8,0.,1.8,2.85]:
			for z in [-2.31,-1.55,0.,1.55,2.6]:
				var p: Vector3=s+i*Vector3(x,0.,z)
				var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.8,p-Vector3.UP*.6))
				if not hit.is_empty(): faults+=1;print("FAIL saddle blocked ",x,", ",z)
		print("ANNEX ",q[0]," SAT landed=",landing," tie=",dock.path_anchor()," seats=",feet.size()," centerline=",points.size())
		dock.free()
		ground.free()
	print("ANNEX FIXTURE failures=",faults," deck_rays=",rays)
	quit(int(faults>0))

func check_surface(space: PhysicsDirectSpaceState3D,p: Vector3,tolerance: float) -> void:
	rays+=1
	var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.25,p-Vector3.UP*1.05))
	if hit.is_empty() or absf(hit.position.y-p.y)>tolerance:
		faults+=1
		print("FAIL surface ",p," hit ",hit.get("position","none"))
