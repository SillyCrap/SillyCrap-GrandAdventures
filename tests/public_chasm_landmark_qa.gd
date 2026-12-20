extends SceneTree
const MARKERS := preload("res://scripts/public_chasm_landmarks.gd")
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var g=load("res://scenes/main.tscn").instantiate()
	g.force_mobile_budget=true
	root.add_child(g)
	current_scene=g
	while g.pause==null or not g.is_processing(): await process_frame
	g.start(1,0)
	for i in 18: await physics_frame
	var group:Node3D=g.level.get_node_or_null("PublicChasmSurveyHouses")
	for anchor:Vector3 in MARKERS.ANCHORS:
		for p:Vector3 in [Vector3(-1.25,0,-.95),Vector3(-1.25,0,.95),Vector3(0,0,0),Vector3(.90,0,0)]:
			if g.level.snow_ground.cleared_at(anchor+p)<.9:
				print("exposed powder below room",anchor+p); quit(7); return
	if group==null or group.get_child_count()!=2 or g.player(2)==null: quit(1); return
	var space:=root.world_3d.direct_space_state
	for anchor:Vector3 in MARKERS.ANCHORS:
		for corner:Vector3 in [Vector3.ZERO,Vector3(.72,0,.55),Vector3(-.72,0,.55),Vector3(.72,0,-.55),Vector3(-.72,0,-.55)]:
			var q:=PhysicsRayQueryParameters3D.create(anchor+corner+Vector3.UP*.06,anchor+corner-Vector3.UP*.6,1)
			var hit:=space.intersect_ray(q)
			if hit.is_empty() or absf(hit.position.y-anchor.y)>.10:
				print("unsupported landmark",anchor,corner,hit)
				quit(2)
				return
	for z in range(-130,-107):
		var q:=PhysicsRayQueryParameters3D.create(Vector3(-7,10.05,float(z)),Vector3(-7,7.0,float(z)),1)
		var hit:=space.intersect_ray(q)
		if hit.is_empty() or group.is_ancestor_of(hit.collider):
			print("bridge test ray not clear at z ",z)
			quit(3)
			return
	for id in [1,2]:
		var pet:CharacterBody3D=g.player(id).pet
		var other:CharacterBody3D=g.player(3-id).pet
		other.global_position=Vector3(6,13.30,-178)
		other.frozen=true
		pet.frozen=false
		pet.set("forced",{"move":Vector3.ZERO})
		pet.revive(Vector3(-7,8.47,-108))
		pet.global_position=Vector3(-7,8.47,-108)
		pet.velocity=Vector3.ZERO
		await physics_frame
		pet.global_position=Vector3(-7,8.47,-108)
		pet.velocity=Vector3.ZERO
		for j in 4: await physics_frame
		print("WALK START ", id, " ",pet.get("char_name")," at ",pet.global_position)
		if not await walk(pet,Vector2(-7.,-129.)) or not await walk(pet,Vector2(-7.,-108.)):
			quit(4)
			return
		print("PUBLIC CHASM PASS: ",pet.get("char_name")," crossed original footbridge in both directions without jumping")
		for anchor:Vector3 in MARKERS.ANCHORS:
			for target:Vector2 in [Vector2(-7.,anchor.z),Vector2(-10.65,anchor.z),Vector2(-7.,anchor.z)]:
				if not await walk(pet,target):
					print("PUBLIC CHASM ROOM FAILED ",pet.get("char_name")," ",target)
					quit(5)
					return
		print("PUBLIC CHASM ROOMS PASS: ",pet.get("char_name")," walked both real rooms out/back without jumps")
	if not is_instance_valid(g.level.pillar_treat):
		quit(6)
		return
	g.queue_free()
	await process_frame
	quit()
func walk(pet:CharacterBody3D,dest:Vector2)->bool:
	for f in 720:
		await physics_frame
		var d:=Vector3(dest.x-pet.global_position.x,0,dest.y-pet.global_position.z)
		if d.length()<.30:
			pet.set("forced",{"move":Vector3.ZERO})
			return true
		if pet.global_position.y<7.0:
			print("fell on test line ",pet.global_position)
			return false
		pet.set("forced",{"move":d.normalized()*.72})
	print("blocked on test line ",pet.global_position)
	return false
