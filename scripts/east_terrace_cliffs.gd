extends Node3D
class_name EastTerraceCliffs
## A visual rock skin for the gorge around the high terrace bridge and the east ridge.
## Every buttress grows out of the sampled terrain, outside the bridge and trail envelopes.
## The terrain remains the sole ground collider.

const TARN := preload("res://scripts/glacier_tarn.gd")

const OUTLINE := [
	Vector2(-0.87, -0.65), Vector2(-0.32, -1.0), Vector2(0.39, -0.91), Vector2(0.92, -0.58),
	Vector2(1.0, 0.31), Vector2(0.60, 0.95), Vector2(-0.63, 0.89), Vector2(-1.0, 0.27)
]
static var _cliff_mat: ShaderMaterial
var _rock := SurfaceTool.new()
var _ice := SurfaceTool.new()
var _rng := RandomNumberGenerator.new()
var outcrops := 0


func build(terrain: Terrain, bridge: RopeBridge) -> EastTerraceCliffs:
	name = "EastTerraceCliffs"
	_rng.seed = 161248
	_rock.begin(Mesh.PRIMITIVE_TRIANGLES)
	_rock.set_smooth_group(-1)
	_ice.begin(Mesh.PRIMITIVE_TRIANGLES)
	_ice.set_smooth_group(-1)
	var crest := Vector3(bridge.b.x - bridge.a.x, 0.0, bridge.b.z - bridge.a.z).normalized()
	var bank := crest.cross(Vector3.UP)
	var span := bridge.a.distance_to(bridge.b)
	for side in [-1.0, 1.0]:
		var into := bank * float(side)
		for i in 13:
			var t := -0.20 + i * 0.111
			var offset := _rng.randf_range(5.75, 7.45) + (0.55 if i % 4 == 2 else 0.0)
			var p := bridge.a + crest * (span * t) + into * offset
			# Leave the new landing's approach, center of the gorge, and terrace stair ends alone.
			if p.z < 9.4 and p.x < 60.5 or p.z > 29.0 and p.x > 70.0:
				continue
			_buttress(terrain, p, crest, into, _rng.randf_range(1.22, 2.45), _rng.randf_range(1.00, 1.65), i)
			# Shorter, offset bedding at the foot breaks up long exposed runs.
			if i > 0 and i < 11 and i % 2 == 0:
				var shelf := p - into * 0.70 + crest * _rng.randf_range(0.5, 1.2)
				_buttress(terrain, shelf, crest, into, _rng.randf_range(1.50, 2.35), 0.92, i + 3, 0.60)
			if i % 3 != 1:
				var back := p + into * _rng.randf_range(2.65, 4.0) + crest * _rng.randf_range(-0.7, 0.85)
				_buttress(terrain, back, crest, into, _rng.randf_range(2.0, 3.4), _rng.randf_range(1.4, 2.15), i + 1)
	# Continue the same strata down the exposed east face toward the ridge. Stay clear of the ledges.
	for i in 8:
		var z := 5.0 - i * 5.55
		var p := Vector3(63.8 + (i % 3) * 0.9, 0.0, z)
		_buttress(terrain, p, Vector3.FORWARD, Vector3.RIGHT, _rng.randf_range(2.3, 3.65), 1.65, i + 4)
	if outcrops > 0:
		_mesh(_rock, _cliff_material(), "StratifiedButtresses")
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.56, 0.70, 0.79)
		mat.roughness = 0.57
		_mesh(_ice, mat, "ShelteredIceSeams")
	return self


