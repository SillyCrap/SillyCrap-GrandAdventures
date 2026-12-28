shader_type spatial;
// The honey smoke rolling out of the bee cave and over the bog (scripts/world/honey_haze.gd). One puff each; they follow the ways in
// the picture, from the mouth outwards, getting bigger and thinner. INSTANCE_CUSTOM: dice, where in the queue, which way, how far off its middle.
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled, skip_vertex_transform;
uniform sampler2D billow : filter_linear_mipmap, repeat_enable;
uniform sampler2D ways : filter_linear, repeat_disable;
uniform vec3 mid;
uniform float secs = 46.0;
uniform float breath = 0.0;                    // the cave breathing in
uniform float since = 1000.0;                  // seconds since it last sneezed
uniform float thick = 1.0;
uniform vec3 dimensional_tint : source_color = vec3(.57,.26,.72);
uniform float dimensional_mix = .28;
global uniform float window_dusk;
#ifdef SOFT
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
#endif
varying float dice;
varying float much;
varying float up;
varying float wave;
varying vec2 spot;

void vertex() {
	dice = INSTANCE_CUSTOM.x; float t = fract(INSTANCE_CUSTOM.y + TIME / secs * (0.85 + 0.3 * dice));
	t = max(t - breath * 0.16 * (1.0 - t) * (1.0 - t), 0.0);
	float side_ = INSTANCE_CUSTOM.w; vec4 here = texture(ways, vec2(mix(0.5, 47.5, t) / 48.0, INSTANCE_CUSTOM.z)); vec4 next = texture(ways, vec2(mix(0.5, 47.5, min(t + 0.03, 1.0)) / 48.0, INSTANCE_CUSTOM.z));
	vec2 ahead = normalize(next.xz - here.xz + vec2(0.0001)); float spread = mix(0.8, 5.2, smoothstep(0.0, 0.35, t));
	float far = here.w - since * 13.0; wave = exp(-far * far / 60.0) * exp(-since * 0.22);              // the sneeze, on its way down the lake
	highp vec3 at = mid + here.xyz + vec3(-ahead.y, 0.0, ahead.x) * side_ * spread + vec3(ahead.x, 0.0, ahead.y) * wave * 2.0;
	at += vec3(sin(TIME * 0.11 + dice * 40.0), 0.25 * sin(TIME * 0.17 + dice * 17.0), cos(TIME * 0.09 + dice * 23.0)) * 0.9 * smoothstep(0.02, 0.2, t);
	float size = mix(3.0, 11.5, pow(t, 0.55)) * (0.75 + 0.5 * dice) * (1.0 + 0.35 * wave); at.y += size * 0.10 + dice * 0.8 + wave * 0.8;
	vec3 v = (VIEW_MATRIX * vec4(at, 1.0)).xyz; spot = VERTEX.xy * 2.0;
	vec3 stand = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); vec3 across = normalize(cross(stand, normalize(-v) + vec3(0.0, 0.0001, 0.0)));
	vec3 high = normalize(mix(cross(normalize(-v), across), stand, 0.55));
	much = smoothstep(0.0, 0.035, t) * (1.0 - smoothstep(0.62, 1.0, t)) * mix(1.25, 0.62, smoothstep(0.0, 0.45, t)) * (1.0 + 1.6 * wave) * thick;
	much *= smoothstep(size * 0.22, size * 0.62 + 1.5, -v.z);                    // never a faceful
	VERTEX = much < 0.003 ? vec3(0.0) : v + (across * spot.x + high * spot.y * 0.50) * size * 0.5;
	up = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y - mid.y;
	NORMAL = normalize(stand + across * spot.x * 0.7 + vec3(0.0, 0.0, 0.45));
}

void fragment() {
	float out_ = dot(spot, spot); if (out_ > 1.0) { discard; }
	float a = dice * 6.283 + TIME * 0.02 * (dice - 0.5); mat2 roll = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))); vec2 q = roll * spot;
	vec4 big = texture(billow, q * 0.17 + vec2(dice * 7.1, dice * 3.7 + TIME * 0.004)); vec4 small = texture(billow, q * 0.41 - vec2(dice * 3.3 + TIME * 0.007, dice * 5.9)); float lumps = big.r * 0.62 + small.r * 0.38;
	float body = (1.0 - out_) * 1.25 - (1.0 - lumps) * 1.05;
	ALPHA = smoothstep(0.0, 0.85, body) * 0.42 * much * smoothstep(0.0, 1.1, up);
#ifdef SOFT
	float z = texture(depth_tex, SCREEN_UV).r; vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, OUTPUT_IS_SRGB ? z * 2.0 - 1.0 : z, 1.0); ALPHA *= smoothstep(0.0, 1.8, VERTEX.z - behind.z / behind.w);
#endif
	vec2 slope = ((big.gb - 0.5) * 1.3 + (small.gb - 0.5) * 0.8) * roll; NORMAL = normalize(NORMAL + vec3(slope, 0.0));
	float fold = smoothstep(0.15, 0.80, lumps); vec3 col = mix(vec3(0.80, 0.50, 0.20), vec3(1.0, 0.83, 0.50), fold); col = mix(col, vec3(1.0, 0.74, 0.30), wave * 0.5);
	// Only the Cauldron adapts Claude's actual honey smoke to dimensional purple.
	float curl = .5+.5*sin(q.x*3.0 + q.y*2.1 + dice*7.0 - TIME*.21);
	col = mix(col, dimensional_tint, dimensional_mix*(.28+.72*curl));
	ALBEDO = OUTPUT_IS_SRGB ? col : pow(col, vec3(2.2)); ROUGHNESS = 1.0;
	EMISSION = ALBEDO * mix(0.075, 0.145, window_dusk) * (1.0 + 2.0 * wave);
}

void light() {
	float k = dot(NORMAL, LIGHT) * 0.5 + 0.5; float through = pow(clamp(-dot(VIEW, LIGHT), 0.0, 1.0), 4.0) * 0.8;      // honey, so it glows with the sun behind it
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (mix(0.35, 1.0, k * k) + through) / PI;
}
