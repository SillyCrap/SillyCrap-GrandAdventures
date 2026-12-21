extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var markers = load("res://scripts/public_chasm_landmarks.gd")
	var g=load("res://scenes/main.tscn").instantiate()
	g.force_mobile_budget=true
	root.add_child(g)
	current_scene=g
	while g.pause==null or not g.is_processing(): await process_frame
	g.start(1,0)
	for i in 18: await physics_frame
	var group:Node3D=g.level.get_node_or_null("PublicChasmSurveyHouses")
	for anchor:Vector3 in markers.ANCHORS:
		for p:Vector3 in [Vector3(-1.25,0,-.95),Vector3(-1.25,0,.95),Vector3(0,0,0),Vector3(.90,0,0)]:
			if g.level.snow_ground.cleared_at(anchor+p)<.9:
				print("exposed powder below room",anchor+p); quit(7); return
	if group==null or group.get_child_count()!=2 or g.player(2)==null: quit(1); return
	var north:=group.get_node("NorthBankLookout") as Node3D
	var south:=group.get_node("SouthBankLookout") as Node3D
	var loft:=north.get_node("RecessedClosedGlass") as MeshInstance3D
	assert(loft.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()==6)
	assert(north.has_node("SharedClosedInterior") and not south.has_node("RecessedClosedGlass"))
	for room in group.get_children():
		var skin:=room.get_node("SurveyLodgeTimberAndPlaster") as MeshInstance3D
		for kind in markers.SLOTS:
			if kind=="russet_wool" and room.name=="SouthBankLookout":
				continue
			var used:=false
			var finish: Material=markers.FINISHES.get_finish(kind)
			for i in skin.mesh.get_surface_count():
				used=used or skin.mesh.surface_get_material(i)==finish
			if not used:
				push_error("Missing survey room material: "+kind)
				quit(16)
				return
	for kind in ["planks","joinery","tile","lime"]:
		var finish: ShaderMaterial=markers.FINISHES.get_finish(kind)
		if not finish.get_shader_parameter("has_normal_map") or float(finish.get_shader_parameter("bump"))<.55:
			push_error("Missing or weak authored material relief: "+kind)
			quit(18)
			return
	print("PUBLIC CHASM TEXTURES PASS: all expected finishes assigned to both survey rooms")
	var space:=root.world_3d.direct_space_state
	for anchor:Vector3 in markers.ANCHORS:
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
	var tower := g.level.get_node_or_null("ChasmBellTower") as StaticBody3D
	if tower == null:
		quit(8)
		return
	# A combined AABB still includes unreferenced vertices. Inspect the drawn
	# triangles so a missing stone column cannot pass on its collider alone.
	var model := tower.find_child("SurveyTowerAndBanks",true,false) as MeshInstance3D
	var rooted := false
	if model != null:
		for i in model.mesh.get_surface_count():
			if model.mesh.surface_get_material(i) != tower.get("stone"):
				continue
			var arrays := model.mesh.surface_get_arrays(i)
			for vertex in arrays[Mesh.ARRAY_INDEX]:
				if arrays[Mesh.ARRAY_VERTEX][vertex].y < -45.:
					rooted = true
					break
	if not rooted:
		print("missing stone column in rendered geometry")
		quit(14)
		return
	for kind in ["rope","powder","tower_lime","russet_wool","teal_wool"]:
		var used:=false
		for i in model.mesh.get_surface_count():
			used=used or model.mesh.surface_get_material(i)==markers.FINISHES.get_finish(kind)
		if not used:
			push_error("Missing tower asset-bank finish: "+kind)
			quit(17)
			return
	# Check both raised guards, the low rope's camera space and the original two flight lanes.
	for side: float in [-1.,1.]:
		for dz in [3.4, 6.1, 9., 12.]:
			var center := tower.global_position + Vector3(0,-maxf(0.,dz-7.2)*.43+.45,dz*side)
			for x: float in [-1.,1.]:
				var rail := space.intersect_ray(PhysicsRayQueryParameters3D.create(center,center+Vector3.RIGHT*x*1.22,1))
				if rail.get("collider") != tower:
					print("open railing at ",center,x)
					quit(9)
					return
	for x in [-7.,0.,8.]:
		for y in [9.7,10.8,11.6]:
			var corridor := PhysicsRayQueryParameters3D.create(Vector3(x,y,-111.),Vector3(x,y,-126.),1)
			if space.intersect_ray(corridor).get("collider") == tower:
				print("blocked corridor ",x,y)
				quit(10)
				return
	if "--materials-only" in OS.get_cmdline_user_args():
		print("PUBLIC CHASM MATERIAL AND CLEARANCE PASS: lodge floors, original bridge, tower guards and flight corridor")
		quit()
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
		for anchor:Vector3 in markers.ANCHORS:
			for target:Vector2 in [Vector2(-7.,anchor.z),Vector2(-10.65,anchor.z),Vector2(-7.,anchor.z)]:
				if not await walk(pet,target):
					print("PUBLIC CHASM ROOM FAILED ",pet.get("char_name")," ",target)
					quit(5)
					return
		print("PUBLIC CHASM ROOMS PASS: ",pet.get("char_name")," walked both real rooms out/back without jumps")
		# Reproduce the disruptive pickup that previously rolled Honey Rush
		# right at the ramp entrance. The berry must remain optional.
		for berry in g.powerups:
			if absf(berry.spot.z + 100.) < 3. and absf(berry.spot.y-8.4) < .5:
				berry.drop_here(berry.spot, "honey")
		var x := tower.global_position.x
		if not await walk(pet,Vector2(-7.,-100.)) or not await walk(pet,Vector2(x,-100.)):
			quit(11)
			return
		if pet.get("power") != "":
			print("forced pickup at ramp ",pet.get("power"))
			quit(15)
			return
		for z in [-137.,-100.]:
			if not await walk(pet,Vector2(x,tower.global_position.z)) or absf(pet.global_position.y-tower.global_position.y)>.09:
				print("missed tower floor ",pet.global_position)
				quit(12)
				return
			if not await walk(pet,Vector2(x,z)) or absf(pet.global_position.y-8.4)>.14:
				print("missed bank ",pet.global_position)
				quit(13)
				return
		print("HIGH CROSSING PASS: ",pet.get("char_name")," ascended, entered and descended from both banks")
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
