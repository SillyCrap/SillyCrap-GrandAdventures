shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Table silver in a room with a lot of candles (scripts/world/wonder_red.gd): there's nothing down there it could really mirror, so what it shows is worked out from which way it's turned.
uniform vec4 tint = vec4(0.74, 0.73, 0.70, 1.0);
uniform vec4 warm = vec4(1.0, 0.62, 0.26, 1.0);
uniform sampler2D dust : repeat_enable, filter_linear_mipmap;
uniform float tarnish = 0.5;
uniform float spotty = 0.35;
varying vec3 at;

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz; float up = r.y, a = atan(r.x, r.z);
	float blot = texture(dust, at.xz * 0.11 + at.y * 0.07).r, spots = texture(dust, at.xy * 0.45 + at.z * 0.3).r;
	float room = 0.20 + 0.30 * smoothstep(-0.5, 0.9, up) + 0.14 * smoothstep(0.02, 0.0, abs(up - 0.05) - 0.05);                 // (the dark over it, the edge of the table)
	float flames = 0.0; for (int k = 0; k < 5; k++) { float b = float(k) * 1.2566 + 0.5; vec2 d = vec2(sin(a - b) * 1.7, up - 0.34 - 0.12 * sin(float(k) * 2.4)); flames += exp(-dot(d * vec2(3.4, 1.7), d * vec2(3.4, 1.7)) * 6.0); }
	float old = clamp(tarnish * smoothstep(0.36, 0.66, blot) + spotty * smoothstep(0.58, 0.75, spots), 0.0, 1.0); vec3 c = tint.rgb * room * 1.8 + warm.rgb * flames * 0.95; c = mix(c, vec3(0.16, 0.115, 0.08) * (0.6 + room), old * 0.62);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0); c += tint.rgb * rim * 0.16;
	vec3 lit = tint.rgb * 0.32 * (1.0 - old * 0.6); ALBEDO = OUTPUT_IS_SRGB ? lit : pow(lit, vec3(2.2)); EMISSION = (OUTPUT_IS_SRGB ? c : pow(max(c, vec3(0.0)), vec3(2.2))) * 0.62; ROUGHNESS = mix(0.28, 0.6, old); SPECULAR = 0.7;
}
