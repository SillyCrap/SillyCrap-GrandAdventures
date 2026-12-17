extends RefCounted
class_name BeeCaveFacade
## A fractured outcrop shaped round the tunnel, not a stack of reused props.
## All trim is local art; BeeCavePassage owns the floor clearance.

static func add_to(parent: Node3D, terrain: Terrain, mouth: Vector3) -> void:
	var root := Node3D.new()
	root.name = "HoneySeamHeadwall"
	parent.add_child(root)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var contours: Array[PackedVector3Array] = []
	const N := 23
	for ring in 4:
		var row := PackedVector3Array()
		for i in N + 1:
			var a := PI * float(i) / N
			var asymmetric := sin(a * 3.0 + 0.73) * 0.30 + sin(a * 9.0 - 0.62) * 0.19 + sin(a * 15.0 + ring * 3.0) * 0.078
			var x := cos(a) * (3.29 + float(ring) * 3.12 + asymmetric * (1.0 + ring * 0.8))
			x += (1.0 - sin(a)) * (0.09 + ring * 0.22)
			var z := -0.24 - float(ring) * float(ring) * 1.42 + asymmetric * (1.10 + ring * 0.95)
			var base := terrain.ground_y(mouth.x + x, mouth.z + z) - 0.64
			var peak := mouth.y + (5.47 + float(ring) * 4.52) * pow(sin(a), 0.86)
			# Seat the toes in the hill and drive the outer rim well behind the cliff face.
			var y := lerpf(peak + asymmetric, base, pow(absf(cos(a)), 6.0))
			if ring == 3:
				y = minf(y, base - 0.53)
			row.append(Vector3(mouth.x + x, y, mouth.z + z))
		contours.append(row)
	for i in contours.size() - 1:
		for j in N:
			var a := contours[i][j]
			var b := contours[i][j + 1]
			var c := contours[i + 1][j]
			var d := contours[i + 1][j + 1]
			for v in [a, b, c, b, d, c]:
				st.set_smooth_group(-1)
				st.set_uv(Vector2(v.x + v.y * 0.33, v.z + v.y * 0.38) * 0.22)
				st.add_vertex(v)
	st.generate_normals()
	var headwall := MeshInstance3D.new()
	headwall.mesh = st.commit()
	headwall.material_override = stone_material()
	headwall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	root.add_child(headwall)
	# Smaller footing boulders interrupt the face's edge without covering the opening.
	for wing: float in [-1.0, 1.0]:
		for j in 4:
			var x := mouth.x + wing * (5.18 + float(j) * 1.61)
			var z := mouth.z + 0.38 - float(j) * 1.02 + sin(j * 1.80 + wing)
			var y := terrain.ground_y(x, z) - 0.57
			Kit.place(root, "rocks_b" if j % 2 == 0 else "rocks_c", Vector3(x, y, z),
				0.52 + j * 1.26, 2.22 + 0.46 * j, "", 0.69 + float(j % 2) * 0.23, stone_material())

	# Uneven comb pockets in the wall beside the doorway: keep the silhouette unblocked.
	var wax := StandardMaterial3D.new()
	wax.albedo_color = Color(0.63, 0.30, 0.08)
	wax.roughness = 0.58
	var inset := StandardMaterial3D.new()
	inset.albedo_color = Color(0.21, 0.085, 0.025)
	inset.roughness = 0.93
	for j in 10:
		var wing := -1.0 if j < 6 else 1.0
		var column := j if j < 6 else j - 6
		var at := mouth + Vector3(wing * (3.60 + (column % 3) * 0.47), 1.19 + (column / 3) * 0.50 + (column % 2) * 0.23, 0.20 + 0.09 * sin(j * 1.86))
		_cell(root, at, 0.30 + 0.045 * sin(j * 1.43), wax, inset)
	for wing: float in [-1.0, 1.0]:
		for j in 3:
			var at := mouth + Vector3(wing * (2.95 + j * 0.44), 4.16 + 0.19 * sin(j + wing), 0.28 + 0.16 * cos(j + wing))
			var length := 0.89 + float(j % 2) * 0.46
			var wax_fall := CylinderMesh.new()
			wax_fall.top_radius = 0.21 - float(j) * 0.026
			wax_fall.bottom_radius = 0.08
			wax_fall.height = length
			wax_fall.radial_segments = 8
			wax_fall.rings = 8
			var drip := MeshInstance3D.new()
			drip.mesh = wax_fall
			drip.position = at - Vector3.UP * length * 0.49
			drip.material_override = Valley.goop_material()
			drip.set_instance_shader_parameter("len", length)
			drip.set_instance_shader_parameter("shift", float(j + 1) * 1.61 * wing)
			drip.set_instance_shader_parameter("lands", 0.0)
			root.add_child(drip)


static func _cell(root: Node3D, at: Vector3, size: float, wax: Material, inset: Material) -> void:
	for j in 2:
		var n := MeshInstance3D.new()
		var m := CylinderMesh.new()
		m.top_radius = size * (1.0 if j == 0 else 0.76)
		m.bottom_radius = m.top_radius
		m.radial_segments = 6
		m.rings = 1
		m.height = 0.13 if j == 0 else 0.018
		m.material = wax if j == 0 else inset
		n.mesh = m
		n.rotation.x = PI * 0.5
		n.position = at + Vector3(0, 0, 0.076 if j == 1 else 0.0)
		root.add_child(n)


static func stone_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
varying vec3 stone_at;
void vertex() { stone_at = VERTEX; }
float grain3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 taps = vec4(dot(i, vec3(127.1, 311.7, 73.6)));
	taps += vec4(0.0, 127.1, 311.7, 438.8);
	vec4 lo = fract(sin(taps) * 43758.5453);
	vec4 hi = fract(sin(taps + 73.6) * 43758.5453);
	vec4 v = mix(lo, hi, f.z);
	return mix(mix(v.x, v.y, f.x), mix(v.z, v.w, f.x), f.y);
}
void fragment() {
	vec3 p = stone_at;
	float rockgrain = grain3(p * 2.8) * 0.22 + grain3(p * 7.2) * 0.13 + grain3(p * 0.46) * 0.33;
	float height_bands = p.y * 0.72 + p.x * 0.16 + (grain3(p * 0.30) - 0.5) * 1.24;
	float seamline = pow(1.0 - abs(sin(height_bands * 3.14)), 3.4) * 0.28;
	float grain = clamp(0.32 + rockgrain - seamline, 0.0, 1.0);
	vec3 slate = vec3(0.185, 0.165, 0.149);
	vec3 warm_shelf = vec3(0.56, 0.49, 0.39);
	vec3 shale = mix(slate, warm_shelf, grain);
	float lichen = smoothstep(0.65, 0.83, grain3(p * 0.54)) * 0.32;
	ALBEDO = mix(shale, vec3(0.32, 0.28, 0.21), lichen);
	ROUGHNESS = mix(0.97, 0.76, grain);
}

"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	return mat
