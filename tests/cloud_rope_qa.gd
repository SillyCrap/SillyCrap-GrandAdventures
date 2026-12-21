extends SceneTree
## Native rail mesh, checked without constructing the entire map.
func _initialize()->void:
	run.call_deferred()

func run()->void:
	var art=load("res://scripts/dock_harbor_art.gd")
	var dock=load("res://scripts/cloud_dock.gd").new()
	root.add_child(dock)
	var frame:=StaticBody3D.new()
	dock.add_child(frame)
	dock._iron=dock._worn_fitting(Color("#687980"),.59,.60,.74)
	dock._rail(frame,Vector3.ZERO,Vector3(1.44,0.,0.))
	var batch:=frame.find_child("RopeRailVisualBatch",true,false) as MeshInstance3D
	var material:StandardMaterial3D=art.laid_rope_finish()
	assert(material.normal_enabled and not material.uv1_triplanar and material.normal_texture!=null)
	var surface:=-1
	for i in batch.mesh.get_surface_count():
		if batch.mesh.surface_get_material(i)==material:
			surface=i
	assert(surface>=0 and batch.mesh.get_surface_count()==4)
	var arrays:=batch.mesh.surface_get_arrays(surface)
	var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var tangents:PackedFloat32Array=arrays[Mesh.ARRAY_TANGENT]
	var uvs:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
	# At the first ring the three crowns and valleys are not the same radius.
	var nearest:=INF
	var farthest:=0.
	var first:=Vector3(0.,.46,0.)
	for v in vertices:
		if absf(v.x)<.00001 and absf(v.y-.46)<.06:
			nearest=minf(nearest,v.distance_to(first))
			farthest=maxf(farthest,v.distance_to(first))
	assert(farthest-nearest>.0045 and farthest<.022 and vertices.size()==normals.size() and vertices.size()==uvs.size())
	assert(tangents.size()==vertices.size()*4 and indices.size()/3<1500)
	var tri:=(vertices[indices[1]]-vertices[indices[0]]).cross(vertices[indices[2]]-vertices[indices[0]])
	assert(tri.dot(normals[indices[0]])<0.0)
	var guard:=frame.find_children("*","CollisionShape3D",true,false)[0] as CollisionShape3D
	assert(guard!=null and (guard.shape as BoxShape3D).size.is_equal_approx(Vector3(.14,.80,1.44)))
	assert(guard.position.is_equal_approx(Vector3(.72,.42,0.)))
	print("CLOUD ROPE PASS: two indexed, sagged spans; crown-to-groove m=",farthest-nearest,
		" triangles=",indices.size()/3," UV/tangents present; same guard")
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name()!="headless":
		var sky:=WorldEnvironment.new()
		sky.environment=Environment.new()
		sky.environment.background_mode=Environment.BG_COLOR
		sky.environment.background_color=Color("#a8bfce")
		sky.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
		sky.environment.ambient_light_color=Color("#c0d1e1")
		sky.environment.ambient_light_energy=.54
		root.add_child(sky)
		var sun:=DirectionalLight3D.new()
		sun.rotation_degrees=Vector3(-43,-31,0)
		sun.light_color=Color("#fff0da")
		sun.light_energy=1.38
		root.add_child(sun)
		var base:=MeshInstance3D.new()
		var plank:=BoxMesh.new()
		plank.size=Vector3(5.,.18,3.)
		plank.material=load("res://scripts/mats.gd").wood()
		base.mesh=plank
		base.position=Vector3(.4,-.086,0.0)
		root.add_child(base)
		var cam:=Camera3D.new()
		cam.fov=51.
		root.add_child(cam)
		cam.look_at_from_position(Vector3(.38,.99,.69),Vector3(.79,.70,0.))
		root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
		root.size=Vector2i(960,540)
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[0].path_join("Cloud Dock - Twisted Rope.png"))==OK)
		# Same production posts and camera; swap only the rope surface
		# back to the old pair of rectangular bars for the comparison.
		var hide_surface := StandardMaterial3D.new()
		hide_surface.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		hide_surface.albedo_color=Color(1.,1.,1.,0.)
		batch.set_surface_override_material(surface,hide_surface)
		var old=art.new()
		frame.add_child(old)
		var flat:StandardMaterial3D=load("res://scripts/mats.gd").fiber_finish(true).duplicate()
		flat.uv1_triplanar=true
		flat.uv1_scale=Vector3.ONE*3.2
		flat.normal_scale=.73
		for h:float in [.46,.80]:
			var a:=Vector3(0.,h,0.)
			var b:=Vector3(1.44,h,0.)
			var mid:=a.lerp(b,.5)-Vector3.UP*.07
			old.strut(a,mid,Vector2(.037,.043),flat)
			old.strut(mid,b,Vector2(.037,.043),flat)
		old.flush()
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[0].path_join("Cloud Dock - Old Flat Rope.png"))==OK)
	quit()
