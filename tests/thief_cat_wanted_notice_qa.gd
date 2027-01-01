extends SceneTree
const NOTICE = preload("res://scripts/thief_cat_wanted_notice.gd")
var checks := 0
var failures := 0
func check(p: bool, message: String) -> void:
	checks += 1
	if not p:
		failures += 1
		printerr("FAIL: ",message)
	else:
		print("PASS: ",message)
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var station := Node3D.new()
	root.add_child(station)
	station.position = Vector3(-162,-31.15,-40)
	station.rotation.y = PI * .5
	var board := Node3D.new()
	board.position = Vector3(-3.67,1.18,1.96)
	board.rotation.y = -.17
	station.add_child(board)
	var rear := NOTICE.mount(station, Vector3(-.45,1.38,-2.263), PI, .70, 0.0)
	var roadside := NOTICE.mount(board, Vector3(0,0,-.086), PI, .58, 2.3, false)
	check(rear != null and roadside != null, "two actual mounted notice instances")
	if rear == null or roadside == null:
		quit(1)
		return
	for notice in [rear,roadside]:
		var surface := notice.get_node("OriginalHanddrawnArtCrumpledPaper") as MeshInstance3D
		var m := surface.mesh as ArrayMesh
		var mat := surface.material_override as StandardMaterial3D
		check(notice.get_meta("source_art") == NOTICE.SOURCE and mat.albedo_texture == NOTICE._art_texture(), "shared source-art texture cache")
		check(mat.albedo_texture.get_width() == 1728 and mat.albedo_texture.get_height() == 2304, "source resolution unchanged")
		check(mat.albedo_texture.get_image().has_mipmaps(), "world-space texture preserves mipmaps")
		check(mat.albedo_texture is CompressedTexture2D and mat.albedo_texture.resource_path==NOTICE.SOURCE,"reuses exact native lossless imported texture without runtime GPU readback")
		var arrays := m.surface_get_arrays(0)
		var vs: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var ns: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var span := m.get_aabb()
		check(indices.size() == NOTICE.GRID_X * NOTICE.GRID_Y * 6, "complete grid; genuine folds")
		check(span.position.z >= .0059 and span.size.z > .04, "visible raised edges clear backing")
		var lo := Vector2(1,1)
		var hi := Vector2.ZERO
		var min_normal_z := 1.0
		for i in vs.size():
			lo = lo.min(uv[i])
			hi = hi.max(uv[i])
			min_normal_z = minf(min_normal_z, ns[i].z)
		check(lo.is_equal_approx(Vector2.ZERO) and hi.is_equal_approx(Vector2.ONE), "uncropped artwork UV corners")
		check(min_normal_z > .15, "all surface normals orient toward viewer")
		check(notice.find_children("PaperTack*","MeshInstance3D",true,false).size() == 2, "two fixture tacks")
		check(notice.find_children("*","CollisionShape3D",true,false).is_empty(), "decorative notice adds no blocked paths")
	check(rear.has_node("WeatheredTimberBacking") and not roadside.has_node("WeatheredTimberBacking"), "rear mount has own backing, billboard uses existing timber")
	check(absf(rear.position.x - (-1.38)) > (.64 + .775) * .5, "separated from Karlson rear notice")
	check(rear.transform.basis.z.z < -.99 and roadside.transform.basis.z.z < -.99, "outward rear/billboard facing")
	check(roadside.position.z < -.08, "rear billboard sheet clears original sign body")
	print("THIEF CAT NOTICE QA ",checks-failures,"/",checks)
	station.queue_free()
	quit(1 if failures else 0)
