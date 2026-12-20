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
uniform bool ramp = false;
uniform vec3 slate : source_color = vec3(0.43, 0.40, 0.37);
varying highp vec3 rock_p;
varying vec3 rock_n;
varying highp vec2 cave_local;
uniform sampler2D slab_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D chip_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

float rand2(highp vec2 p) {
	highp vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float grain(highp vec2 p) {
	highp vec2 i = floor(p);
	highp vec2 f = fract(p);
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
	cave_local = rock_p.xz - (ramp ? vec2(-181.0, -204.0) : MODEL_MATRIX[3].xz);
}
void fragment() {
	vec3 n = normalize(rock_n);
	float wall = 1.0 - smoothstep(0.32, 0.88, abs(n.y));
	// Jittered rock slabs, sheared and stretched along the mineral bedding.
	vec2 p = vec2(cave_local.x * 0.86 + cave_local.y * 0.51, cave_local.y * 0.86 - cave_local.x * 0.51) + vec2(0.94, 1.78);
	highp vec2 bed_p = mix(p, vec2(p.x + p.y * 0.4, rock_p.y * 1.85 + p.y * 0.22), wall);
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
	// Local breaks interrupt rather than outlining every slab. Fine sediment
	// collects differently on the west shore and alongside the boot-worn track.
	highp vec2 bend = bed_p + vec2(wet_field, grain(bed_p * 0.59 + 14.4)) * vec2(0.89,0.75);
	float shale = grain(vec2(bend.x*0.72+bend.y*0.23,bend.y*1.69));
	float cut = grain(vec2(bend.x*1.52-bend.y*0.34,bend.y*2.43+shale));
	float exposure = smoothstep(0.29,0.68, grain(bend*0.39+vec2(9.13,0.76)) + east*0.14 + rear*0.10);
	float eroded_cut = (1.0-smoothstep(0.065,0.205,abs(cut-0.43)))
		* smoothstep(0.55,0.83,shale) * exposure * smoothstep(0.26,0.68,break_up);
	highp float meters_per_pixel = max(length(dFdx(bend)),length(dFdy(bend)));
	float grit = mix(0.5,grain(bend*5.3+vec2(2.6,0.81)),1.0-smoothstep(0.065,0.20,meters_per_pixel));
	float grains = mix(0.5,grain(bend*13.2+vec2(5.46,4.37)),1.0-smoothstep(0.026,0.085,meters_per_pixel));
	float fleck = grit*0.69+grains*0.31;
	float chips = smoothstep(0.52,0.74,grains) * smoothstep(0.39,0.68,grit);
	float pocks = (1.0-smoothstep(0.05,0.24,grains)) * (1.0-smoothstep(0.16,0.38,grit));
	float sediment = smoothstep(0.23,0.68,break_up*0.57+wet_field*0.43);
	float damp = smoothstep(0.39,0.83,wet_field+west*0.26+east*0.12-entrance*0.39);
	damp *= 0.37+0.63*sediment;
	vec3 stone = mix(charcoal,slate,0.15+exposure*0.36+shale*0.16);
	stone *= 0.72+grit*0.31+grains*0.15;
	vec3 silty = mix(vec3(0.18,0.14,0.105),vec3(0.28,0.245,0.18),fleck);
	stone = mix(stone,silty,sediment*(0.30+entrance*0.25+west*0.12));
	stone = mix(stone,stone*vec3(0.61,0.66,0.69),damp*0.31);
	// Wind-polished silt where hooves turn off the boards, rather than a
	// paved stripe. Uneven scuff edges fork east toward dry rock above the
	// pool and fade into the larger natural floor.
	vec2 hoof = cave_local + vec2(break_up - 0.5, wet_field - 0.5)*0.56;
	float track = worn_section(hoof,vec2(0.2,25.8),vec2(0.08,12.6),1.0,0.90);
	float bank_track = max(worn_section(hoof,vec2(2.4,13.1),vec2(9.3,15.1),0.80,0.82),
		worn_section(hoof,vec2(9.3,15.1),vec2(16.5,13.85),0.67,0.82));
	if (ramp) {
		// Match the two bends of the actual dry descent. At the chamber
		// overlap use the same coordinates and profile as the cave floor.
		float upper = worn_section(hoof,vec2(0.02,71.5),vec2(0.85,47.6),1.32,0.94);
		float middle = worn_section(hoof,vec2(0.85,47.6),vec2(2.75,39.5),1.31,0.94);
		float lower = worn_section(hoof,vec2(2.75,39.5),vec2(0.02,18.2),1.24,0.87);
		track = max(track,max(upper,max(middle,lower))*smoothstep(16.0,24.0,cave_local.y));
	}
	bank_track *= 0.74;
	float tread = max(track,bank_track) * (1.0-wall);
	tread *= smoothstep(0.17,0.51,break_up+fleck*0.19);
	vec3 silt = stone * vec3(1.27,1.16,0.96) + vec3(0.028,0.014,0.008);
	stone = mix(stone,silt,tread*0.77);
	// Broken mineral fragments punch through the dust locally instead of
	// sharpening the entire floor under its broadest light shafts.
	stone += (vec3(0.063,0.050,0.036)*chips - 0.020*pocks) * mix(1.0,0.58,tread);
	ALBEDO = stone * (1.0 - eroded_cut * mix(0.49,0.14,tread));
	ROUGHNESS = mix(mix(0.96,0.68,damp),0.94,tread);
	SPECULAR = mix(mix(0.15,0.27,damp),0.17,tread);

	// Independent mipmapped height-derived normals. Broad split shale stays
	// legible at hoof height; mineral chips disappear gently in the distance.
	highp vec2 nuv = bend + vec2(break_up,shale)*0.34;
	vec2 slab = texture(slab_normal,nuv*0.32 + vec2(0.37,0.79)).rg*vec2(2.0,-2.0)+vec2(-1.0,1.0);
	vec2 grit_n = texture(chip_normal,nuv*0.98+vec2(0.61,0.23)).rg*vec2(2.0,-2.0)+vec2(-1.0,1.0);
	vec2 combined = slab * (0.59+exposure*0.29) + grit_n * (0.58+east*0.20+sediment*0.11);
	combined *= mix(1.0,0.62,tread) * (1.0-damp*0.19);
	vec3 bump = vec3(0.86,0.0,0.51)*combined.x
		+ mix(vec3(-0.51,0.0,0.86),vec3(0.03,1.0,0.05),wall)*combined.y;
	bump -= n*dot(n,bump);
	bump *= min(1.0,0.53/max(length(bump),0.001));
	NORMAL = normalize((VIEW_MATRIX*vec4(normalize(n+bump),0.0)).xyz);
}
"""

static var _stone: ShaderMaterial
static var _ramp: ShaderMaterial


## The walkable entrance shares rock grain, mipmapped normals and colors
## with the chamber. This changes neither ramp triangles nor their collider.
static func passage_material() -> Material:
	if _ramp == null:
		_ramp = material().duplicate() as ShaderMaterial
		_ramp.set_shader_parameter("ramp",true)
	return _ramp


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
	var img := Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RGB8)
	var rock := FastNoiseLite.new()
	rock.seed = 26263 if chips else 37719
	rock.noise_type = FastNoiseLite.TYPE_SIMPLEX
	rock.fractal_octaves = 4
	rock.frequency = 0.125 if chips else 0.053
	for y in range(SIZE):
		for x in range(SIZE):
			var p := Vector2(x,y)
			var h := _tile_height(rock,p)
			var shard := _tile_height(rock,p+Vector2(47.0,72.0))
			var relief := 0.51 + h*0.47 + shard*0.13
			if chips:
				relief = 0.56 + h*0.31 - absf(shard)*0.29
			img.set_pixel(x,y,Color(relief,relief,relief))
	img.bump_map_to_normal_map(3.45 if chips else 4.20)
	img.generate_mipmaps(true)
	return ImageTexture.create_from_image(img)


static func _tile_height(noise: FastNoiseLite, p: Vector2) -> float:
	const SIDE := 128.0
	var q := Vector2(fposmod(p.x,SIDE),fposmod(p.y,SIDE))
	var u := smoothstep(0.0,SIDE,q.x)
	var v := smoothstep(0.0,SIDE,q.y)
	var lo := lerpf(noise.get_noise_2d(q.x,q.y),noise.get_noise_2d(q.x-SIDE,q.y),u)
	var hi := lerpf(noise.get_noise_2d(q.x,q.y-SIDE),noise.get_noise_2d(q.x-SIDE,q.y-SIDE),u)
	return lerpf(lo,hi,v)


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
