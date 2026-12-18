extends RefCounted
## Cut-stone mouth over a continuous sheet of water. It's dressing,
## not a playable tunnel or a new collider at the map edge.
static func place(parent: Node3D, at: Vector3, facing: Vector3, half_width: float, label: String) -> Node3D:
	var mouth := Node3D.new()
	mouth.name = label
	mouth.position = at
	mouth.rotation.y = atan2(facing.x, facing.z)
	parent.add_child(mouth)
	var stone := Mats.stone()
	var shadow := StandardMaterial3D.new()
	shadow.albedo_color = Color(0.036, 0.050, 0.060)
	shadow.roughness = 0.96
	const RISE := 1.24
	const RIM := 0.36
	var lintel := SurfaceTool.new()
	lintel.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:
		var a := PI * float(i) / 9.0
		var b := PI * float(i+1) / 9.0
		var inner_a := Vector2(cos(a)*half_width, sin(a)*RISE)
		var inner_b := Vector2(cos(b)*half_width, sin(b)*RISE)
		var outer_a := Vector2(cos(a)*(half_width+RIM), sin(a)*(RISE+RIM))
		var outer_b := Vector2(cos(b)*(half_width+RIM), sin(b)*(RISE+RIM))
		var brick := (outer_a + outer_b + inner_a + inner_b) * 0.25
		inner_a = inner_a.lerp(brick, 0.025); inner_b = inner_b.lerp(brick, 0.025)
		outer_a = outer_a.lerp(brick, 0.022); outer_b = outer_b.lerp(brick, 0.022)
		var quad := [inner_a, inner_b, outer_b, outer_a]
		_quad(lintel, _v(quad[0],0.08), _v(quad[1],0.08), _v(quad[2],0.08), _v(quad[3],0.08))
		_quad(lintel, _v(quad[1],0.08), _v(quad[0],0.08), _v(quad[0],-0.83), _v(quad[1],-0.83))
		_quad(lintel, _v(quad[3],0.08), _v(quad[2],0.08), _v(quad[2],-0.83), _v(quad[3],-0.83))
	lintel.generate_normals()
	var shell := MeshInstance3D.new()
	shell.mesh = lintel.commit()
	shell.material_override = stone
	mouth.add_child(shell)
	for sign_: float in [-1.0,1.0]:
		Architecture._box(mouth,Vector3(0.48,0.92,1.22),
			Vector3(sign_*(half_width+0.19),-0.34,-0.45),stone)
	var recess := SurfaceTool.new()
	recess.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:
		recess.add_vertex(Vector3(0,-0.06,-0.72))
		for j in [i+1,i]:
			var angle := PI * float(j)/9.0
			recess.add_vertex(Vector3(cos(angle)*(half_width+0.05), sin(angle)*RISE,-0.72))
	recess.generate_normals()
	var darkness := MeshInstance3D.new()
	darkness.mesh = recess.commit()
	darkness.material_override = shadow
	mouth.add_child(darkness)
	return mouth

static func _v(p: Vector2, z: float) -> Vector3:
	return Vector3(p.x,p.y,z)

static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for p: Vector3 in [a,b,c,a,c,d]:
		st.set_uv(Vector2(p.x+p.z*0.7,p.y+p.z*0.4))
		st.add_vertex(p)
