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
	st.set_smooth_group(0)
	const COLS := 47
	var levels := PackedFloat32Array([-0.82, -0.05, 0.66, 1.22, 1.94, 2.49, 3.08, 3.63,
		4.13, 4.58, 5.05, 5.64, 6.31, 7.09, 7.88, 9.12, 10.6, 12.55, 15.62, 19.4, 24.1, 29.7])
	var face_grid := PackedVector3Array()
	face_grid.resize(COLS * levels.size())
	for row in levels.size():
		for col in COLS:
			var x := lerpf(-17.2, 18.1, float(col) / (COLS - 1))
			var h := levels[row] + sin(x * 0.52 + row * 1.31) * (0.11 + float(row) * 0.006)
			var y: float = mouth.y + h
			var z := _face_depth(terrain, mouth, x, h)
			face_grid[row * COLS + col] = Vector3(mouth.x + x, y, z)
	# A short relaxation pass irons out the sampling grid at the join, but not
	# the authored seams or bearing ledges around the mouth.
	var settled := face_grid.duplicate()
	for row in range(1, levels.size() - 1):
		for col in range(1, COLS - 1):
			var i := row * COLS + col
			var at := face_grid[i]
			var support := (face_grid[i - COLS].z + face_grid[i + COLS].z + face_grid[i - 1].z + face_grid[i + 1].z) * 0.25
			var blend := 0.53 * smoothstep(4.1, 10.8, absf(at.x - mouth.x) + maxf(0.0, at.y - mouth.y - 5.0) * 0.74)
			at.z = lerpf(at.z, support, blend)
			settled[i] = at
	face_grid = settled
	for row in levels.size() - 1:
		for col in COLS - 1:
			var i := row * COLS + col
			_face_triangle(st, mouth, face_grid[i], face_grid[i + 1], face_grid[i + COLS])
			_face_triangle(st, mouth, face_grid[i + 1], face_grid[i + COLS + 1], face_grid[i + COLS])
	st.generate_normals()
	var headwall := MeshInstance3D.new()
	headwall.mesh = st.commit()
	var exterior := stone_material()
	exterior.set_shader_parameter("cliff_side", 1.0)
	headwall.material_override = exterior
	headwall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	root.add_child(headwall)
	# Partly buried shaly toes continue the horizontal ledges into the path shoulders.
	for wing: float in [-1.0, 1.0]:
		for j in 5:
			var along := wing * (4.74 + float(j) * 1.74)
			var x := mouth.x + along
			var z := _face_depth(terrain, mouth, along, 0.30) + 0.22 + sin(j * 1.82 + wing) * 0.44
			var y := terrain.ground_y(x, z) - 0.54
			Kit.place(root, "rocks_b" if j % 2 == 0 else "rocks_c", Vector3(x, y, z),
				0.57 + j * 1.23, 2.12 + 0.39 * j, "", 0.51 + float(j % 2) * 0.19, exterior)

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
		var rx := wing * (3.6 + (column % 3) * 0.50)
		var h := 1.19 + float(column / 3) * 0.50 + (column % 2) * 0.23
		var z := _face_depth(terrain, mouth, rx, h) + 0.30
		var at := Vector3(mouth.x + rx, mouth.y + h, z)
		_cell(root, at, 0.30 + 0.045 * sin(j * 1.43), wax, inset)
	for wing: float in [-1.0, 1.0]:
		for j in 3:
			var x := wing * (3.38 + j * 0.54)
			var h := 4.22 + 0.38 * sin(j + wing)
			var at := Vector3(mouth.x + x, mouth.y + h, _face_depth(terrain, mouth, x, h) + 0.34)
			var length := 0.88 + float(j % 2) * 0.44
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


