extends "res://tests/terrain_placement_rollout_qa.gd"
## Validate installed finishes and the existing ore trestle with two seats.

func verify(ok: bool, why: String) -> bool:
	if not ok:
		printerr("GLOOM WHARF FAIL: ",why)
		quit(1)
	return ok


func run() -> void:
	game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	while not game.is_processing() or game.pause==null:
		await process_frame
	game.start(0)
	game.join(2,0)
	var wharf=game.find_child("MountGloomWharf",true,false)
	if not verify(wharf!=null and wharf.has_node("OreTransferTrestle"),"missing live wharf"):return
	var deck_meshes: Array=wharf.find_children("StormDeckPlankBatch","MeshInstance3D",true,false)
	var gangway_meshes: Array=wharf.find_children("StormGangwayPlankBatch","MeshInstance3D",true,false)
	if not verify(deck_meshes.size()>=3 and gangway_meshes.size()>=3,"missing existing deck/gangway batches"):return
	for node: MeshInstance3D in deck_meshes+gangway_meshes:
		for i in node.mesh.get_surface_count():
			var mat:=node.mesh.surface_get_material(i) as ShaderMaterial
			var data:=node.mesh.surface_get_arrays(i)
			if not verify(mat!=null and mat.get_shader_parameter("grain_detail")!=null
					and mat.get_shader_parameter("relief")>1.0
					and not data[Mesh.ARRAY_TANGENT].is_empty(),
					"normal or oriented chart missing on "+str(node.get_path())):return
	for m: StandardMaterial3D in [wharf._iron,wharf._stone,wharf._rope]:
		if not verify(m.normal_enabled and m.normal_texture!=null and m.albedo_texture!=null,
				"iron, stone or rope lacks texture detail"):return
	for seat: int in [1,2]:
		var hero:CharacterBody3D=game.player(seat).pet
		var parked:CharacterBody3D=game.player(3-seat).pet
		place(parked,Vector3(4.,.18,11.))
		parked.frozen=true
		place(hero,wharf.to_global(Vector3(0.,1.02,-3.55)))
		hero.frozen=false
		for frame in 13:await physics_frame
		for z: float in [-.4,1.90,7.65,2.50,-.4,-3.55]:
			var p:Vector3=wharf.to_global(Vector3(0.,.84,z))
			if not verify(await walk(hero,Vector2(p.x,p.z),"gloom ore deck") and hero.is_on_floor()
					and absf(hero.global_position.y-p.y)<.20,
					"lost support on the original trestle"):return
	print("GLOOM WHARF PASS: original tray and gangway material bindings, Stiffles and Larry walked the ore deck both ways")
	quit()