func _buttress(terrain: Terrain, p: Vector3, tangent: Vector3, uphill: Vector3, width: float, depth: float, key: int, ledge_scale: float = 1.0) -> void:
	# Leave the newly charted ledge free of visual-only rocks as well as collision.
	if TARN.trail_sample(p.x,p.z).x < maxf(width,depth)+2.25 or TARN.water_clear(p.x,p.z):
		return
	var near := p - uphill * depth
	var back := p + uphill * depth
	var low := terrain.ground_y(near.x, near.z)
	var high := terrain.ground_y(back.x, back.z)
	var at := terrain.ground_y(p.x, p.z)
	# No lone floating boulders on the flat shelves, river, or player paths.
	if high - low < 1.25 or low < 0.4 or at < 3.0:
		return
	var foot := minf(low, at) - 1.1
	var rise := clampf(high - foot + _rng.randf_range(0.45, 1.25), 2.75, 10.2) * ledge_scale
	var rings: Array[PackedVector3Array] = []
	var profiles := [Vector3(0.94, 0.0, -0.10), Vector3(1.07, 0.28, -0.16),
		Vector3(0.87, 0.52, -0.02), Vector3(0.89, 0.59, -0.13),
		Vector3(0.72, 0.82, 0.08), Vector3(0.54, 0.97, 0.22)]
	var lean := _rng.randf_range(-0.43, 0.46)
	var twist := _rng.randf_range(-0.13, 0.12)
	var along := (tangent + uphill * twist).normalized()
	for i in profiles.size():
		var profile: Vector3 = profiles[i]
		var ring := PackedVector3Array()
		for k in OUTLINE.size():
			var unit: Vector2 = OUTLINE[k]
			var chipped := _rng.randf_range(0.83, 1.16)
			var x := (unit.x * profile.x * chipped + profile.y * lean) * width
			var z := (unit.y * profile.x * chipped + profile.z) * depth
			var pos := p + along * x + uphill * z
			var crook := unit.y * 0.51 + _rng.randf_range(-0.34, 0.31)
			var y:=foot + profile.y * rise + crook
			# Retain the original crown envelope. A diagonal bite in the
			# exposed middle beds suggests a cut, not a taller added block.
			if i==2 or i==3:
				var exposed:=maxf(0.,-unit.y)
				var fracture:=.5+.5*sin(p.x*.73+p.z*.44+unit.x*1.82+float(key)*.17)
				var bite:=exposed*(.08+.24*fracture)*(1. if i==2 else .70)
				pos+=uphill*bite*depth
				y+=unit.x*(.12+.18*fracture)*exposed
			elif i>=4:
				var weathered:=.5+.5*sin(p.x*.61-p.z*.24+float(k)*1.91)
				var slope:=unit.x*cos(p.z*.31)+unit.y*sin(p.x*.47)
				pos=pos.lerp(p,.024+.08*weathered)
				y-=.06+.21*weathered+.19*(1.+slope)
			elif i==0:
				# Embed each foot in the terrain under that vertex, not
				# only the center, including across steep breaks in slope.
				y=minf(y,terrain.ground_y(pos.x,pos.z)-.32)
			ring.append(Vector3(pos.x,y,pos.z))
		rings.append(ring)
	_rock.set_smooth_group(0) # Round worn side facets, without smoothing across the crown ledge.
	for j in rings.size() - 1:
		for k in OUTLINE.size():
			var n := (k + 1) % OUTLINE.size()
			var a := rings[j][k]
			var b := rings[j + 1][k]
			var c := rings[j + 1][n]
			var d := rings[j][n]
			var outward := (a + d) * 0.5 - p
			outward.y = 0.0
			_tri(_rock, a, c, b, outward)
			_tri(_rock, a, d, c, outward)
	_rock.set_smooth_group(1)
	var crown := p + uphill * depth * 0.29 + along * lean * width * 0.4
	crown.y = foot + rise + 0.16
	var upper: PackedVector3Array = rings.back()
	for k in upper.size():
		_tri(_rock, crown, upper[k], upper[(k + 1) % upper.size()], Vector3.UP)
	if key % 3 != 1:
		_ice_seam(rings[3][1].lerp(rings[3][2], 0.65) - uphill * 0.085, along, uphill,
			_rng.randf_range(0.58, 1.52), _rng.randf_range(0.095, 0.21))
	outcrops += 1


func _ice_seam(at: Vector3, along: Vector3, uphill: Vector3, length: float, width: float) -> void:
	var a := at - along * width
	var b := at + along * width
	var nose := at - uphill * width * 0.78 + Vector3.DOWN * length * 0.36
	var end := at + along * width * 0.26 + Vector3.DOWN * length
	_tri(_ice, a, nose, end, -uphill)
	_tri(_ice, b, end, nose, -uphill)
	_tri(_ice, a, b, nose, Vector3.UP)


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, outward: Vector3) -> void:
	st.add_vertex(a)
	if (b - a).cross(c - a).dot(outward) > 0.0:
		st.add_vertex(c)
		st.add_vertex(b)
	else:
		st.add_vertex(b)
		st.add_vertex(c)


func _mesh(st: SurfaceTool, mat: Material, label: String) -> void:
	st.generate_normals()
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = st.commit()
	if label=="StratifiedButtresses":
		part.mesh=_bevel_normals(part.mesh as ArrayMesh)
	part.material_override = mat
	add_child(part)


