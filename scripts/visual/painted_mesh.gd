extends RefCounted
## One opaque surface for painted wood, masonry and metal trim. The palette
## is in sRGB. Face normals are explicit so highlights stop at the joinery.

var st := SurfaceTool.new()
static var _finish: StandardMaterial3D

func _init() -> void:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)


func tri(a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	st.set_color(tint)
	st.set_normal((c-a).cross(b-a).normalized())
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	st.set_color(tint)
	st.set_normal((c-a).cross(b-a).normalized())
	for v in [a,b,c,a,c,d]:
		st.add_vertex(v)


func box(at: Vector3, size: Vector3, tint: Color, basis := Basis.IDENTITY) -> void:
	var x := basis.x * size.x * .5
	var y := basis.y * size.y * .5
	var z := basis.z * size.z * .5
	quad(at-x-y+z, at-x+y+z, at+x+y+z, at+x-y+z, tint)
	quad(at+x-y-z, at+x+y-z, at-x+y-z, at-x-y-z, tint)
	quad(at+x-y+z, at+x+y+z, at+x+y-z, at+x-y-z, tint)
	quad(at-x-y-z, at-x+y-z, at-x+y+z, at-x-y+z, tint)
	quad(at-x+y+z, at-x+y-z, at+x+y-z, at+x+y+z, tint)
	quad(at-x-y-z, at-x-y+z, at+x-y+z, at+x-y-z, tint)


func beam(a: Vector3, b: Vector3, width: float, height: float, tint: Color) -> void:
	var dir := (b-a).normalized()
	var up := Vector3.UP if absf(dir.y) < .999 else Vector3.BACK
	box((a+b)*.5, Vector3(width,height,a.distance_to(b)), tint, Basis.looking_at(dir,up))


func finish(material: Material = null) -> ArrayMesh:
	st.index()
	var mesh := st.commit()
	if material == null:
		if _finish == null:
			_finish = StandardMaterial3D.new()
			_finish.vertex_color_use_as_albedo = true
			_finish.vertex_color_is_srgb = true
			_finish.roughness = .84
		material = _finish
	# A deliberately empty scenic batch has no surface to paint.
	if mesh.get_surface_count()>0:mesh.surface_set_material(0,material)
	return mesh


func install(parent: Node3D, label: String, material: Material = null, shadows := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = finish(material)
	if not shadows:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node
