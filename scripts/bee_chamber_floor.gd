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
# Only on dry side aprons, outside the entrance and marsh pockets.
const PLATE_PATCHES := [
	Vector4(-14.9, 13.0, 0.84, 0.33), Vector4(15.6, 12.2, 0.75, 0.26),
	Vector4(-18.8, -14.4, 0.91, 0.40), Vector4(19.8, -14.7, 0.79, 0.35),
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
varying vec2 cave_local;
uniform sampler2D slab_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D chip_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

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
float worn_section(vec2 q, vec2 a, vec2 b, float width, float feather) {
	vec2 span = b - a;
	float t = clamp(dot(q-a,span)/dot(span,span),0.0,1.0);
	return 1.0 - smoothstep(width,width+feather,length(q-a-span*t));
}
void vertex() {
	rock_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	rock_n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	cave_local = rock_p.xz - MODEL_MATRIX[3].xz;
}
void fragment() {
	vec3 n = normalize(rock_n);
	float wall = 1.0 - smoothstep(0.32, 0.88, abs(n.y));
	// Jittered rock slabs, sheared and stretched along the mineral bedding.
	vec2 p = vec2(cave_local.x * 0.86 + cave_local.y * 0.51, cave_local.y * 0.86 - cave_local.x * 0.51) + vec2(0.94, 1.78);
	vec2 bed_p = mix(p, vec2(p.x + p.y * 0.4, rock_p.y * 1.85 + p.y * 0.22), wall);
	// The compressed entrance, west damp shelves, east sharp chips and rear
	// cutstone are separate landforms, each easing into the next.
	float entrance = smoothstep(7.5, 17.0, cave_local.y) * (1.0 - smoothstep(4.3, 12.0, abs(cave_local.x)));
	float west = smoothstep(6.0, 16.0, -cave_local.x) *
		(1.0 - smoothstep(8.0, 21.0, abs(cave_local.y - 1.7)));
	float east = smoothstep(7.0, 17.5, cave_local.x) *
		(1.0 - smoothstep(10.0, 23.0, abs(cave_local.y + 3.0)));
	float rear = smoothstep(9.5, 24.0, -cave_local.y);
	float wet_field = grain(bed_p * 0.34 + vec2(9.42, -1.29));
	float break_up = grain(bed_p * 1.45 + vec2(11.7));
	vec2 bend = bed_p + vec2(wet_field, grain(bed_p * 0.56 + 14.4)) * vec2(0.78, 0.65);
	vec2 plate = bend * vec2(0.67, 0.89);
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
	float seam_width = mix(0.092, 0.155, east + rear * 0.35);
	float crack = (1.0 - smoothstep(0.019, seam_width, margin)) * smoothstep(0.16, 0.71, break_up);
	float plate_lip = smoothstep(0.06, 0.22, margin) * (1.0 - smoothstep(0.27, 0.58, margin));
	float layer_y = fract(bend.y * 1.16 + wet_field * 0.3);
	float seam = (1.0 - smoothstep(0.018, 0.122, min(layer_y, 1.0 - layer_y))) * break_up;
	float fracture = mix(crack, seam, wall * 0.85);
	float fleck = grain(bed_p * 4.4 + 6.2) * 0.72 + grain(bed_p * 9.1 - 3.2) * 0.28;
	float wet = smoothstep(0.35, 0.83, wet_field + west * 0.30 + east * 0.13 - entrance * 0.44);
	wet *= 0.38 + 0.62 * smoothstep(0.20, 0.76, break_up);
	vec3 stone = mix(charcoal, slate, clamp(0.26 + 0.49 * bed_tint + 0.19 * break_up, 0.0, 1.0));
	stone = mix(stone, stone * vec3(1.13,1.10,1.02), entrance * 0.47);
	stone = mix(stone, stone * vec3(0.79,0.98,0.90), west * 0.46);
	stone = mix(stone, stone * vec3(1.10,0.93,0.81), east * 0.41);
	stone *= 0.70 + 0.43 * fleck + plate_lip * 0.13;
	stone = mix(stone, stone * vec3(0.45, 0.54, 0.66), wet * 0.42);
	// Wind-polished silt where hooves turn off the boards, rather than a
	// paved stripe. Uneven scuff edges fork east toward dry rock above the
	// pool and fade into the larger natural floor.
	vec2 hoof = cave_local + vec2(break_up - 0.5, wet_field - 0.5)*0.56;
	float track = worn_section(hoof,vec2(0.2,25.8),vec2(0.08,12.6),1.0,0.90);
	float bank_track = max(worn_section(hoof,vec2(2.4,13.1),vec2(9.3,15.1),0.80,0.82),
		worn_section(hoof,vec2(9.3,15.1),vec2(16.5,13.85),0.67,0.82));
	bank_track *= 0.74;
	float tread = max(track,bank_track) * (1.0-wall);
	tread *= smoothstep(0.17,0.51,break_up+fleck*0.19);
	vec3 silt = stone * vec3(1.27,1.16,0.96) + vec3(0.028,0.014,0.008);
	stone = mix(stone,silt,tread*0.77);
	float seam_gain = mix(mix(0.35, 0.59, 1.0-entrance),0.20,tread);
	ALBEDO = stone * (1.0 - fracture * seam_gain);
	ROUGHNESS = mix(mix(mix(0.86, 0.96, entrance), 0.37, wet),0.88,tread);
	SPECULAR = mix(mix(0.22, 0.48, wet),0.29,tread);

	// True normal textures for chips/grains. Their slopes are laid in the same
	// bedding coordinates as the larger plates, with offset scales and no UV seams.
	vec2 normal_uv = bed_p + vec2(wet_field, break_up) * 0.31;
	vec2 slab_rg = texture(slab_normal, normal_uv * 0.27).rg * vec2(2.0,-2.0) + vec2(-1.0,1.0);
	vec2 chip_rg = texture(chip_normal, normal_uv * 0.89 + vec2(0.37,0.63)).rg * vec2(2.0,-2.0) + vec2(-1.0,1.0);
	vec2 map_relief = (slab_rg * (0.73 + west * 0.20 + rear * 0.24) +
		chip_rg * (0.49 + east * 0.58)) * mix(1.0, 0.43, entrance);
	map_relief *= (1.0 - wet * 0.20) * mix(1.0,0.71,tread);

	// Height gradients: lip stands proud of fissures, with broad raised/broken
	// rock surface. This only changes shading; no bumps on the playable collider.
	float height_shape = (plate_lip * 0.064 - crack * 0.043) * (1.0 - wall);
	height_shape *= mix(1.0 + 0.49 * east + 0.29 * rear, 0.40, entrance);
	height_shape += fleck * 0.005 - seam * wall * 0.033;
	vec3 px = dFdx(rock_p);
	vec3 py = dFdy(rock_p);
	vec3 rx = cross(py, n);
	vec3 ry = cross(n, px);
	float det = dot(px, rx);
	vec3 raised = (rx * dFdx(height_shape) + ry * dFdy(height_shape)) * sign(det) / max(abs(det), 0.000001);
	raised *= min(1.0, 0.92 / max(length(raised), 0.001));
	vec3 bump = vec3(0.86,0.0,0.51) * map_relief.x
		+ mix(vec3(-0.51,0.0,0.86), vec3(0.03,1.0,0.05), wall) * map_relief.y;
	bump -= n * dot(n, bump);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + bump - raised), 0.0)).xyz);
}
"""

static var _stone: ShaderMaterial


static func material() -> Material:
	if _stone == null:
		var sh := Shader.new()
		sh.code = CAVE_STONE
		_stone = ShaderMaterial.new()
		_stone.shader = sh
		_stone.set_shader_parameter("slab_normal", _mineral_normal(false))
		_stone.set_shader_parameter("chip_normal", _mineral_normal(true))
	return _stone


static func dress(parent: Node3D, center: Vector3) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in range(GROUPS.size()):
		_build_cluster(st, i)
	for i in range(PLATE_PATCHES.size()):
		_plate_apron(st, PLATE_PATCHES[i], i)
	st.generate_normals()
	var columns := MeshInstance3D.new()
	columns.name = "BeddedStalagmiteGroups"
	columns.mesh = st.commit()
	columns.material_override = material()
	columns.position = center
	# This is one batched visual mesh, not a second floor collider.
	parent.add_child(columns)


## Build two real, seamless +Y mipmapped normals from periodic rock height.
static func _mineral_normal(chips: bool) -> Texture2D:
	const SIZE := 128
	var img := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGB8)
	for y in range(SIZE):
		for x in range(SIZE):
			var p := Vector2(x, y) * TAU / float(SIZE)
			var u := sin(p.x * 3.0 + p.y * 5.0 + sin(p.x * 2.0-p.y * 2.0) * 0.74)
			var v := cos(p.x * 5.0 - p.y * 3.0 + cos(p.x+p.y * 2.0) * 1.21)
			var w := sin(p.x * 11.0 + p.y * 9.0 + sin(p.x * 2.0-p.y * 3.0))
			var grain := cos(p.x * 18.0 - p.y * 23.0) * sin(p.x * 7.0 + p.y * 16.0)
			var h := 0.5 + 0.17 * u + 0.15 * v + 0.047 * w + 0.021 * grain
			if chips:
				h = 0.45 + 0.16 * absf(u+v) - 0.10 * absf(w) + grain * 0.072
			img.set_pixel(x, y, Color(h,h,h))
	img.bump_map_to_normal_map(3.4 if chips else 4.9)
	img.generate_mipmaps(true)
	return ImageTexture.create_from_image(img)


static func _plate_apron(st: SurfaceTool, patch: Vector4, key: int) -> void:
	# Asymmetric overlapping plates in four dry pockets. Art only, peeking up
	# beside the route rather than adding hazards to the flat chamber collider.
	for i in range(4 + (key % 2)):
		var j := float(i)
		var a := float(key) * 1.89 + j * 2.421
		var p := Vector3(patch.x + cos(a)*j*0.33,-0.085,patch.y+sin(a)*j*0.39)
		var r := patch.z * (0.89 + 0.35 * cos(j * 2.12 + key))
		var h := patch.w * (0.69 + 0.35*sin(j * 1.74 + key))
		_spire(st, p, r, h, a, Vector2(cos(a+0.39),sin(a+0.39)) * r * 0.48, key*11+i, 6)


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
