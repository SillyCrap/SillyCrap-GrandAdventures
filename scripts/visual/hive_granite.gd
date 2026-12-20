extends RefCounted
## Local stone across the Bee Cave apron, its embedded boulders and the
## first bend. Use the same packed chip map as the carved cavern beyond.
static var _shader: Shader
const ROCK := preload("res://scripts/cave_rock_finish.gd")


static func finish(mouth: Vector3, tunnel := false) -> ShaderMaterial:
	if not _shader:
		_shader = Shader.new()
		_shader.code = STONE
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	mat.set_shader_parameter("origin", mouth)
	mat.set_shader_parameter("inside", tunnel)
	mat.set_shader_parameter("chips", ROCK._relief())
	return mat


const STONE := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 origin;
uniform bool inside;
uniform sampler2D chips : filter_linear_mipmap, repeat_enable;
varying highp vec3 pos;
varying vec3 face;

void vertex() {
	pos = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz-origin;
	face = MODEL_NORMAL_MATRIX*NORMAL;
}

// Distance to a finite tilted fault. Two families meet at the hanging
// lip. The packed granular field interrupts each line at a different scale.
float cut(float axis, float broken) {
	float span = abs(fract(axis)-.5);
	float aa = min(.3, fwidth(axis));
	return (1.-smoothstep(.004,.022+.56*aa,span))
		* (1.-smoothstep(.09,.36,aa))*smoothstep(.30,.62,broken);
}

void fragment() {
	highp vec3 p = pos;
	vec3 g = normalize(face)*(FRONT_FACING ? 1. : -1.);
	vec3 w = g*g;
	w *= w;
	w /= max(.0001,dot(w,vec3(1.)));
	// Continuous across the cut, including instanced stones in local space.
	vec4 a = texture(chips,p.zy*vec2(.31,.42)+.14);
	vec4 b = texture(chips,p.xz*vec2(.33,.29)+.61);
	vec4 c = texture(chips,p.xy*vec2(.37,.39));
	vec4 fleck = a*w.x+b*w.y+c*w.z;
	vec2 bed = vec2(p.x+.37*p.z-.18*p.y,p.y+.26*p.x-.54*p.z);
	vec4 cloud = texture(chips,bed*vec2(.026,.037)+.32);
	vec4 fault = texture(chips,bed*vec2(.007,.009)+.45);
	float grit = fleck.a-.5;
	float slab = smoothstep(.485,.713,fault.b);
	float bedding = smoothstep(.50,.72,cloud.b);
	float nib = (cloud.a-.5)*.18+grit*.046;
	float joint = cut(bed.x*.37+.09*bed.y+nib+.27*fault.a,cloud.a);
	float step_cut = cut(bed.y*.62-nib+.32*cloud.a,fault.a);
	float split = max(joint,step_cut);
	float low = 1.-smoothstep(-.30,1.58,p.y+.50*cloud.a);
	float shadow = clamp(.41*slab+.29*bedding+.25*cloud.a+.21*grit+.10*g.y,0.,1.);
	vec3 rock = mix(vec3(.11,.105,.12),vec3(.59,.54,.46),shadow);
	rock = mix(rock,vec3(.235,.244,.103),smoothstep(.56,.81,cloud.a+grit*.2)*(.46+low*.44));
	rock *= (1.-.68*split)*(.88+.29*grit+.22*fleck.b);
	// Snow lodges only on the exposed high shelves, away from the bog.
	float cap = smoothstep(4.5,9.7,p.y+1.45*cloud.a)
		*smoothstep(.48,.81,g.y+.26*grit+.31*(bedding-.5));
	float recess = 1.-smoothstep(-3.1,.4,p.z);
	float pocket = 1.-smoothstep(3.1,6.7,length(vec2(p.x,p.y-1.75)));
	float soot = recess*pocket;
	vec3 dust = mix(vec3(.55,.61,.71),vec3(.98,.97,.96),clamp(.49+grit+.35*cloud.a,0.,1.));
	rock = mix(rock,dust,cap);
	// Small ochre fissures branch off the two actual spill locations.
	float spring = min(abs(p.x-4.83+.08*p.y),abs(p.x+4.10-.13*p.y));
	float stain = (1.-smoothstep(.08,1.12,spring+.33*grit))
		*(1.-smoothstep(3.2,6.6,p.y+cloud.a));
	float wet = stain*smoothstep(.24,.70,cloud.a+.28*split+.22*grit);
	vec3 glow = vec3(1.,.375,.052);
	if (inside) {
		float throat = smoothstep(-.4,7.4,-p.z)*(1.-smoothstep(11.,17.7,-p.z));
		float resin = smoothstep(.35,.81,cloud.a+grit*.19+.36*split);
		rock *= vec3(.66,.47,.31);
		wet = max(wet,resin*.59);
		EMISSION = glow*throat*(.075+.48*shadow+.32*resin)*(.96-.54*split);
	} else {
		rock *= (1.-soot*.53)*(1.-low*.26);
		EMISSION = glow*(.085*soot + (.16+.39*split)*wet);
	}
	vec3 paint = mix(rock,vec3(.91,.43,.073),wet*(inside?.38:.85));
	ALBEDO = OUTPUT_IS_SRGB ? paint : pow(max(paint,vec3(0.)),vec3(2.2));
	ROUGHNESS = mix(.94,.28,wet);
	SPECULAR = mix(.22,.57,wet);
	vec3 slope = vec3(0.,a.g-.5,a.r-.5)*w.x+vec3(b.r-.5,0.,b.g-.5)*w.y
		+vec3(c.r-.5,c.g-.5,0.)*w.z;
	slope -= g*dot(slope,g);
	NORMAL = normalize(NORMAL-(VIEW_MATRIX*vec4(slope*1.15,0.)).xyz);
}
"""
