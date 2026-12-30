shader_type spatial;
// Honey that's come over an edge and is creeping down in tongues. (Liquid.ooze)
// UV: metres along the edge, metres down. UV2: 0..1 down this bit of it, how far round the tongue (0 its middle, 1 its side). COLOR.a: how thick. NORMAL's the way out from the wall.
render_mode blend_mix, depth_draw_always, diffuse_burley, specular_schlick_ggx, cull_disabled;
#include "res://shaders/honey_light.gdshaderinc"
uniform float speed = 1.0;               // (Liquid.run: it's really running)
uniform float fold = 1.0;
uniform float drawn = 1.0;               // less than 1: pulled out long, the way it falls
uniform float broad = 1.0;               // more than 1: fewer, wider folds
uniform float dense = 1.0;               // how much more of it there is to look through than you'd think
uniform float sags = 1.0;                // it hangs, and stretches and shrinks a bit. 0: it's lying in something
uniform float backlit = 0.0;                 // there's light behind it
varying float fat;
varying vec2 down;
// lumps creeping down it
float lumps(vec2 p) { p.y *= drawn; p.x /= broad; float t = mod(liquid_now, 3600.0) * speed * drawn; return hvn(vec2(p.x * 3.0, p.y * 2.2 - t * 0.16)) * 0.65 + hvn(vec2(p.x * 6.5 + 9.0, p.y * 4.6 - t * 0.27)) * 0.35; }
void vertex() { down = UV; fat = COLOR.a; float slow = sin(mod(liquid_now, 628.318) * 0.35 + UV.x * 3.1) * 0.035 * UV2.x; VERTEX.y -= UV.y * slow * sags; VERTEX += normalize(vec3(NORMAL.x, 0.0, NORMAL.z) + 0.0001) * (lumps(UV) - 0.45) * 0.05 * fold * smoothstep(0.15, 0.35, UV2.x) * (1.0 - smoothstep(0.85, 1.0, UV2.x)) * (1.0 - UV2.y * UV2.y); }
void fragment() {
	float e = 0.03, l = lumps(down); vec2 g = vec2(lumps(down + vec2(e, 0.0)) - l, lumps(down + vec2(0.0, e)) - l) / e * 0.055 * fold; vec3 n = normalize(NORMAL + (g.x * -TANGENT + g.y * (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz) * 1.2); if (!FRONT_FACING) n = NORMAL; NORMAL = n;
	vec3 a, l_; vec4 m; float face = clamp(dot(n, VIEW), 0.15, 1.0); honey(VERTEX, n, VIEW, SCREEN_UV, clamp(fat * 0.09 * dense * (0.6 + 0.8 * l) / face, 0.01, 0.4), false, -mod(liquid_now, 3600.0) * 0.02 * speed, PROJECTION_MATRIX, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, a, l_, m); 
	ALBEDO = a; EMISSION = l_ + out_(vec3(1.0, 0.30, 0.018) * backlit) * (0.45 + 0.75 * l) * (0.35 + 0.65 * face); RADIANCE = m; NORMAL = n; ROUGHNESS = 0.06; SPECULAR = 0.5; BACKLIGHT = out_(vec3(0.30, 0.085, 0.004)); 
}
