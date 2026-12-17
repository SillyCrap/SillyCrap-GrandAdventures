extends Node3D
class_name JadeValleyCliff
## Local carved bedding east of the city terraces. Everything here is visible
## rock dressing; the land's original height field stays the only collider.

const EDGE := -53.0
const BAYS := [
	Vector4(-107.0, 5.4, 2.8, 0.21), Vector4(-98.0, 6.7, 4.2, 0.39),
	Vector4(-89.0, 4.1, 3.0, 0.28), Vector4(-80.5, 6.2, 4.5, 0.55),
	Vector4(-70.8, 5.5, 3.6, 0.34), Vector4(-61.4, 6.1, 4.2, 0.45),
]
const RIM := [Vector2(-1.0, -0.55), Vector2(-0.63, -0.95), Vector2(0.38, -1.0),
	Vector2(0.92, -0.55), Vector2(1.0, 0.28), Vector2(0.72, 0.92),
	Vector2(-0.43, 1.0), Vector2(-0.92, 0.48)]
var _mesh := SurfaceTool.new()
var ledges := 0
var snow_shelves := 0
static var _stone: ShaderMaterial


func build(ground: Node) -> JadeValleyCliff:
	name = "JadeValleyCliff"
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	_mesh.set_smooth_group(-1)
	for i in BAYS.size():
		var bay: Vector4 = BAYS[i]
		var center := _seat(ground, bay.x, -50.0, -29.0, 4.0)
		if not is_finite(center):
			continue
		_rib(ground, Vector2(center, bay.x), bay.y, bay.z, bay.w, float(i), false)
		if i != 2:
			_rib(ground, Vector2(center - 1.5, bay.x + 2.3 - float(i % 2) * 4.2),
				bay.y * 0.61, bay.z * 0.69, 0.46, i + 20.0, true)
	if ledges > 0:
		_mesh.generate_normals()
		var dressing := MeshInstance3D.new()
		dressing.name = "JadeCliffBedding"
		dressing.mesh = _mesh.commit()
		dressing.material_override = _stone_material()
		dressing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(dressing)
	return self


static func _seat(ground: Node, z: float, from: float, to: float, cut: float) -> float:
	var pick := INF
	var steepest := 3.8
	# Search along the real terrain grade rather than reproducing studio backing.
	for i in int((to - from) / 1.5) + 1:
		var x := from + i * 1.5
		var lo: float = ground.call("ground_y", x - cut, z)
		var hi: float = ground.call("ground_y", x + cut, z)
		var delta := hi - lo
		if delta > steepest:
			steepest = delta
			pick = x
	return pick


func _rib(ground: Node, p: Vector2, half_width: float, depth: float, bias: float, key: float, shelf: bool) -> void:
	if p.x < EDGE + 0.8:
		return
	var west := maxf(EDGE + 0.2, p.x - depth * 1.14)
	var east := p.x + depth * 0.99
	var low: float = ground.call("ground_y", west, p.y)
	var high: float = ground.call("ground_y", east, p.y)
	var center_ground: float = ground.call("ground_y", p.x, p.y)
	if high - low < 2.8:
		return
	var bottom := low - 1.3
	var top := lerpf(center_ground, high, 0.8) + (0.24 if shelf else 1.6)
	var bulge := 0.75 + bias
	if shelf:
		top = lerpf(bottom, top, 0.59 + bias * 0.13)
	var bands: Array[Vector4] = [
		Vector4(0.0, 1.02, 0.92, 0.18),
		Vector4(0.22, 0.95, 1.00, -0.09),
		Vector4(0.48, 1.06, 0.93, -0.23 * bulge),
		Vector4(0.57, 1.00, 0.94, -0.28 * bulge),
		Vector4(0.64, 0.79, 0.77, 0.00),
		Vector4(0.89, 0.69, 0.65, 0.18),
		Vector4(1.0, 0.54, 0.60, 0.32),
	]
	var rings: Array[PackedVector3Array] = []
	for j in bands.size():
		var form: Vector4 = bands[j]
		var ring := PackedVector3Array()
		for k in RIM.size():
			var q: Vector2 = RIM[k]
			var nick := 1.0 + sin(float(k) * 3.22 + key * 1.71 + j * 0.27) * 0.12
			var x := maxf(EDGE + 0.06, p.x + depth * (q.y * nick * form.z + form.w))
			var z := p.y + half_width * (q.x * nick * form.y + form.x * 0.14 * cos(key * 1.9))
			var yy := lerpf(bottom, top, form.x) + (0.48 + form.x * 0.28) * sin(key + q.x * 2.4)
			if j == 0:
				yy = minf(yy, float(ground.call("ground_y", x, z)) - 0.75)
			if q.y > 0.25 and j == bands.size() - 1:
				yy = minf(yy, float(ground.call("ground_y", x, z)) + 0.32)
			ring.append(Vector3(x, yy, z))
		rings.append(ring)
	for j in rings.size() - 1:
		for k in RIM.size():
			var n := (k + 1) % RIM.size()
			var a := rings[j][k]
			var b := rings[j + 1][k]
			var c := rings[j + 1][n]
			var d := rings[j][n]
			var outward := (a + d) * 0.5 - Vector3(p.x, 0.0, p.y)
			outward.y = 0.0
			var warm := 0.45 + 0.32 * sin(key * 0.98 + j * 1.89 + k * 0.75)
			var snow := 0.0
			if j == 3 and shelf and k < 4:
				snow = 0.74 + 0.22 * sin(k * 1.89 + key)
				snow_shelves += 1
			_tri(a, c, b, outward, Color(warm, snow, 0.0, 1.0))
			_tri(a, d, c, outward, Color(warm * 0.95, snow, 0.0, 1.0))
	var cap: PackedVector3Array = rings.back()
	var crest := Vector3.ZERO
	for v in cap:
		crest += v
	crest /= cap.size()
	crest.y += 0.12
	for k in cap.size():
		var snow := 0.67 + 0.24 * cos(k * 1.33 + key * 1.77)
		_tri(crest, cap[k], cap[(k + 1) % cap.size()], Vector3.UP, Color(0.44, snow, 0.0, 1.0))
	ledges += 1


