shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
// A big old hanging. It breathes a little; and when it's time it comes down, one side first, and lies in a heap. UV.y goes from the rail (0) to the hem (1).
uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic;
uniform float gone = 0.0;                                       // 0 up, 1 down
uniform float high = 22.0;                                      // from the rail to the hem
uniform float under = 6.0;                                      // and from the hem to the floor
uniform float breath = 1.0;

void vertex() {
	float x = UV.x, y = UV.y, t = max(gone * 2.3 - x * 0.85 - 0.12 * sin(x * 9.0), 0.0), fell = t * t * 26.0, left = high * (1.0 - y) + under, up = max(left - fell, 0.0), heap = 1.0 - smoothstep(0.0, 3.0, up);
	VERTEX.z += (0.16 * sin(x * 21.0 + 0.6 * y) + 0.09 * sin(x * 47.0 + 1.0)) * (1.0 - heap) + breath * 0.22 * sin(TIME * 0.6 + x * 3.0 + y * 2.2) * y * y * (1.0 - min(t, 1.0));
	if (gone > 0.0) { VERTEX.y += up - left; float lies = heap * step(0.001, t); VERTEX.z += lies * (0.25 + 1.5 * fract(y * 5.0) * (0.6 + 0.4 * sin(x * 13.0 + y * 40.0))); VERTEX.y += lies * (0.10 + 0.42 * abs(sin(y * 31.0 + x * 7.0)) * (0.55 + 0.45 * sin(x * 17.0))); VERTEX.x += lies * 0.5 * sin(y * 23.0); }
	NORMAL = normalize(vec3(-0.32 * cos(x * 21.0 + 0.6 * y) - 0.25 * cos(x * 47.0 + 1.0), 0.06 + 0.7 * heap, 1.0));
}

void fragment() {
	vec4 p = texture(picture, UV); if (OUTPUT_IS_SRGB) p.rgb = pow(p.rgb, vec3(0.4545)); vec3 c = p.rgb; if (!FRONT_FACING) { c = vec3(dot(c, vec3(0.3))) * 0.6 + 0.02; }
	if (!OUTPUT_IS_SRGB) c *= 1.9;
	ALBEDO = c; ALPHA = p.a; ALPHA_SCISSOR_THRESHOLD = 0.5; ROUGHNESS = 0.92; SPECULAR = 0.15; BACKLIGHT = c * 0.12;
}
