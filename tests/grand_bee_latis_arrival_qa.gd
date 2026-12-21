extends SceneTree
## Isolated city-side fixture; the campaign's upstream corridor is separate.
const ARRIVAL:=preload("res://scripts/grand_bee_latis_arrival.gd")

func _initialize()->void:run.call_deferred()

func run()->void:
	var scene:=Node3D.new()
	root.add_child(scene)
	var stock:=load("res://scenes/grand_bee_latis_overlook.tscn").instantiate() as Node3D
	stock.set("grand_arrival_art",true)
	scene.add_child(stock)
	var glass:=stock.get_node("RecessedClosedGlass") as MeshInstance3D
	assert(glass.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()==(28*6+7*2)*6)
	assert(stock.has_node("SharedClosedInterior"))
	var triangles:=0
	var art_batches:=0
	for meshes in stock.find_children("*","MeshInstance3D",true,false):
		if meshes.mesh==null:continue
		art_batches+=1
		for surface in meshes.mesh.get_surface_count():
			var indexed:Variant=meshes.mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX]
			triangles+=int(float(indexed.size() if indexed!=null and not indexed.is_empty() else meshes.mesh.surface_get_array_len(surface))/3.)
	print("BEE-LATIS GRAND SKYLINE: ",triangles," triangles in ",art_batches," art batches")
	if triangles>55000 or art_batches>8:
		printerr("Bee-latis view exceeded its local preview geometry budget")
		quit(1)
		return
	var deck:=ARRIVAL.new()
	stock.add_child(deck)
	await physics_frame
	await physics_frame
	var routes:=ARRIVAL.ROUTE
	var closed:=stock.get_node("ClosedBeeLatisGate") as StaticBody3D
	assert(closed.collision_layer!=0)
	assert(not stock.has_node("DevApronFloor"))
	var space:=deck.get_world_3d().direct_space_state
	var samples:=0
	for i in range(routes.size()-1):
		var a:Vector3=routes[i]
		var b:Vector3=routes[i+1]
		var axis:=(b-a).normalized()
		var across:=Vector3(-axis.z,0,axis.x).normalized()
		for k in 19:
			var center:=a.lerp(b,(k+.5)/19.)
			for side in [-1.4,-.7,0.,.7,1.4]:
				var p:Vector3=center+across*float(side)
				var ray:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.14,p+Vector3.DOWN*.18)
				var hit:=space.intersect_ray(ray)
				if hit.is_empty() or absf(hit.position.y-p.y)>.17:
					printerr("BEE-LATIS CITY FLOOR GAP: ",p," segment ",i)
					quit(1)
					return
				samples+=1
	# Remove only the fixture gate from ray masks; this does not implement
	# the campaign unlock or check the Old Hive approach.
	closed.collision_layer=0
	await physics_frame
	await physics_frame
	var walker:=CharacterBody3D.new()
	walker.floor_snap_length=.25
	walker.floor_max_angle=deg_to_rad(44.)
	var shape:=CollisionShape3D.new()
	var capsule:=CapsuleShape3D.new()
	capsule.height=1.65
	capsule.radius=.43
	shape.shape=capsule
	shape.position.y=.84
	walker.add_child(shape)
	scene.add_child(walker)
	walker.position=Vector3(0.,.033,-1.65)
	var trip:Array[Vector3]=[]
	for i in range(1,routes.size()-1):trip.append(routes[i])
	trip.append(Vector3(2.44,-5.77,-40.45))
	for i in range(routes.size()-2,0,-1):trip.append(routes[i])
	trip.append(Vector3(0.,0.,-1.65))
	for target in trip:
		var reached:=false
		for i in 230:
			await physics_frame
			var toward:=Vector2(target.x-walker.position.x,target.z-walker.position.z)
			if toward.length()<.22:
				reached=true
				break
			var v:=toward.normalized()*3.4
			walker.velocity.x=v.x
			walker.velocity.z=v.y
			walker.velocity.y=maxf(-8.,walker.velocity.y-.20)
			walker.move_and_slide()
			if walker.position.y<target.y-9.:break
		if not reached:
			printerr("BEE-LATIS CITY WALK BLOCKED ",walker.position," trying to reach ",target)
			quit(1)
			return
	print("BEE-LATIS CITY ARRIVAL PASS: ",samples," floor rays; player-sized capsule walked the gate-to-plaza round trip without jumps")
	scene.queue_free()
	await process_frame
	quit()