static func _face_triangle(st: SurfaceTool, mouth: Vector3, a: Vector3, b: Vector3, c: Vector3) -> void:
	# Clip exactly where the clear tunnel opening crosses a stone facet, instead
	# of throwing away a full triangle and leaving sawteeth round the opening.
	var triangle: Array[Vector3] = [a, c, b]
	var edge: Array[Vector3] = []
	for i in 3:
		var v := triangle[i]
		var next := triangle[(i + 1) % 3]
		var dv := _portal_edge(v - mouth)
		var dn := _portal_edge(next - mouth)
		if dv >= 0.0:
			edge.append(v)
		if (dv < 0.0) != (dn < 0.0):
			edge.append(v.lerp(next, clampf(dv / (dv - dn), 0.0, 1.0)))
	# The previous full-height patch hid against a single tall wall. With
	# the new foothills exposed, taper this local outcrop instead of leaving
	# a flat-topped, vertical backdrop floating in front of the rock behind it.
	var crown_edge: Array[Vector3] = []
	for i in edge.size():
		var v := edge[i]
		var following := edge[(i+1) % edge.size()]
		var dv := _outcrop_edge(v-mouth)
		var dn := _outcrop_edge(following-mouth)
		if dv >= 0.0:
			crown_edge.append(v)
		if (dv < 0.0) != (dn < 0.0):
			crown_edge.append(v.lerp(following,clampf(dv/(dv-dn),0.0,1.0)))
	for i in range(1, crown_edge.size() - 1):
		for v: Vector3 in [crown_edge[0], crown_edge[i], crown_edge[i + 1]]:
			st.set_uv(Vector2(v.x + v.y * 0.28, v.z + v.y * 0.35) * 0.29)
			st.add_vertex(v)


static func _outcrop_edge(p: Vector3) -> float:
	var wing := absf(p.x + 0.65)
	var shoulder := 1.0 - smoothstep(4.0,18.0,wing)
	var cap := 2.5 + 10.3*shoulder + sin(p.x*0.63+0.21)*1.24 + sin(p.x*1.19)*0.45
	return cap - p.y


static func _portal_edge(m: Vector3) -> float:
	var span := 3.55 + sin(m.y * 1.7) * 0.08
	var u := absf(m.x + 0.12 * sin(m.y * 1.33)) / span
	var crown := 2.93 + sqrt(maxf(0.0, 1.0 - u * u)) * 2.37
	return maxf((u - 1.0) * span, m.y - (crown + 0.13 * sin(m.x * 2.57 + 0.6)))


static func _face_depth(terrain: Terrain, mouth: Vector3, x: float, h: float) -> float:
	var world_x := mouth.x + x
	var world_y := mouth.y + h
	var near := mouth.z + 1.2
	var behind := near - 27.6
	for j in 25:
		var z := near - (float(j) + 1.0) * 1.15
		if terrain.ground_y(world_x, z) > world_y:
			var lo := z
			var hi := z + 1.15
			for k in 5:
				var at := (lo + hi) * 0.5
				if terrain.ground_y(world_x, at) > world_y:
					lo = at
				else:
					hi = at
			behind = (lo + hi) * 0.5
			break
	var seam_shift := cos(x * 0.52 + h * 0.78) * 0.53 + sin(x * 1.38 - h * 0.91) * 0.23
	var bands := sin(h * 1.77 + x * 0.24) * 0.40 + sin(h * 0.68 + 0.55) * 0.36
	var asymmetric := 1.0 - smoothstep(4.35, 14.4, absf(x + h * 0.12))
	var fade := 1.0 - smoothstep(5.25, 13.4, h)
	var stone_front := mouth.z + 0.22 - maxf(h, 0.0) * 0.19 + seam_shift + bands
	return lerpf(behind - 1.55, stone_front, asymmetric * fade)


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
uniform float cliff_side = 0.0;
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
	vec3 slate = mix(vec3(0.185, 0.165, 0.149), vec3(0.22, 0.22, 0.247), cliff_side);
	vec3 warm_shelf = mix(vec3(0.56, 0.49, 0.39), vec3(0.55, 0.53, 0.55), cliff_side);
	vec3 shale = mix(slate, warm_shelf, grain);
	float lichen = smoothstep(0.65, 0.83, grain3(p * 0.54)) * 0.32;
	ALBEDO = mix(shale, vec3(0.32, 0.28, 0.21), lichen);
	ROUGHNESS = mix(0.97, 0.76, grain);
}

"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	return mat
