extends RefCounted
## Visual-only sediment relief. Existing corners are shared exactly, so the
## playable upper cap and separately built collision floors never move.

const U := [0.0, 0.23, 0.52, 0.77, 1.0]
const V := [0.0, 0.20, 0.43, 0.57, 0.82, 1.0]

static var _material: ShaderMaterial


static func panel(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		rock_center: Vector3, color: Color, key: int, strength: float) -> void:
	var outline := ((a+b+c+d)*0.25 - rock_center) * Vector3(1.0,0.0,1.0)
	var horizontal := ((b-a)+(d-c))*0.5
	var rise := ((c-a)+(d-b))*0.5
	var out := horizontal.cross(rise).normalized()
	if out.dot(outline) < 0.0:
		out = -out
	# Never add a lip above an established shelf deck.
	out = (out * Vector3(1.0,0.0,1.0)).normalized()
	var scale := minf(strength,minf(horizontal.length()*0.21,rise.length()*0.32))
	var grid := PackedVector3Array()
	var stride := U.size()
	for j in V.size():
		for i in stride:
			var u: float = U[i]
			var v: float = V[j]
			var edge := j == 0 or j == V.size()-1 or i == 0 or i == stride-1
			if not edge:
				u += hash_wave(key, i, j)*0.053
				v += hash_wave(key+13, i, j)*0.055
			var point := a.lerp(b,u).lerp(c.lerp(d,u),v)
			if not edge:
				# Rounded base, two square mineral steps, then a freshly split break.
				var strata: float = [0.0,0.28,-0.29,0.90,0.51,0.0][j]
				var slab := strata * (0.71 + hash_wave(key+7,i,0)*0.31)
				var crack := hash_wave(key,i,j)*0.29
				var taper := sin(u*PI)
				point += out * ((slab+crack)*scale*taper)
			grid.append(point)
	for j in V.size()-1:
		for i in stride-1:
			var k := j*stride+i
			var layer_factor: float = [0.86,1.07,0.80,1.17,1.02][j]
			var piece := color * (layer_factor + hash_wave(key+5,i,j)*0.075)
			var n := color.lerp(piece,0.82)
			tri(st,grid[k],grid[k+1],grid[k+stride],n)
			tri(st,grid[k+1],grid[k+stride+1],grid[k+stride],n.lerp(piece,0.65))


static func tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	st.set_color(color)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


static func hash_wave(key: int, u: int, v: int) -> float:
	return sin(float(key)*1.79 + float(u)*3.21 + float(v)*1.09)


static func material() -> ShaderMaterial:
	if _material == null:
		var sh := Shader.new()
		sh.code = STONE_SHADER
		_material = ShaderMaterial.new()
		_material.shader = sh
	return _material


const STONE_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
varying vec3 rock_at;

float stratum_hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.23,0.19,0.13));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float stone_grain(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(
		mix(mix(stratum_hash(i),stratum_hash(i+vec3(1,0,0)),f.x),
			mix(stratum_hash(i+vec3(0,1,0)),stratum_hash(i+vec3(1,1,0)),f.x),f.y),
		mix(mix(stratum_hash(i+vec3(0,0,1)),stratum_hash(i+vec3(1,0,1)),f.x),
			mix(stratum_hash(i+vec3(0,1,1)),stratum_hash(i+vec3(1,1,1)),f.x),f.y),f.z);
}
void vertex() {
	rock_at = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}
void fragment() {
	vec3 p = rock_at;
	float basal = stone_grain(p*0.76);
	float erosion = stone_grain(p*vec3(2.9,4.8,3.1));
	float stone = stone_grain(p*8.0);
	float strata = p.y*1.55+p.z*0.34-p.x*0.18+(basal-0.5)*0.91;
	float seam = 1.0-smoothstep(0.02,max(0.10,fwidth(strata)*1.35),abs(fract(strata)-0.49));
	float layer = 0.5+sin(strata*6.283+0.32)*0.5;
	float silica = smoothstep(0.52,0.86,erosion*0.56+stone*0.44);
	float side = 1.0-smoothstep(0.33,0.87,abs(dot(normalize(NORMAL),normalize((VIEW_MATRIX*vec4(0,1,0,0)).xyz))));
	float relief = 0.008*stone + 0.021*erosion - 0.028*seam*side;
	// Screen-space surface gradient: genuine tangent-independent normal detail
	// for the procedural meshes, with near-lossless attenuation at distance.
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 r1 = cross(dy,NORMAL);
	vec3 r2 = cross(NORMAL,dx);
	float det = dot(dx,r1);
	float bump_fade = 1.0-smoothstep(0.48,1.3,length(dFdx(p))*8.0+length(dFdy(p))*8.0);
	if (abs(det) > 0.00000001) {
		vec3 gradient = sign(det)*(r1*dFdx(relief)+r2*dFdy(relief));
		NORMAL = normalize(NORMAL*abs(det)-gradient*bump_fade);
	}
	vec3 tint = COLOR.rgb * (0.80+0.22*basal+0.12*erosion+0.09*stone+layer*side*0.13-seam*side*0.22);
	tint = mix(tint,tint*vec3(1.12,1.01,0.88)+vec3(0.035,0.023,0.009),silica*side*0.24);
	ALBEDO = tint;
	ROUGHNESS = clamp(0.92 - erosion*0.11 + seam*0.09,0.68,0.99);
	SPECULAR = 0.24 + silica*0.06 - seam*0.05;
}
"""
