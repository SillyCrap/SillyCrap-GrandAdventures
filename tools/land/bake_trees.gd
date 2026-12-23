extends SceneTree
## Photographs the pines for far away: each one from the side, on nothing, into tools/land/trees_far.png (four squares in a row: two pines, two
## tall ones). paint_plants.py puts them on the sheet of leaves, and plants.gd stands them up as cards. Needs a screen (or xvfb-run).
##   godot --path . --script res://tools/land/bake_trees.gd   and then   python3 tools/land/paint_plants.py
const P := preload("res://scripts/land/plants.gd")
const SIZE := 512


func _initialize() -> void: _run.call_deferred()


func _run() -> void:
	var out := Image.create(SIZE * 4, SIZE, false, Image.FORMAT_RGBA8)
	for i in 4:
		var mesh: ArrayMesh = P.pine(i) if i < 2 else P.tall_pine(i); var frame: Vector2 = P.framed
		var view := SubViewport.new(); view.size = Vector2i(2048, 2048); view.transparent_bg = true; view.own_world_3d = true; view.render_target_update_mode = SubViewport.UPDATE_ALWAYS; view.msaa_3d = Viewport.MSAA_4X; root.add_child(view)
		var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color.BLACK; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.62; e.tonemap_mode = Environment.TONE_MAPPER_LINEAR; var we := WorldEnvironment.new(); we.environment = e; view.add_child(we)
		var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-1.15, 0.5, 0); sun.light_energy = 0.85; sun.shadow_enabled = true; sun.directional_shadow_max_distance = 120.0; view.add_child(sun)
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = mesh; mm.instance_count = 1; mm.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3(frame.y / frame.x, 1, 1)), Vector3.ZERO)); mm.set_instance_color(0, Color.WHITE); mm.set_instance_custom_data(0, Color(0.5, 0.0, 0.0, 1.0))
		var tree := MultiMeshInstance3D.new(); tree.multimesh = mm; tree.material_override = P.paint(); view.add_child(tree)
		var eye := Camera3D.new(); eye.projection = Camera3D.PROJECTION_ORTHOGONAL; eye.size = frame.y; eye.position = Vector3(0, frame.y * 0.5, 40); eye.far = 90.0; view.add_child(eye); eye.current = true
		for k in 6: await process_frame
		await RenderingServer.frame_post_draw
		var shot := view.get_texture().get_image(); shot.convert(Image.FORMAT_RGBA8); shot.fix_alpha_edges(); shot.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS); shot.fix_alpha_edges(); out.blit_rect(shot, Rect2i(0, 0, SIZE, SIZE), Vector2i(SIZE * i, 0)); view.queue_free()
	out.save_png("res://tools/land/trees_far.png"); print("TREES photographed"); quit()
