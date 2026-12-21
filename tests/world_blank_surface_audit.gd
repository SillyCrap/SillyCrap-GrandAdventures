extends SceneTree
## Read-only inventory of visible, sizeable meshes in the assembled world.
## Solid-color findings are candidates: water, sky, decals and deliberate
## design accents still need a human check at gameplay distance.
func _initialize()->void:
	run.call_deferred()

func run()->void:
	var game:Node=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	while not game.is_processing() or game.pause==null:
		await process_frame
	game.start(0)
	for i in 8:
		await physics_frame
	var rows:Dictionary={}
	var totals:Dictionary={}
	var visited:=0
	for n in game.find_children("*","GeometryInstance3D",true,false):
		if not n.is_visible_in_tree() or n is not Node3D:
			continue
		var mesh:Mesh
		var count:=1
		if n is MeshInstance3D:
			mesh=n.mesh
		elif n is MultiMeshInstance3D and n.multimesh!=null:
			mesh=n.multimesh.mesh
			count=n.multimesh.instance_count
		if mesh==null or count<=0:
			continue
		var aabb: AABB=mesh.get_aabb()
		var extents:Vector3=aabb.size*n.global_basis.get_scale().abs()
		var area:=2.*(extents.x*extents.y+extents.y*extents.z+extents.z*extents.x)
		if area<.75:
			continue
		visited+=1
		for face in mesh.get_surface_count():
			var mat:Material=n.material_override
			if mat==null and n is MeshInstance3D:
				mat=n.get_active_material(face)
			if mat==null:
				mat=mesh.surface_get_material(face)
			var kind:="unassigned"
			if mat is BaseMaterial3D:
				if mat.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED or mat.emission_enabled:
					kind="effects_or_emissive"
				elif mat.albedo_texture!=null:
					kind="albedo_bound"
				elif mat.vertex_color_use_as_albedo and (mesh.surface_get_format(face)&Mesh.ARRAY_FORMAT_COLOR)!=0:
					kind="vertex_colors"
				else:
					kind="solid_color"
			elif mat is ShaderMaterial:
				kind="custom_shader"
			elif mat!=null:
				kind="other_material"
			totals[kind]=int(totals.get(kind,0))+1
			if kind not in ["solid_color","unassigned"]:
				continue
			var p:Vector3=n.global_transform*aabb.get_center()
			var sector:=Vector2i(floori(p.x/30.),floori(p.z/30.))
			var desc:=str(n.get_path()).trim_prefix(str(game.get_path())+"/")
			if not rows.has(sector):
				rows[sector]={"count":0,"examples":[]}
			rows[sector].count+=1
			if rows[sector].examples.size()<12:
				rows[sector].examples.append([desc,str(p.snapped(Vector3.ONE*.1)),kind,int(area)])
	var cells:=rows.keys()
	cells.sort_custom(func(a,b):return rows[a].count>rows[b].count)
	for sector in cells:
		print("TEXTURE CELL ",sector," ",JSON.stringify(rows[sector]))
	print("TEXTURE INVENTORY meshes=",visited," cells_with_candidates=",cells.size()," surfaces=",JSON.stringify(totals))
	game.queue_free()
	await process_frame
	quit()