## Interleave rounded weathering with the original layered stone planes:
## pure face normals read as flat polygons, pure smooth normals as cylinders.
static func _bevel_normals(mesh:ArrayMesh)->ArrayMesh:
	var arrays:=mesh.surface_get_arrays(0)
	var v:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var n:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	for i in range(0,v.size()-2,3):
		var face:Vector3=(v[i+2]-v[i]).cross(v[i+1]-v[i]).normalized()
		for j in range(i,i+3):
			if n[j].dot(face)>.01:
				n[j]=n[j].lerp(face,.38).normalized()
	arrays[Mesh.ARRAY_NORMAL]=n
	var result:=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return result


static func _cliff_material() -> ShaderMaterial:
	if _cliff_mat != null:
		return _cliff_mat
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D stone_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D snow_map : source_color, filter_linear_mipmap, repeat_enable;
uniform bool painted = false;
uniform bool rocky_normal = false;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float weather(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash21(i), hash21(i+vec2(1.0, 0.0)), f.x),
		mix(hash21(i+vec2(0.0,1.0)), hash21(i+vec2(1.0,1.0)), f.x), f.y);
}
vec3 sample_stone(vec3 p, vec3 w) {
	return texture(stone_map, p.zy).rgb * w.x + texture(stone_map, p.xz).rgb * w.y
		+ texture(stone_map, p.xy).rgb * w.z;
}
vec2 map_slope(vec2 uv) {
	vec2 rg = texture(stone_normal, uv).rg * 2.0 - 1.0;
	return rg * vec2(1.0,-1.0) / sqrt(max(1.0-dot(rg,rg),0.12));
}
void fragment() {
	vec3 n = normalize(wn);
	vec3 w = pow(abs(n), vec3(4.0));
	w /= max(w.x+w.y+w.z, 0.001);
	float abrasion = weather(wp.xz*0.52 + wp.y*0.19);
	float drift = weather(wp.xz*0.24 + wp.y*0.31);
	float ground_snow = smoothstep(0.43,0.87,n.y + (abrasion-0.5)*0.29 + (drift-0.5)*0.25);
	// Wind strips portions of exposed crowns. The rest remains clearly snowy.
	ground_snow *= mix(0.44, 1.0, smoothstep(0.19,0.57,drift*0.73+abrasion*0.27));
	vec2 side = vec2(wp.x - wp.z*0.76, wp.y);
	float z = (side.y + side.x*0.16) * 1.73 + weather(side*vec2(0.21,0.32))*2.4 + sin(side.x*0.51)*0.31;
	float split = (1.0-smoothstep(0.024,0.130,abs(fract(z)-0.34))) * smoothstep(0.28,0.68,weather(side*0.34+6.2));
	float damp = smoothstep(0.58,0.89,weather(side*vec2(0.59,0.17)));
	vec3 stone = mix(vec3(0.28,0.29,0.33), vec3(0.58,0.55,0.53), abrasion);
	vec3 snow = mix(vec3(0.76,0.81,0.91), vec3(0.94,0.95,0.98), smoothstep(0.50,0.96,n.y));
	if (painted) {
		vec3 rougher = sample_stone(wp*0.43,w);
		vec3 broad = sample_stone(wp*0.192 + vec3(0.2,0.4,-0.3),w);
		stone = mix(stone,mix(rougher,broad,abrasion*0.34),0.73);
		snow *= mix(vec3(0.90), texture(snow_map,wp.xz*0.29).rgb, 0.42);
	}
	stone *= 1.0 - split*0.21 - damp*0.13;
	stone *= 0.92 + weather(side*6.5)*0.15;
	ALBEDO = mix(stone,snow,ground_snow);
	ROUGHNESS = mix(0.86-0.13*damp,0.94,ground_snow);
	if (rocky_normal) {
		vec3 p = wp*0.43;
		vec2 a = map_slope(p.zy);
		vec2 b = map_slope(p.xz);
		vec2 c = map_slope(p.xy);
		vec3 micro = vec3(0.0,a.y,a.x)*w.x + vec3(b.x,0.0,b.y)*w.y + vec3(c.x,c.y,0.0)*w.z;
		micro -= n*dot(n,micro);
		NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n+micro*(1.0-ground_snow)*0.72),0.0)).xyz);
	}
}
"""
	_cliff_mat = ShaderMaterial.new()
	_cliff_mat.shader = shader
	var rock := Mats.painted("rock")
	var snow := Mats.painted("snow")
	if rock != null and snow != null:
		_cliff_mat.set_shader_parameter("stone_map", rock)
		_cliff_mat.set_shader_parameter("snow_map", snow)
		_cliff_mat.set_shader_parameter("painted", true)
	var detail := Mats.painted("rock_n")
	if detail != null:
		_cliff_mat.set_shader_parameter("stone_normal", detail)
		_cliff_mat.set_shader_parameter("rocky_normal", true)
	return _cliff_mat
