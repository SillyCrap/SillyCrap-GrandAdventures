extends RefCounted
class_name BeeChamberFloor
## Visual geology only. Uses the existing flat floor collider and honey geometry.
## Parent this before Valley's cave light-layer pass.

const GROUPS := [
	# x, z, peak height, peak footing radius, strike, fingers.
	[Vector2(-15.2, 17.6), 6.45, 1.65, -0.56, 5],
	[Vector2(17.3, 14.9), 4.48, 1.53, 1.25, 4],
	[Vector2(-23.8, -3.7), 5.34, 1.50, -0.14, 5],
	[Vector2(23.2, -8.9), 3.82, 1.23, 1.05, 3],
	[Vector2(-4.5, -24.0), 2.72, 1.05, -0.62, 4],
	[Vector2(5.8, -23.8), 4.85, 1.30, 0.48, 4],
]
const RINGS := [0.0, 0.13, 0.32, 0.60, 0.80, 0.96]
const PROFILE := [1.0, 0.82, 0.59, 0.48, 0.30, 0.15]

const CAVE_STONE := """
shader_type spatial;
render_mode diffuse_burley;
uniform vec3 charcoal : source_color = vec3(0.24, 0.25, 0.27);
uniform vec3 slate : source_color = vec3(0.43, 0.40, 0.37);
varying vec3 rock_p;
varying vec3 rock_n;

float rand2(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float grain(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(rand2(i), rand2(i + vec2(1.0, 0.0)), f.x),
		mix(rand2(i + vec2(0.0, 1.0)), rand2(i + vec2(1.0)), f.x), f.y);
}
void vertex() {
	rock_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	rock_n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	vec3 n = normalize(rock_n);
	float wall = 1.0 - smoothstep(0.32, 0.88, abs(n.y));
	// Jittered rock slabs, sheared and stretched along the mineral bedding.
	vec2 p = vec2(rock_p.x * 0.86 + rock_p.z * 0.51, rock_p.z * 0.86 - rock_p.x * 0.51);
	vec2 bed_p = mix(p, vec2(p.x + p.y * 0.4, rock_p.y * 1.85 + p.y * 0.22), wall);
	float wet_field = grain(bed_p * 0.41 + vec2(9.42, -1.29));
	float break_up = grain(bed_p * 1.45 + vec2(11.7));
	vec2 bend = bed_p + vec2(wet_field, grain(bed_p * 0.56 + 14.4)) * vec2(0.78, 0.65);
	vec2 plate = bend * vec2(0.65, 0.90);
	vec2 cell = floor(plate);
	vec2 f = fract(plate);
	float near_d = 9.0;
	float next_d = 9.0;
	float bed_tint = 0.4;
	vec2 nearest = vec2(0.0);
	vec2 second = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int k = -1; k <= 1; k++) {
			vec2 tile = vec2(float(k), float(j));
			vec2 key = cell + tile;
			float pick = rand2(key);
			vec2 to_site = tile + vec2(pick, rand2(key + 19.73)) * 0.70 + 0.15 - f;
			float d = dot(to_site, to_site);
			if (d < near_d) {
				next_d = near_d;
				second = nearest;
				near_d = d;
				nearest = to_site;
				bed_tint = pick;
			} else if (d < next_d) {
				next_d = d;
				second = to_site;
			}
		}
	}
	vec2 separation = second - nearest;
	float margin = (next_d - near_d) / max(0.14, length(separation));
	float crack = (1.0 - smoothstep(0.014, 0.100, margin)) * smoothstep(0.18, 0.71, break_up);
	float layer_y = fract(bend.y * 1.16 + wet_field * 0.3);
	float seam = (1.0 - smoothstep(0.018, 0.122, min(layer_y, 1.0 - layer_y))) * break_up;
	float fracture = mix(crack, seam, wall * 0.85);
	float fleck = grain(bed_p * 4.4 + 6.2) * 0.72 + grain(bed_p * 9.1 - 3.2) * 0.28;
	float wet = smoothstep(0.48, 0.86, wet_field) * (0.41 + 0.59 * break_up);
	vec3 stone = mix(charcoal, slate, clamp(0.22 + 0.39 * bed_tint + 0.19 * break_up, 0.0, 1.0));
	stone *= 0.79 + 0.40 * fleck;
	stone = mix(stone, stone * vec3(0.54, 0.63, 0.72), wet * 0.46);
	ALBEDO = stone * (1.0 - fracture * 0.49);
	ROUGHNESS = mix(0.88, 0.45, wet);
	SPECULAR = mix(0.23, 0.48, wet);
	// Slight analytical kicks across the seams; geometry itself stays at floor level.
	vec2 edge = mix(separation / max(0.14, length(separation)) * crack,
		vec2(0.0, seam * (1.0 - 2.0 * step(0.5, layer_y))), wall * 0.85);
	vec3 bump = (vec3(0.86, 0.0, 0.51) * edge.x
		+ mix(vec3(-0.51, 0.0, 0.86), vec3(0.03, 1.0, 0.05), wall) * edge.y) * 0.20;
	bump -= n * dot(n, bump);
	NORMAL = normalize((VIEW_MATRIX * vec4(n + bump, 0.0)).xyz);
}
"""

