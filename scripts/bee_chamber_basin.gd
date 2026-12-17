extends RefCounted
## Main chamber lake only. Other cave pools and the bog retain their own seeded outlines.

const SPOKES := 48
## Radial contours sampled from the actual turtle GLB at +0.19 and +0.49 metres
## in the chamber (rest transform). Distinct limbs are excluded by the neighbor median.
const WATERLINE := [
	3.298,3.282,4.753,4.761,3.185,4.000,3.988,3.120,3.077,4.576,3.142,3.038,
	3.207,3.384,3.624,3.751,3.934,3.977,4.055,4.081,4.525,5.010,5.303,5.429,
	5.483,6.048,6.623,6.793,6.903,7.332,7.514,7.366,7.042,6.920,6.804,6.450,
	5.879,5.644,5.513,5.337,4.854,4.342,4.356,4.342,4.212,4.034,5.615,3.495,
]
const UPPER := [
	3.598,3.513,4.765,4.752,3.626,4.070,8.575,3.658,3.516,4.549,3.338,3.361,
	3.473,3.665,5.421,3.982,5.305,4.239,4.361,4.366,4.866,5.337,5.561,5.657,
	5.945,6.433,6.840,7.007,7.164,7.574,7.778,7.700,7.296,7.142,7.001,6.765,
	6.231,5.999,5.834,5.621,5.137,4.757,4.663,4.521,4.402,4.275,5.797,3.802,
]
const CONTACT_SHADER := """
shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never, diffuse_burley;
uniform float turtle_time = 0.0;
varying vec3 wp;
void vertex() {
	float t = turtle_time;
	float angle = UV.x;
	float skirt = 1.0 - smoothstep(0.11,0.67,UV.y);
	vec2 n = vec2(cos(angle), sin(angle));
	float breath = sin(t * 0.31) * 0.053 + sin(t * 0.17 - angle) * 0.026;
	VERTEX.xz += n * breath * skirt;
	VERTEX.y += breath * 0.60 * skirt;
	wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment() {
	float a = UV.x;
	float d = UV.y;
	float chop = sin(a*4.0+0.27)*0.44 + sin(a*7.0+d*5.0+0.79)*0.37 + cos(a*11.0-1.51*d)*0.23;
	float mantle = smoothstep(-0.63,0.34,chop);
	float hem = 1.0-smoothstep(0.18,0.48,d);
	float shimmer = sin(d*25.0-turtle_time*0.83+sin(a*5.0)*1.6+sin(a*11.0)*0.6);
	float wave = pow(max(0.0,shimmer),5.0)*smoothstep(0.28,0.53,d)*(1.0-smoothstep(0.67,0.99,d));
	float melt = sin(a*29.0+d*6.2 + 0.54*sin(a*8.0)) * 0.095;
	float frost = smoothstep(0.83,0.99,sin(a*84.0 + sin(a*27.0)*1.1 + d*21.0));
	float bubbles = frost * (1.0-smoothstep(0.02,0.12,abs(d-0.33-melt))) * mantle;
	float rim = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.2);
	vec3 sap = mix(vec3(0.47,0.177,0.017),vec3(0.89,0.44,0.046),0.34 + hem*0.41 + wave*0.11);
	ALBEDO = mix(sap,vec3(0.95,0.72,0.31),bubbles*0.60);
	EMISSION = vec3(1.0,0.55,0.078) * (0.105+0.10*rim+wave*0.23+bubbles*0.26);
	ROUGHNESS = 0.27 + 0.09*(1.0-mantle);
	SPECULAR=0.47;
	ALPHA = min(COLOR.a,0.87) * (hem*(0.31 + mantle*0.52 + rim*0.11) + wave*mantle*0.45 + bubbles*0.30);
}
"""


static func outline(angle: float) -> float:
	# Relative radius: broad inlet, bulging underside, and smaller scallops.
	return 0.87 + 0.10*sin(angle*2.0-0.46) + 0.108*sin(angle*3.0+1.97) \
		+ 0.046*sin(angle*5.0-0.25) + 0.026*sin(angle*11.0+0.66)


static func depth(p: Vector2, radius: float) -> float:
	var edge := radius * outline(p.angle())
	return 1.0 - smoothstep(edge - 0.80, edge - 0.085, p.length())


