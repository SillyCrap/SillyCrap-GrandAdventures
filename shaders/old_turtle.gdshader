shader_type spatial;
// The sleeping turtle under the Queen: his painted skin (scripts/bee_colossus_turtle.gd sets it), and, on the finer model (assets/models/hive/turtle.res), what a painting that size can't show:
// threads, wrinkles, the grain of his shell. CUSTOM0 is where a point lies on him in metres, so it all stays put when he breathes; COLOR.r how hollow it is there.
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/cloth.gdshaderinc"
uniform sampler2D painted_albedo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D painted_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D painted_roughness : hint_default_white, filter_linear_mipmap_anisotropic;
// Optional Ultra-only linear atlas: shell, cloth, bindings, signed finish variation.
uniform sampler2D surface_response : hint_default_black, filter_linear_mipmap_anisotropic;
uniform bool surface_enabled = false;
uniform vec4 paint_multiplier : source_color = vec4(1.0);
uniform vec4 roughness_channel = vec4(0.0, 1.0, 0.0, 0.0);
uniform float base_roughness = 0.94;
uniform float normal_strength = 0.0;
varying vec3 old_hide;
uniform bool close_to = false;
uniform sampler2D made_of : hint_default_black, filter_linear_mipmap;      // r shell, g cloth, b straps
varying highp vec3 on_him;
varying vec3 way;
varying float hollow;