static var _stone: ShaderMaterial


static func material() -> Material:
	if _stone == null:
		var sh := Shader.new()
		sh.code = CAVE_STONE
		_stone = ShaderMaterial.new()
		_stone.shader = sh
	return _stone


static func dress(parent: Node3D, center: Vector3) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in range(GROUPS.size()):
		_build_cluster(st, i)
	st.generate_normals()
	var columns := MeshInstance3D.new()
	columns.name = "BeddedStalagmiteGroups"
	columns.mesh = st.commit()
	columns.material_override = material()
	columns.position = center
	# This is one batched visual mesh, not a second floor collider.
	parent.add_child(columns)


static func _build_cluster(st: SurfaceTool, key: int) -> void:
	var group: Array = GROUPS[key]
	var anchor: Vector2 = group[0]
	var height: float = group[1]
	var width: float = group[2]
	var strike: float = group[3]
	var fingers: int = group[4]
	var strike_vec := Vector2(cos(strike), sin(strike))
	var across := Vector2(-strike_vec.y, strike_vec.x)
	# A low, spreading mineral apron makes each silhouette appear rooted.
	_spire(st, Vector3(anchor.x, -0.11, anchor.y), width * 1.64, 0.57 + height * 0.051,
		strike + 0.2, Vector2.ZERO, key * 8 + 1, 9)
	_spire(st, Vector3(anchor.x, -0.10, anchor.y), width, height, strike,
		across * 0.22 + strike_vec * 0.41, key * 8 + 2, 8)
	for j in range(1, fingers):
		var side := -1.0 if j % 2 == 1 else 1.0
		var at := anchor + strike_vec * (float(j / 2.0) * 0.83 * side) + across * (0.37 + 0.41 * sin(j * 2.4))
		var h := height * maxf(0.20, 0.68 - float(j) * 0.12) * (0.91 + 0.18 * cos(j * 2.2 + key))
		var w := width * (0.62 - 0.065 * j)
		_spire(st, Vector3(at.x, -0.10, at.y), w, h, strike + float(j) * 0.31,
			across * (0.23 * side) + strike_vec * 0.28, key * 8 + j + 2, 6)
	# Small broken slab fragments hug the same deposition line, not the avenues.
	for j in range(3):
		var at := anchor + strike_vec * (1.80 + 0.46 * j) + across * sin(float(j) * 1.26)
		if at.length() > 28.8:
			continue
		_spire(st, Vector3(at.x, -0.11, at.y), 0.32 + width * 0.16,
			0.27 + float((j + key) % 3) * 0.15, strike - 0.12 * j,
			strike_vec * 0.15, key * 6 + j, 5)


static func _spire(st: SurfaceTool, base: Vector3, radius: float, height: float, strike: float,
		lean: Vector2, key: int, sides: int) -> void:
	var points := PackedVector3Array()
	var dir := Vector2(cos(strike), sin(strike))
	var perpendicular := Vector2(-dir.y, dir.x)
	var ring_count := 3 if height < 0.71 else RINGS.size()
	for row in range(ring_count):
		var ring := roundi(float(row) * float(RINGS.size() - 1) / float(ring_count - 1))
		var t: float = RINGS[ring]
		var r: float = PROFILE[ring]
		for j in range(sides):
			var a := TAU * float(j) / float(sides)
			var rib := 0.90 + 0.17 * sin(float(j) * 2.31 + key * 0.58)
			var bed := 1.0 + 0.115 * sin(float(ring) * 2.3 + float(j) * 1.72 + key)
			var ring_offset := (dir * cos(a) + perpendicular * sin(a) * 0.72) * radius * r * rib * bed
			ring_offset += lean * t * t
			var y := t * height + sin(a * 2.0 + key * 0.7 + ring) * minf(height * 0.076, 0.24) * sin(PI * t)
			points.append(base + Vector3(ring_offset.x, y, ring_offset.y))
	for ring in range(ring_count - 1):
		for j in range(sides):
			var a := ring * sides + j
			var b := ring * sides + ((j + 1) % sides)
			_tri(st, points[a], points[b], points[a + sides])
			_tri(st, points[b], points[b + sides], points[a + sides])
	var top := base + Vector3(lean.x, height, lean.y)
	var top_ring := (ring_count - 1) * sides
	for j in range(sides):
		_tri(st, points[top_ring + j], points[top_ring + ((j + 1) % sides)], top)


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)
