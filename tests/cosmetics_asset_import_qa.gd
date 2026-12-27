extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var args = OS.get_cmdline_user_args()
	var root = args[0] if not args.is_empty() else ProjectSettings.globalize_path("res://assets/models/cosmetics")
	var files := ["lantern_party_balloon", "walter_cloud_helmet", "ralph_squeak_boot_left", "ralph_squeak_boot_right"]
	for f in files:
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		var err := doc.append_from_file(root.path_join(f + ".glb"), state)
		if err != OK:
			print("FAIL import ", f, " ", err)
			quit(1)
			return
		var scene := doc.generate_scene(state)
		get_root().add_child(scene)
		var nodes := scene.find_children("*", "MeshInstance3D", true, false)
		var bb := AABB()
		var first := true
		var surf := 0
		var tris := 0
		for node in nodes:
			var aabb: AABB = node.global_transform * node.get_aabb()
			bb = aabb if first else bb.merge(aabb)
			first = false
			var mesh: Mesh = node.mesh
			surf += mesh.get_surface_count()
			for s in mesh.get_surface_count():
				var arr = mesh.surface_get_arrays(s)
				tris += arr[Mesh.ARRAY_INDEX].size() / 3
				var mat = mesh.surface_get_material(s)
				if not mat is StandardMaterial3D:
					print("FAIL native StandardMaterial3D ", f, " ", s)
					quit(1)
					return
		if f == "walter_cloud_helmet":
			var rotor := scene.find_child("Rotor", true, false) as MeshInstance3D
			if rotor == null or not rotor.position.is_equal_approx(Vector3(-0.005, 0.503, 0.089)):
				print("FAIL rotor name/pivot")
				quit(1)
				return
			var shell := rotor.get_parent() as Node3D
			var before := shell.transform
			rotor.rotate_y(PI / 3)
			if shell.transform != before or not rotor.position.is_equal_approx(Vector3(-0.005, 0.503, 0.089)):
				print("FAIL rotor independent transform")
				quit(1)
				return
		print("PASS ",f, " meshes=",nodes.size()," surfaces=",surf," triangles=",tris," AABB=",bb)
		if nodes.size()!=(2 if f == "walter_cloud_helmet" else 1) or bb.size.x <= 0.0 or bb.size.y <= 0.0 or bb.size.z <= 0.0 or tris < 100 or tris > 18000:
			print("FAIL mesh budget or bounds")
			quit(1)
			return
		scene.free()
	print("Native glTF four model imports PASS")
	quit()
