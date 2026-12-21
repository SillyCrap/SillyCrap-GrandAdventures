extends SceneTree
## Source level integration for the Watch Terrace material pass.
func _initialize() -> void:
	run.call_deferred()


func ensure(ok: bool, note: String) -> bool:
	if not ok:
		printerr("WATCH TERRACE FAIL: ",note)
		quit(1)
	return ok


func ticks(n: int) -> void:
	for i in n:
		await physics_frame


func reach(pet, point: Vector3) -> bool:
	for i in 170:
		var toward:Vector3=(point-pet.position).slide(Vector3.UP)
		if toward.length()<.21:
			pet.forced={"move":Vector3.ZERO}
			await ticks(5)
			return pet.is_on_floor() and absf(pet.position.y-point.y)<.43
		pet.forced={"move":toward.normalized()*.35}
		await physics_frame
	return false


func run() -> void:
	var game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	while not game.is_processing() or game.pause==null:
		await process_frame
	game.start(0,0)
	var one=game.player(1).pet
	var two=game.join(2,1).pet
	var deck=game.find_child("BearWharfSummitWay",true,false)
	if not ensure(deck!=null,"real terrace was not built"):return
	for label in ["Fan-Cut Terrace Planks","Replaced Weathered Boards"]:
		var node:=deck.get_node(label) as MeshInstance3D
		var finish:=node.material_override as ShaderMaterial
		var surface:=node.mesh.surface_get_arrays(0)
		var uv:PackedVector2Array=surface[Mesh.ARRAY_TEX_UV]
		var tangents:PackedFloat32Array=surface[Mesh.ARRAY_TANGENT]
		if not ensure(finish!=null and finish.get_shader_parameter("grain_detail")!=null
				and finish.get_shader_parameter("relief")>=1.1 and not tangents.is_empty(),"missing wood normal data"):return
		var long_edges:=0
		for point in uv:
			if point.y>=2.0:
				long_edges+=1
		if not ensure(long_edges>10,"chart must follow real plank lengths"):return
	var stone_material:=deck.get_node("WeatheredFlagstoneClimb").material_override as ShaderMaterial
	if not ensure(stone_material.get_shader_parameter("has_normal_map")
			and stone_material.get_shader_parameter("bump")>=1.1,"flagstone relief missing"):return
	var anchors:Array=load("res://scripts/bear_approach.gd").DECK
	var rail:=deck.get_node("WatchTerraceSafetyRails") as StaticBody3D
	var walk:=deck.get_node("WatchTerraceContinuousFloor") as StaticBody3D
	var shape:=walk.get_child(0).shape as ConcavePolygonShape3D
	if not ensure(shape.get_faces().size()==(anchors.size()-1)*6 and rail.get_child_count()>12,
			"existing floor coverage or safety rails changed"):return
	var space: PhysicsDirectSpaceState3D=deck.get_world_3d().direct_space_state
	await physics_frame
	var supports:=0
	for i in range(1,anchors.size()-1):
		var p:Vector3=anchors[i]
		var ray:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.6,p-Vector3.UP*.7,1,[one.get_rid(),two.get_rid()])
		var hit:=space.intersect_ray(ray)
		if not hit.is_empty() and absf(p.y-hit.position.y)<.36:
			supports+=1
	if not ensure(supports==anchors.size()-2,"unexpected floor drop along the original way"):return
	for pet in [one,two]:
		pet.global_position=anchors[1]+Vector3.UP*.22
		pet.velocity=Vector3.ZERO
		pet.forced={"move":Vector3.ZERO}
		await ticks(18)
		for i in [2,3,4,5,6,7,8,7,6,5,4,3,2,1]:
			if not ensure(await reach(pet,anchors[i]),"could not walk normally to deck point "+str(i)+" "+str(pet.position)):return
		pet.global_position=anchors[1]+Vector3(4.,1.,4.)
		pet.velocity=Vector3.ZERO
		await ticks(2)
	print("WATCH TERRACE PASS: scanned stone and along-grain deck normals, ",supports,
		" floor checks, ",rail.get_child_count()," existing guard shapes; two local seats walked the deck out and back without jumping")
	quit()