func _tri(a: Vector3, b: Vector3, c: Vector3, facing: Vector3, color: Color) -> void:
	if (b - a).cross(c - a).length_squared() < 0.00001:
		return
	_mesh.set_color(color)
	_mesh.add_vertex(a)
	if (b - a).cross(c - a).dot(facing) > 0.0:
		_mesh.add_vertex(c)
		_mesh.add_vertex(b)
	else:
		_mesh.add_vertex(b)
		_mesh.add_vertex(c)


static func _stone_material() -> ShaderMaterial:
	if _stone != null:
		return _stone
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D stone_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D snow_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool painted = false;
varying vec3 wp;
varying vec3 wn;
float hash2(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float n2(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),
		mix(hash2(i+vec2(0,1)),hash2(i+vec2(1,1)),f.x),f.y);
}
void vertex() {
	wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
	vec3 n=normalize(wn);
	vec3 w=pow(abs(n),vec3(5.0));
	w/=max(w.x+w.y+w.z,0.001);
	vec2 fold=vec2(wp.z-wp.x*0.46,wp.y+wp.z*0.12);
	float tone=n2(fold*vec2(0.26,0.90));
	float notch=(1.0-smoothstep(0.025,0.12,abs(fract(fold.y*1.3+n2(fold*0.28)*0.97)-0.50)))
		*smoothstep(0.22,0.79,n2(fold*vec2(0.33,0.18)));
	vec3 rock=mix(vec3(0.26,0.27,0.29),vec3(0.52,0.50,0.46),COLOR.r*0.6+tone*0.4);
	vec3 snow=vec3(0.83,0.86,0.93);
	if (painted) {
		vec3 p=wp*0.28;
		vec3 tex=texture(stone_tex,p.zy).rgb*w.x+texture(stone_tex,p.xz).rgb*w.y+texture(stone_tex,p.xy).rgb*w.z;
		rock=mix(rock,tex,0.55);
		snow*=mix(0.9,1.08,texture(snow_tex,wp.xz*0.18).r);
	}
	rock*=1.0-notch*0.23;
	float mask=smoothstep(0.48,0.80,n.y+(tone-0.5)*0.22)*COLOR.g;
	ALBEDO=mix(rock,snow,mask);
	ROUGHNESS=mix(0.87,0.96,mask);
	SPECULAR=0.22;
}
"""
	_stone = ShaderMaterial.new()
	_stone.shader = shader
	var stone_tex := Mats.painted("rock")
	var snow_tex := Mats.painted("snow")
	if stone_tex != null and snow_tex != null:
		_stone.set_shader_parameter("stone_tex", stone_tex)
		_stone.set_shader_parameter("snow_tex", snow_tex)
		_stone.set_shader_parameter("painted", true)
	return _stone