float patina_hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.19,0.13,0.23));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float age_noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(
		mix(mix(patina_hash(i),patina_hash(i+vec3(1,0,0)),f.x),
			mix(patina_hash(i+vec3(0,1,0)),patina_hash(i+vec3(1,1,0)),f.x),f.y),
		mix(mix(patina_hash(i+vec3(0,0,1)),patina_hash(i+vec3(1,0,1)),f.x),
			mix(patina_hash(i+vec3(0,1,1)),patina_hash(i+vec3(1,1,1)),f.x),f.y),f.z);
}
void vertex() {
	on_him = CUSTOM0.xyz; way = NORMAL; hollow = COLOR.r;
	old_hide = VERTEX;  // object-space so the stone grain rides with every breath
}
// Skin: folds, and little plates between them. How far it is to the edge of one, which one it is.
vec2 plates(highp vec2 p) {
	highp vec2 i = floor(p); vec2 f = fract(p); float d1 = 9.0, d2 = 9.0, id = 0.0;
	for (int y = -1; y <= 1; y++) { for (int x = -1; x <= 1; x++) { vec2 g = vec2(float(x), float(y)); float o = c1(i + g); vec2 r = g + 0.5 + 0.42 * vec2(sin(o * 40.0), cos(o * 63.0)) - f; float d = dot(r, r); if (d < d1) { d2 = d1; d1 = d; id = o; } else if (d < d2) { d2 = d; } } }
	return vec2(sqrt(d2) - sqrt(d1), id);
}
void fragment() {
	vec3 baked = texture(painted_albedo, UV).rgb * paint_multiplier.rgb;
	vec3 soft_rgb = sqrt(max(vec3(0.0), baked));
	float high = max(soft_rgb.r,max(soft_rgb.g,soft_rgb.b));
	float low = min(soft_rgb.r,min(soft_rgb.g,soft_rgb.b));
	// Blue/green and brick-red cloth retain their painted color. Ochre hide,
	// bones and shell can take lichen and erosion without dulling the patchwork.
	float chroma = (high-low) / max(0.18,high);
	float gold = smoothstep(0.04,0.18,soft_rgb.r-soft_rgb.b)
		* smoothstep(-0.02,0.10,soft_rgb.g-soft_rgb.b)
		* (1.0-smoothstep(0.08,0.23,soft_rgb.r-soft_rgb.g));
	float natural = clamp(1.0-smoothstep(0.08,0.44,chroma)+gold*0.44,0.16,1.0);
	vec3 p = old_hide;
	float broad = age_noise(p * vec3(5.4,6.8,5.2));
	float pitted = age_noise(p * vec3(32.0,34.0,29.0));
	float coarse = age_noise(p * vec3(11.0,16.0,9.5));
	float belly = 1.0-smoothstep(0.55,0.95,length(p.xz*vec2(1.05,0.87)));
	float rim = smoothstep(0.18,0.45,length(p.xz*vec2(1.0,0.82)));
	float shell = belly * smoothstep(0.23,0.45,p.y);
	// Soft curved grain. The thin bands stop and restart in the native texture
	// like exposed growth rings, rather than drawing stripes across the face.
	float contour = p.y*14.0 + length(p.xz*vec2(0.87,0.70))*8.2 + broad*1.2;
	float groove = 1.0-smoothstep(0.015,max(0.09,fwidth(contour)*1.4),abs(fract(contour)-0.50));
	groove *= smoothstep(0.34,0.72,coarse) * shell * natural;
	float chips = smoothstep(0.65,0.79,pitted*0.69 + coarse*0.31) * (0.28+shell*0.72) * natural;
	float low_rim = (1.0-smoothstep(0.24,0.55,p.y)) * rim;
	float verdigris = smoothstep(0.50,0.73,broad*0.63+coarse*0.37) * natural * (0.23+low_rim*0.58);
	float mineral_light = smoothstep(0.38,0.85,broad) * natural * (0.60+shell*0.28);
	float luma = dot(baked,vec3(0.2126,0.7152,0.0722));
	vec3 old_pigment = mix(baked, vec3(luma)*vec3(1.04,0.99,0.83),0.20*natural);
	old_pigment *= mix(0.88,1.14,broad*0.86 + pitted*0.14) - groove*0.24;
	old_pigment = mix(old_pigment,vec3(0.23,0.22,0.16),mineral_light*0.16+chips*0.19);
	old_pigment = mix(old_pigment,vec3(0.086,0.115,0.061),verdigris*0.33);
	ALBEDO = mix(baked,old_pigment,0.92);
	float rough = dot(texture(painted_roughness, UV),roughness_channel) * base_roughness;
	ROUGHNESS = clamp(mix(rough,0.86,0.23+natural*0.58)-low_rim*0.16+chips*0.07,0.33,0.97);
	SPECULAR = mix(0.40,0.31,natural) + low_rim*0.07;
	if (surface_enabled) {
		vec4 authored = texture(surface_response, UV);
		// Fade by texture footprint so mipmapped distant cloth keeps its original read.
		float footprints = max(length(dFdx(UV)), length(dFdy(UV))) * float(textureSize(surface_response, 0).x);
		float near_finish = 1.0 - smoothstep(1.55, 4.75, footprints);
		vec3 kind = authored.rgb * near_finish;
		float coverage = clamp(kind.r + kind.g + kind.b, 0.0, 1.0);
		if (coverage > 0.0001) {
			float grain = (authored.a - 0.5) * 2.0;
			vec3 scute = mix(ALBEDO, baked, 0.62) * vec3(1.04, 1.045, 1.055);
			scute *= 1.0 + grain * 0.10;
			vec3 yarn = mix(ALBEDO, baked, 0.78);
			float yarn_value = dot(yarn, vec3(0.2126,0.7152,0.0722));
			yarn = mix(vec3(yarn_value), yarn, 1.11) * (1.0 + grain * 0.16);
			vec3 binding = mix(ALBEDO, baked, 0.48) * vec3(1.045, 1.01, 0.955);
			binding *= 1.0 + grain * 0.12;
			ALBEDO = ALBEDO * (1.0 - coverage) + kind.r * scute + kind.g * yarn + kind.b * binding;
			float satin = clamp(0.515 + grain * 0.16 + chips * 0.11, 0.40, 0.67);
			float wool = clamp(0.91 + grain * 0.11, 0.82, 0.98);
			float hide_binding = clamp(0.67 + grain * 0.13, 0.55, 0.82);
			ROUGHNESS = ROUGHNESS * (1.0 - coverage) + kind.r * satin + kind.g * wool + kind.b * hide_binding;
			SPECULAR = SPECULAR * (1.0 - coverage) + kind.r * 0.445 + kind.g * 0.24 + kind.b * 0.34;
		}
	}
	NORMAL_MAP = texture(painted_normal, UV).xyz;
	NORMAL_MAP_DEPTH = normal_strength * (1.28+natural*0.35);
	if (close_to) {
		vec3 w = pow(abs(normalize(way)), vec3(4.0)); highp vec2 q = w.y > max(w.x, w.z) ? on_him.xz : w.x > w.z ? on_him.zy : on_him.xy; float px = length(fwidth(q)) * 0.7 + 1e-5; vec4 made = texture(made_of, UV); float shell_ = clamp(made.r * 1.6, 0.0, 1.0), cloth_ = clamp(made.g * 1.6, 0.0, 1.0) * (1.0 - shell_), skin_ = (1.0 - shell_) * (1.0 - cloth_);
		vec3 col = ALBEDO; float raise = 0.0; float folds = cf(q * 1.7 + 9.0), fine = cf(q * 9.0);
		if (cloth_ > 0.02) {                                                        // each thread's dyed one colour: that's what keeps a blown-up painting from looking like one
			float seen = 1.0 - smoothstep(0.006, 0.020, px); highp vec2 t = q / 0.024; vec2 f = fract(t) - 0.5; highp vec2 id = floor(t); float over = mod(id.x + id.y, 2.0); vec2 back = -f * 0.024; vec2 qx = dFdx(q), qy = dFdy(q); float det = qx.x * qy.y - qx.y * qy.x;
			vec2 uv = UV; if (abs(det) > 1e-12) { vec2 s = vec2(back.x * qy.y - back.y * qy.x, qx.x * back.y - qx.y * back.x) / det; uv += clamp(dFdx(UV) * s.x + dFdy(UV) * s.y, vec2(-0.004), vec2(0.004)); }
			float round_ = 1.0 - 3.2 * (over > 0.5 ? f.y * f.y : f.x * f.x); float own = c1(over > 0.5 ? vec2(id.y, 3.0) : vec2(id.x, 71.0)); vec3 yarn = texture(painted_albedo, uv).rgb * paint_multiplier.rgb; float grey = dot(yarn, vec3(0.3, 0.55, 0.15)); yarn = max(mix(vec3(grey), yarn, 1.18), vec3(0.0));
			yarn *= mix(1.0, (0.52 + 0.56 * round_) * (0.80 + 0.36 * own), seen) * (0.72 + 0.46 * folds); col = mix(col, yarn, cloth_ * 0.92); raise += cloth_ * (round_ * 0.0030 * seen + folds * 0.050); ROUGHNESS = mix(ROUGHNESS, 0.95, cloth_);
		}
		if (skin_ > 0.02) {
			float seen = 1.0 - smoothstep(0.010, 0.035, px); vec2 a = plates(q / 0.105 + 0.5 * vec2(folds, fine)), b = plates(q / 0.030); float lump = smoothstep(0.0, 0.22, a.x), pore = smoothstep(0.0, 0.25, b.x); float crease = abs(cf(q * vec2(1.3, 3.6) + 31.0) - 0.5);
			float dark = mix(1.0, (0.50 + 0.50 * lump) * (0.78 + 0.22 * pore) * (0.86 + 0.26 * a.y), seen) * (0.62 + 0.38 * smoothstep(0.0, 0.05, crease)); float wet = smoothstep(1.30, 1.75, col.r / max(col.g, 0.004)); dark = mix(dark, 0.86 + 0.22 * fine, wet * 0.85); lump = mix(lump, fine, wet); pore *= 1.0 - wet; col *= mix(1.0, dark * 1.12, skin_); raise += skin_ * ((lump * 0.0110 + pore * 0.0022) * seen + smoothstep(0.0, 0.07, crease) * 0.016); ROUGHNESS = mix(ROUGHNESS, mix(0.60 + 0.25 * fine, 0.24 + 0.2 * fine, wet), skin_ * 0.8);
		}
		if (shell_ > 0.02) {
			float seen = 1.0 - smoothstep(0.006, 0.024, px); float ring = abs(fract(cf(q * 0.55) * 9.0 + 0.6 * fine) - 0.5) * 2.0; float crack_ = abs(cf(q * 1.1 + 61.0) - 0.5); float cut = 1.0 - smoothstep(0.0, 0.012 + px, crack_);
			col *= mix(1.0, (0.80 + 0.26 * ring) * (0.80 + 0.36 * fine) * (1.0 - 0.60 * cut), shell_); raise += shell_ * (ring * 0.0060 * seen + fine * 0.010 - cut * 0.014); ROUGHNESS = mix(ROUGHNESS, 0.46 + 0.3 * fine, shell_ * 0.6);
		}
		col *= mix(0.42, 1.10, smoothstep(0.22, 0.60, hollow)); ALBEDO = max(col, vec3(0.0));
		highp vec3 r1 = dFdx(VERTEX), r2 = dFdy(VERTEX); vec3 n = normalize(NORMAL); vec3 s1 = cross(r2, n), s2 = cross(n, r1); float dd = dot(r1, s1); vec3 lean = sign(dd) * (dFdx(raise) * s1 + dFdy(raise) * s2); NORMAL = normalize(mix(n, normalize(abs(dd) * n - lean), 0.9));
	}
}
