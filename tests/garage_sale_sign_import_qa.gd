extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var path := args[0] if not args.is_empty() else ProjectSettings.globalize_path("res://assets/models/cosmetics/garage_sale_sign.glb")
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	if document.append_from_file(path, state) != OK:
		print("FAIL glTF file")
		quit(1)
		return
	var sign := document.generate_scene(state)
	get_root().add_child(sign)
	var meshes := sign.find_children("*", "MeshInstance3D", true, false)
	var marker := sign.find_child("PosterMount", true, false) as Node3D
	var okay := meshes.size() == 1 and marker != null
	var n := 0
	var textured_pbr := 0
	var bounds := AABB()
	if okay:
		var actual := meshes[0] as MeshInstance3D
		bounds = actual.global_transform * actual.mesh.get_aabb()
		for i in actual.mesh.get_surface_count():
			var data := actual.mesh.surface_get_arrays(i)
			n += int(data[Mesh.ARRAY_INDEX].size() / 3)
			var material := actual.mesh.surface_get_material(i) as StandardMaterial3D
			if material and material.albedo_texture != null and material.normal_texture != null and material.roughness_texture != null:
				textured_pbr += 1
		okay = textured_pbr == 3 and n < 13000 and bounds.size.x < 1.1 and bounds.size.y < 1.4 and bounds.size.z < .31 and bounds.position.y > -.01
		okay = okay and marker.position.is_equal_approx(Vector3(0,.402,.071))
		var poster_width := .335
		var poster_height := poster_width * 4.0 / 3.0
		var tilt := deg_to_rad(7.0)
		var crooked_h := poster_height*cos(tilt) + poster_width*sin(tilt)
		var crooked_w := poster_width*cos(tilt) + poster_height*sin(tilt)
		okay = okay and marker.position.y + crooked_h*.5 < .66 and marker.position.y - crooked_h*.5 > .145 and crooked_w < .49
		print("sign mesh surfaces=",actual.mesh.get_surface_count()," triangles=",n," bounds=",bounds," marker=",marker.position," PBR surfaces=",textured_pbr)
	sign.free()
	print("Garage Sale sign native import + poster mount ", "PASS" if okay else "FAIL")
	quit(0 if okay else 1)
