extends Node3D
## The strip that joins the town's land to the high mountain's along z = -240. They're drawn on grids of different
## spacing (1.25 m with the crags pushed about, and 4 m), so between shared points their edges part by anything up to a
## metre on a cliff: you could see under the land there. This runs down both edges at once and fills in between them,
## to look at and to stand on.

const EDGE_Z := -240.0


func build(town, high) -> Node3D:
	name = "LandSeam"
	var near := PackedVector3Array()                                      # the town's edge, as it's drawn
	var verts: PackedVector3Array = town.visual_surface_vertices()
	var across: int = (town.w - 1) * town.SUB + 1
	for i in across:
		near.append(verts[i])
	var far := PackedVector3Array()                                       # the mountain's
	for i in high.w:
		var x: float = high.X0 + i * high.STEP
		if x >= town.X0 - high.STEP and x <= town.X1 + high.STEP:
			far.append(Vector3(x, high.heights[(high.d - 1) * high.w + i], EDGE_Z))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var solid := PackedVector3Array()
	var a := 0; var b := 0
	while a < near.size() - 1 or b < far.size() - 1:
		var third: Vector3
		var from := [near[a], far[b]]
		if b >= far.size() - 1 or (a < near.size() - 1 and near[a + 1].x <= far[b + 1].x):
			a += 1; third = near[a]
		else:
			b += 1; third = far[b]
		var n: Vector3 = (from[1] - from[0]).cross(third - from[0])
		if n.length_squared() < 1e-8:
			continue
		n = n.normalized()
		if n.y < 0.0 or (absf(n.y) < 0.05 and n.z < 0.0):
			n = -n
		for turn in [[from[0], from[1], third], [from[0], third, from[1]]]:      # (seen from either side: it's a crack, not a hill)
			for v: Vector3 in turn:
				st.set_normal(n)
				st.set_color(Color(Paths.weight(v.x, v.z), 0, 0, 0))
				st.add_vertex(v)
				solid.append(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = town.land_material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var body := StaticBody3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(solid)
	var cs := CollisionShape3D.new(); cs.shape = shape
	body.add_child(cs)
	add_child(body)
	return self