static func add_contact(parent: Node3D, chamber: Vector3, lake: MeshInstance3D) -> ShaderMaterial:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var arrays: Array = lake.mesh.surface_get_arrays(0)
	var top: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var rest_y := lake.position.y - chamber.y
	const ROWS := 6
	const INTERPOLATED := SPOKES * 2
	for i in INTERPOLATED + 1:
		var segment := float(i) * 0.5
		var a := TAU * float(i) / INTERPOLATED
		var waterline := _profile(WATERLINE, segment)
		var shoulder := _profile(UPPER, segment)
		var direction := Vector2(cos(a), sin(a))
		var broken := 0.54 + 0.25*sin(a*5.0-0.93) + 0.20*sin(a*9.0+0.29)
		for j in ROWS:
			var d: float = [0.0, 0.14, 0.31, 0.53, 0.76, 1.0][j]
			var r: float = [shoulder-0.025, lerpf(shoulder,waterline,0.38)+0.064,
				waterline+0.12, waterline+0.27, waterline+0.70+broken*0.23, waterline+1.21+broken*0.54][j]
			var sheet := _lake_height(top, a, r) + rest_y
			var lip := minf(0.49, sheet+0.26+broken*0.12)
			var y: float = [maxf(sheet+0.10, lip), lerpf(maxf(sheet+0.10,lip),sheet+0.082,0.46),
				sheet+0.071,sheet+0.054,sheet+0.067,sheet+0.057][j]
			mesh.set_uv(Vector2(a,d))
			mesh.set_color(Color(1.0,1.0,1.0,[0.20,0.84,0.88,0.74,0.58,0.0][j]))
			mesh.add_vertex(Vector3(direction.x*r,y,direction.y*r))
	for i in INTERPOLATED:
		for j in ROWS - 1:
			var k := i*ROWS+j
			for n in [k,k+1,k+ROWS,k+1,k+ROWS+1,k+ROWS]:
				mesh.add_index(n)
	mesh.generate_normals()
	var shade := Shader.new()
	shade.code = CONTACT_SHADER
	var finish := ShaderMaterial.new()
	finish.shader = shade
	var band := MeshInstance3D.new()
	band.name = "TurtleShellHoneyContact"
	band.mesh = mesh.commit()
	band.material_override = finish
	band.position = chamber
	band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(band)
	return finish


static func _profile(table: Array, position: float) -> float:
	var base := floori(position)
	return lerpf(_shell_radius(table,base),_shell_radius(table,base+1),position-float(base))


static func _shell_radius(table: Array, index: int) -> float:
	var neighborhood: Array[float] = []
	for side in range(-2,3):
		neighborhood.append(float(table[posmod(index+side,SPOKES)]))
	neighborhood.sort()
	var original: float = table[posmod(index,SPOKES)]
	return clampf(original, neighborhood[2]-0.31, neighborhood[2]+0.35)


## Interpolate the actual polygon's irregular pre-displacement surface so the
## amber film fades into it rather than hovering at a generic horizontal height.
static func _lake_height(vertices: PackedVector3Array, a: float, r: float) -> float:
	const RINGS := 18
	const FANS := 64
	if vertices.size() != 1 + RINGS * FANS:
		return 0.16
	var spot := fposmod(a/TAU,1.0)*FANS
	var i := floori(spot)
	var j := (i+1)%FANS
	var outer0 := vertices[1+(RINGS-1)*FANS+i]
	var outer1 := vertices[1+(RINGS-1)*FANS+j]
	var edge := Vector2(outer0.lerp(outer1,spot-i).x,outer0.lerp(outer1,spot-i).z).length()
	var ring := clampf(r/maxf(0.01,edge)*RINGS,0.0,RINGS)
	var k := floori(ring)
	var l := mini(k+1,RINGS)
	var lo := 0.0 if k == 0 else lerpf(vertices[1+(k-1)*FANS+i].y,vertices[1+(k-1)*FANS+j].y,spot-i)
	var hi := 0.0 if l == 0 else lerpf(vertices[1+(l-1)*FANS+i].y,vertices[1+(l-1)*FANS+j].y,spot-i)
	return lerpf(lo,hi,ring-k)
