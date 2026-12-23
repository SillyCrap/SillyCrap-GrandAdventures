extends SceneTree
## What sculpt_court.py worked out, as Godot likes it: godot --headless --path . --script res://tools/land/sculpt_court.gd -- court.bin
const TO := "res://assets/models/hive/"
var f: FileAccess
func _initialize() -> void: _run.call_deferred()
func _next() -> PackedByteArray: return f.get_buffer(f.get_32())


## With plainer versions of itself inside, for further off.
func _save(name: String, a: Array, flags := 0, lods := true) -> void:
	var own := {}
	if lods:
		var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, "", flags); im.generate_lods(60.0, 25.0, [])
		for l in im.get_surface_lod_count(0): var q := im.get_surface_lod_indices(0, l); if q.size() > 900: own[im.get_surface_lod_size(0, l)] = q
	var out := ArrayMesh.new(); out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], own, flags); out.resource_name = name; ResourceSaver.save(out, TO + name + ".res", ResourceSaver.FLAG_COMPRESS)
	print(name, " ", a[Mesh.ARRAY_INDEX].size() / 3, " triangles; plainer: ", own.values().map(func(q): return q.size() / 3))


func _run() -> void:
	f = FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.READ); var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _next().to_vector3_array(); a[Mesh.ARRAY_NORMAL] = _next().to_vector3_array(); a[Mesh.ARRAY_TEX_UV] = _next().to_vector2_array(); a[Mesh.ARRAY_BONES] = _next().to_int32_array(); a[Mesh.ARRAY_WEIGHTS] = _next().to_float32_array()
	var hollow := _next().to_float32_array(); var c := PackedColorArray(); for h in hollow: c.append(Color(h, h, h)); 
	a[Mesh.ARRAY_COLOR] = c; a[Mesh.ARRAY_CUSTOM0] = _next().to_float32_array(); a[Mesh.ARRAY_INDEX] = _next().to_int32_array(); _save("turtle", a, Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	a = []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = _next().to_vector3_array(); a[Mesh.ARRAY_NORMAL] = _next().to_vector3_array(); a[Mesh.ARRAY_TEX_UV] = _next().to_vector2_array(); var hem := _next().to_float32_array(); var uv2 := PackedVector2Array(); for h in hem: uv2.append(Vector2(h, 0))
	a[Mesh.ARRAY_TEX_UV2] = uv2; a[Mesh.ARRAY_INDEX] = _next().to_int32_array(); _save("quilt", a); var bytes := _next(); var side := int(sqrt(bytes.size() / 4.0)); ResourceSaver.save(ImageTexture.create_from_image(Image.create_from_data(side, side, false, Image.FORMAT_RGBA8, bytes)), TO + "quilt_patches.res", ResourceSaver.FLAG_COMPRESS)
	# what there is to stand on: the quilt, and as much of the turtle as isn't under it
	var cloth := _next().to_vector3_array(); var over := TriangleMesh.new(); over.create_from_faces(cloth); var cave: GDScript = load("res://scripts/world/queen_cave.gd"); var place := Transform3D(Basis(Vector3.UP, PI * 0.25) * Basis.from_scale(cave.TURTLE_SIZE), cave.TURTLE); var him: PackedVector3Array = load(TO + "turtle_solid.res").get_faces(); var bare := PackedVector3Array()
	for i in range(0, him.size(), 3):
		var t := [place * him[i], place * him[i + 1], place * him[i + 2]]; var hidden := true
		for q: Vector3 in t: var hit := over.intersect_ray(Vector3(q.x, 20.0, q.z), Vector3.DOWN); hidden = hidden and not hit.is_empty() and q.y > hit.position.y - 1.2
		if not hidden: bare.append_array(t)
	print("to stand on: ", cloth.size() / 3, " of quilt, ", bare.size() / 3, " of ", him.size() / 3, " of turtle"); cloth.append_array(bare)
	var solid := ConcavePolygonShape3D.new(); solid.set_faces(cloth); solid.backface_collision = true; ResourceSaver.save(solid, TO + "court_solid.res", ResourceSaver.FLAG_COMPRESS)
	a = []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = _next().to_vector3_array(); a[Mesh.ARRAY_NORMAL] = _next().to_vector3_array(); a[Mesh.ARRAY_COLOR] = _next().to_color_array(); a[Mesh.ARRAY_INDEX] = _next().to_int32_array(); _save("throne", a); var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a); im.generate_lods(60.0, 25.0, []); var plain: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for l in im.get_surface_lod_count(0): var q := im.get_surface_lod_indices(0, l); if q.size() / 3 > 1000: plain = q
	var faces := PackedVector3Array(); for k in plain: faces.append(a[Mesh.ARRAY_VERTEX][k])
	solid = ConcavePolygonShape3D.new(); solid.set_faces(faces); solid.backface_collision = true; ResourceSaver.save(solid, TO + "throne_solid.res", ResourceSaver.FLAG_COMPRESS)
	a = []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = _next().to_vector3_array(); a[Mesh.ARRAY_NORMAL] = _next().to_vector3_array(); a[Mesh.ARRAY_TEX_UV] = _next().to_vector2_array(); a[Mesh.ARRAY_INDEX] = _next().to_int32_array(); _save("cushion", a)
	var rim := Resource.new(); rim.set_meta("cord", _next().to_vector3_array()); ResourceSaver.save(rim, TO + "cushion_cord.res"); quit()
