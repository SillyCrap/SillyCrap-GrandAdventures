extends SceneTree
## Run from real main.tscn, with a disposable XDG_DATA_HOME.
## Verify the actual texture preset and the unaffected clear approach.
const ROUTE := [Vector2(-41.,-753.96),Vector2(-51.,-755.88),Vector2(-61.,-757.81),Vector2(-65.5,-758.90)]
var pilot_script
var game: Node3D

func _initialize() -> void:
	run.call_deferred()

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func ground(p: Vector2, y: float, exclude: Array[RID] = []) -> Dictionary:
	var q := Vector3(p.x,y,p.y)
	return game.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(q+Vector3.UP*3.0,q-Vector3.UP*3.0,1,exclude))

func place(pet: CharacterBody3D, point: Vector2) -> void:
	var at: float = game.level.high.land_face_y(point.x,point.y)
	pet.global_position=Vector3(point.x,at+.16,point.y)
	pet.velocity=Vector3.ZERO
	pet.set("forced",{"move":Vector3.ZERO})

func walk(pet: CharacterBody3D, target: Vector2) -> bool:
	for i in 460:
		await physics_frame
		var delta := target-Vector2(pet.global_position.x,pet.global_position.z)
		if delta.length()<.38 and pet.is_on_floor():
			pet.set("forced",{"move":Vector3.ZERO})
			return true
		var aim := delta.normalized()*clampf(delta.length()*.53,.22,.91)
		pet.set("forced",{"move":Vector3(aim.x,0.,aim.y)})
	push_error("Walk stalled at %s toward %s"%[pet.global_position,target])
	return false

func run() -> void:
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene=game
	while not game.is_processing():
		await process_frame
	game.start(0)
	await frames(20)
	var terrain_script = load("res://scripts/terrain.gd")
	var mat: ShaderMaterial = terrain_script.land_material()
	var names := ["frost_tread_color","frost_tread_normal","frost_tread_roughness"]
	var base := ["color","normal","roughness"]
	for i in names.size():
		var res := mat.get_shader_parameter(names[i]) as Texture2D
		if res==null or not res.resource_path.ends_with("stony_dirt_path_"+base[i]+".webp") or res.get_width()!=512:
			printerr("FROSTBITE TREAD FAIL: actual game material did not mount distinct scan "+names[i])
			quit(13)
			return
	if mat.get_shader_parameter("frost_tread_gain")!=1.0 or terrain_script.material().get_shader_parameter("frost_tread_gain") not in [null,0.0]:
		printerr("FROSTBITE TREAD FAIL: local scan missing or stamped onto unrelated non-terrain rock")
		quit(14)
		return
	var towns: Node3D=game.level.high.towns
	var court := towns.get_node("BentCloisterCourt") as MeshInstance3D
	var margins: Node3D=towns.get_node("FrostbitePackedEdges")
	assert(court.material_override==margins.mixed_material and margins.powder.texture!=null)
	assert(margins.mixed_material.get_shader_parameter("has_paver_height") and
		margins.mixed_material.get_shader_parameter("relief_map")!=null and
		margins.mixed_material.get_shader_parameter("mineral")!=null and
		margins.mixed_material.get_shader_parameter("grit")!=null,
		"Frostbite court lost the scan, stone relief, or reactive snow joints")
	var hall: Node3D=towns.houses.filter(func(h):return absf(h.position.x+82.6)<.05 and absf(h.position.z+777.2)<.05)[0]
	var finishes=load("res://scripts/frostbite_finishes.gd")
	var found: Array[Material]=[]
	for item in hall.find_children("RegionalShelter_*","MeshInstance3D",true,false):
		found.append(item.mesh.surface_get_material(0))
	assert(finishes.stone("hall") in found and finishes.stone("trim") in found and finishes.tile("gold") in found)
	assert(hall.get_node("CliffFoundation/FootingVolume").shape is BoxShape3D)
	print("FROSTBITE FINISH MATERIALS PASS: hall masonry, ochre tiles and tracked court scan on the live level")
	var pilot: Node3D=game.level.high.towns.get_node("FrostbiteWindgrass")
	pilot_script=pilot.get_script()
	assert(pilot.get_child_count()==3 and pilot.find_children("*","CollisionObject3D",true,false).is_empty())
	for batch: MultiMeshInstance3D in pilot.batches:
		assert(batch.multimesh==null and not batch.visible,"Title or distant gameplay planted grass early")
	var p1: CharacterBody3D=game.player(1).pet
	place(p1,ROUTE[1])
	await frames(21)
	var count := 0
	for points: PackedVector3Array in pilot.anchors:
		assert(points.size()>=36 and points.size()<=pilot_script.MAX_STANDARD,"Unusable patch: %d"%points.size())
		for at in points:
			var hit:=ground(Vector2(at.x,at.z),at.y,[p1.get_rid()])
			assert(pilot_script.stays_off_route(Vector2(at.x,at.z)) and not hit.is_empty() and absf(float(hit.position.y)-at.y)<.17,"Floating or trail-intruding clump")
		count+=points.size()
	print("FROSTBITE rooted opaque standard grass: ",count," clumps in 3 patches")
	for target: Vector2 in [ROUTE[2],ROUTE[3],ROUTE[2],ROUTE[1],ROUTE[0]]:
		if not await walk(p1,target):
			quit(3)
			return
	print("FROSTBITE Stiffles walked the original trail in both directions without jumping")
	for slot in range(2,6):
		assert(game.join(slot,100+slot)!=null)
	game.force_mobile_budget=true
	for active_slot in range(1,6):
		for seat in game.players:
			if seat.slot == active_slot:
				place(seat.pet,ROUTE[1])
			else:
				seat.pet.global_position=Vector3(seat.slot*3.0,1.0,10.0)
				seat.pet.velocity=Vector3.ZERO
				seat.pet.set("forced",{"move":Vector3.ZERO})
		await frames(19)
		for batch: MultiMeshInstance3D in pilot.batches:
			assert(batch.visible and batch.multimesh.instance_count<=pilot_script.MAX_LIGHT and batch.multimesh.mesh.surface_get_array_len(0)==45,"Seat %d failed mobile budget/wake"%active_slot)
	print("FROSTBITE each of five individual seats can wake low-cost grass while four seats remain far away")
	for seat in game.players:
		seat.pet.global_position=Vector3(seat.slot*3.0,1.0,10.0)
		seat.pet.velocity=Vector3.ZERO
	await frames(20)
	for batch: MultiMeshInstance3D in pilot.batches:
		assert(not batch.visible,"Offscreen grass still rendering")
	print("FROSTBITE TREAD PASS: three scan maps on actual land, no extra collider, unchanged approach and grass")
	game.queue_free()
	await process_frame
	quit()
