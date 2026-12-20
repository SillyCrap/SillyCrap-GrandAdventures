extends SceneTree
## Bake authored procedural relief using the approved CC0 rock color already
## used by the game. Does not use any downloaded references or old pilot art.
const W := 1536
const H := 1024
const FAR := [
	Vector4(-114,6,67,37),Vector4(-87,13,101,27),Vector4(-62,18,86,31),
	Vector4(-33,15,99,23),Vector4(-8,14,112,27),Vector4(16,22,82,28),
	Vector4(40,11,95,26),Vector4(61,14,106,23),Vector4(84,13,88,33),Vector4(110,20,72,41)
]
const NEAR := [
	Vector4(-89,8,53,29),Vector4(-65,12,74,21),Vector4(-45,10,91,21),
	Vector4(-25,8,68,18),Vector4(-4,13,106,22),Vector4(17,11,86,24),
	Vector4(41,11,74,25),Vector4(66,18,93,19),Vector4(84,10,76,25)
]


func _initialize() -> void:
	bake.call_deferred()


func bake() -> void:
	root.transparent_bg = true
	var world := Node3D.new()
	root.add_child(world)
	var ranges = load("res://scripts/cloud_dock_range.gd")
	var spires = load("res://scripts/spires_parallax.gd")
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.far = 185.0
	cam.make_current()
	var shader := Shader.new()
	shader.code = ranges.SHADE
	for i in spires.LAYERS.size():
		var row: Array = spires.LAYERS[i]
		var forward: Vector3 = spires.FORWARD.normalized()
		var side := forward.cross(Vector3.UP)
		ranges._add(world,shader,row[0],Vector3.ZERO,forward,side,FAR if i==0 else NEAR,
			float(row[4])*.48,float(row[5]),int(row[6]))
		var mesh := world.get_node(str(row[0])) as MeshInstance3D
		var material := mesh.material_override as ShaderMaterial
		material.set_shader_parameter("bake_card",true)
		material.set_shader_parameter("bake_rock",load("res://assets/textures/cloud_dock_stone/headwall_albedo.webp"))
		var at := Vector3.UP*(56.0 if i==0 else 46.0)
		cam.look_at_from_position(at-forward*92.0,at)
		cam.size = float(row[4])*float(H)/float(W)
		for n in 3:
			await process_frame
			await RenderingServer.frame_post_draw
		var tex := root.get_texture().get_image()
		assert(tex.get_size() == Vector2i(W,H))
		assert(tex.save_png(OS.get_environment("SHOT_DIR").path_join(str(row[0])+".png")) == OK)
		print("SPIRES BAKE ",row[0]," ",tex.get_size())
		world.remove_child(mesh)
		mesh.queue_free()
	quit()
