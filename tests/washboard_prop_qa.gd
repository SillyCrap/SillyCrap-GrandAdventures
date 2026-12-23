extends SceneTree
var passes := 0
var failures := 0
var positions := PackedVector3Array()
var triangles := 0
var meshes := 0
var pbr := false
func check(ok: bool, name: String) -> void:
	if ok:
		passes += 1
		print("PASS ", name)
	else:
		failures += 1
		push_error(name)
func walk(n: Node3D) -> void:
	if n is MeshInstance3D:
		meshes += 1
		for s in n.mesh.get_surface_count():
			var a: Array = n.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ids: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			triangles += (ids.size() if ids.size() else v.size()) / 3
			for q in v:
				positions.append(n.global_transform * q)
			var m := n.mesh.surface_get_material(s) as StandardMaterial3D
			if m and m.albedo_texture and m.normal_enabled and m.normal_texture and m.roughness_texture:
				pbr = m.albedo_texture.get_width() == 1024 and m.albedo_texture.get_height() == 2048
	for c in n.get_children():
		if c is Node3D: walk(c)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var path := "res://assets/shared/world_detail/bog_props/washboard.glb"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--source="): path = arg.trim_prefix("--source=")
	var packed := load(path) as PackedScene
	check(packed != null, "editor-imported scene available")
	if packed:
		var imported := packed.instantiate()
		imported.free()
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	check(doc.append_from_file(path,state) == OK, "direct raw GLB load")
	var root := doc.generate_scene(state)
	check(is_instance_valid(root), "generate scene")
	if not root:
		quit(1)
		return
	get_root().add_child(root)
	walk(root)
	check(meshes == 1, "one continuous mesh")
	check(triangles == 71456, "all authored triangles intact")
	check(pbr,"1024x2048 real-grain albedo + relief + roughness")
	var lo := Vector3(INF,INF,INF)
	var hi := Vector3(-INF,-INF,-INF)
	for p in positions:
		lo = lo.min(p)
		hi = hi.max(p)
	var b := hi-lo
	print("bounds ",lo," ",hi," size ",b)
	check(abs(lo.y) < .0001,"ground origin")
	check(b.x > .25 and b.x < .28 and b.y > .53 and b.y < .55 and b.z > .024 and b.z < .045,"real metre silhouette")
	# True front +Z relief, sample the central band in the source mesh.
	var rows: Array[Vector3] = []
	for p in positions:
		if abs(p.x) < .003 and p.z > .003 and p.y > .07 and p.y < .44:
			rows.append(p)
	rows.sort_custom(func(a,b):return a.y < b.y)
	var crests := 0
	var unique: Array[Vector3] = []
	for r in rows:
		if unique.is_empty() or abs(unique[-1].y-r.y) > .00001: unique.append(r)
	for i in range(1,unique.size()-1):
		if unique[i].z > unique[i-1].z and unique[i].z > unique[i+1].z:crests += 1
	print("central relief maxima ",crests)
	check(crests >= 21 and crests <= 27,"physical carved ridges")
	print("PASS TOTAL ",passes," FAILURES ",failures)
	root.queue_free()
	quit(int(failures>0))
