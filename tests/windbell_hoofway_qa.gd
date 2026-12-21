extends SceneTree
## Visual-only frontier: confirms the shoulder is authored on the route
## mesh, center stays packed, exact heightfit and original floor still physical.
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	var game=load("res://scenes/main.tscn").instantiate()
	game.force_mobile_budget=true
	root.add_child(game)
	current_scene=game
	while not game.is_processing() or game.pause==null:
		await process_frame
	var fort:Node3D=game.find_child("WindBellFortress",true,false)
	var walls := fort.get_node("HandLaidMasonry") as MultiMeshInstance3D
	var blocks := walls.multimesh.mesh.material as StandardMaterial3D
	assert(walls.multimesh.instance_count>200 and walls.multimesh.use_colors)
	assert(blocks.uv1_world_triplanar and blocks.albedo_texture!=null and blocks.normal_enabled
			and blocks.normal_texture!=null and blocks.normal_scale>=.9)
	assert(walls.find_children("*","CollisionObject3D",true,false).is_empty())
	var wool := fort.get_node("WorkingSpurCloth") as MeshInstance3D
	var cloth_finish := wool.material_override as ShaderMaterial
	assert(cloth_finish.get_shader_parameter("cloth_color")!=null
			and cloth_finish.get_shader_parameter("cloth_relief")!=null
			and cloth_finish.get_shader_parameter("cloth_rough")!=null)
	assert(not (wool.mesh.surface_get_arrays(0)[Mesh.ARRAY_TANGENT] as PackedFloat32Array).is_empty())
	assert(fort._masonry.normal_enabled and fort._snow.normal_enabled and fort._rope.normal_enabled)
	print("WIND BELL MATERIALS: ",walls.multimesh.instance_count," scanned masonry blocks; pinned wool and snow caps retain detail maps")
	var route:MeshInstance3D=fort.get_node("HoofwayFlagstones")
	var high:Node3D=game.level.high
	assert(route.get_child_count()==0)
	var material := route.material_override as ShaderMaterial
	assert(material.get_shader_parameter("snow_feather")==true)
	assert(is_equal_approx(material.get_shader_parameter("snow"),.39))
	assert(route.mesh.get_surface_count()==1 and route.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	var arrays: Array=route.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray=arrays[Mesh.ARRAY_COLOR]
	assert(verts.size()==colors.size() and verts.size()%7==0)
	var read:=0
	var solid:=0
	var white:=0
	var centers:=0
	var space := route.get_world_3d().direct_space_state
	await physics_frame
	for i in verts.size():
		var p:=route.to_global(verts[i])
		var relief:=p.y-float(high.land_face_y(p.x,p.z))
		assert(relief>=-.046 and relief<=.077)
		read+=1
		if colors[i].r>.99:
			assert(relief<-.040)
			white+=1
		if colors[i].r>=.01:
			continue
		assert(absf(relief-.075)<.002)
		centers+=1
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.42,p-Vector3.UP*.58))
		if not hit.is_empty() and hit.collider != route:
			solid+=1
	print("WINDBELL HOOFWAY authored heightfit=",read," floor support=",solid," / ",centers," edge vertices=",white," one existing draw, no collider")
	assert(centers>=50 and white>=100 and solid>=centers-1)
	game.queue_free()
	await process_frame
	quit()
