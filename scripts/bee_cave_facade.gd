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
			var asymmetric := sin(a * 3.0 + 0.73) * 0.21 + sin(a * 9.0 - 0.62) * 0.12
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
			for v in [a, c, b, b, c, d]:
				st.set_smooth_group(-1)
				st.set_uv(Vector2(v.x + v.y * 0.33, v.z + v.y * 0.38) * 0.22)
				st.add_vertex(v)
	st.generate_normals()
	var headwall := MeshInstance3D.new()
	headwall.mesh = st.commit()
	headwall.material_override = stone_material()
	headwall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	root.add_child(headwall)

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
void fragment() {
	vec3 p = stone_at;
	float strata = sin(p.y * 2.9 + sin(p.x * 0.56 + p.z * 0.25) * 0.63 + p.x * 0.24);
	float rockgrain = sin(p.x * 15.4 + p.z * 12.8) * sin(p.y * 14.2 - p.x * 4.0) * 0.08;
	float longgrain = sin(p.z * 1.85 - p.y * 1.19 + sin(p.x * 0.81) * 1.21) * 0.15;
	float grain = 0.5 + strata * 0.18 + rockgrain + longgrain;
	vec3 shale = mix(vec3(0.155, 0.145, 0.134), vec3(0.43, 0.36, 0.25), clamp(grain, 0.0, 1.0));
	float lichen = smoothstep(0.58, 0.84, sin(p.x * 0.72) * sin(p.y * 0.47 + p.z * 0.98));
	ALBEDO = mix(shale, vec3(0.27, 0.29, 0.15), lichen * 0.44);
	ROUGHNESS = mix(0.92, 0.78, smoothstep(0.22, 0.71, grain));
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	return mat
