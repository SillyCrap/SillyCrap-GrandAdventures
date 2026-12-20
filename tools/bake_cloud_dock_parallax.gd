extends SceneTree
const W := 1536
const H := 1024

func _initialize()->void:
	bake.call_deferred()

func bake()->void:
	root.transparent_bg=true
	var world:=Node3D.new()
	root.add_child(world)
	var ranges=load("res://scripts/cloud_dock_range.gd")
	var scenery:Node3D=ranges.install(world,false)
	var cam:=Camera3D.new()
	world.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect=Camera3D.KEEP_HEIGHT
	cam.far=185.0
	cam.make_current()
	var forward:Vector3=ranges.AHEAD.normalized()
	var right:=forward.cross(Vector3.UP)
	var columns:=[
		["FarWest",ranges.EYE+forward*247.0-right*149.0,222.0,56.0],
		["FarEast",ranges.EYE+forward*256.0+right*159.0,232.0,60.0],
		["NearRavine",ranges.EYE+forward*175.0-right*105.0,166.0,46.0],
	]
	for row:Array in columns:
		for child in scenery.get_children():
			if child is MeshInstance3D:child.visible=child.name==row[0]
		var mesh:=scenery.get_node(row[0]) as MeshInstance3D
		var m:=mesh.material_override as ShaderMaterial
		m.set_shader_parameter("bake_card",true)
		m.set_shader_parameter("bake_rock",load("res://assets/textures/cloud_dock_stone/headwall_albedo.webp"))
		var focus:Vector3=row[1]+Vector3.UP*float(row[3])
		var eye:=focus-forward*92.0
		cam.look_at_from_position(eye,focus)
		cam.size=float(row[2])*float(H)/float(W)
		for n in 3:
			await process_frame
			await RenderingServer.frame_post_draw
		var file:=OS.get_environment("SHOT_DIR").path_join("ridge_bake_"+str(row[0])+".png")
		var img:=root.get_texture().get_image()
		assert(img.get_size()==Vector2i(W,H) and img.save_png(file)==OK)
		print("RIDGE BAKE ",row[0]," ",img.get_size())
	quit(0)
