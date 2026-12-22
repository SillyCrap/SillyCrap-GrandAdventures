shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, skip_vertex_transform, specular_disabled, shadows_disabled;
// One puff of a plume of smoke (scripts/props/smoke_plume.gd, which moves them). Each is a flat square facing you, painted as a
// lumpy ball: light rolls round it, it glows a little with the sun behind it, and as it gets old it's eaten away into wisps.
// Packed into the puff's matrix: x column: its size, how fast that's growing. y column: how fast it's going. z column: which side of the plume it's on.
// Origin: where it is.
// Custom: age 0..1, its own number, how far it's turned, how hot (0..1).

uniform sampler2D billow : repeat_enable, filter_linear_mipmap;
uniform float behind = 0.0;               // seconds before the last step of the simulation we're drawing
uniform float wisp = 1.0;                 // how readily it comes apart
uniform float self_light = 0.0;           // a flare lights its own smoke
uniform vec3 fire : source_color = vec3(1.0, 0.42, 0.12);
uniform vec2 far_fade = vec2(60.0, 80.0);
varying vec4 puff;
varying vec4 tint;
varying vec2 spot;
varying vec3 side;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz - MODEL_MATRIX[1].xyz * behind;
	float size = max(MODEL_MATRIX[0].x - MODEL_MATRIX[0].y * behind, 0.0);
	vec3 v = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	puff = INSTANCE_CUSTOM;
	tint = vec4(OUTPUT_IS_SRGB ? COLOR.rgb : pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)), COLOR.a);
	side = (VIEW_MATRIX * vec4(MODEL_MATRIX[2].xyz + vec3(0.0, 0.25, 0.0), 0.0)).xyz;
	tint.a *= smoothstep(size * 0.3 + 0.1, size * 1.1 + 0.7, -v.z) * (1.0 - smoothstep(far_fade.x, far_fade.y, length(v)));      // (never a faceful)
	spot = VERTEX.xy * 2.0;
	VERTEX = v + vec3(spot * size * step(0.004, tint.a), 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float out_ = dot(spot, spot);
	if (out_ > 1.0) { discard; }
	float turn = puff.z;
	mat2 roll = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
	vec2 q = roll * spot;
	vec2 own = vec2(puff.y * 7.13, puff.y * 3.71);
	vec3 big = texture(billow, q * 0.20 + own).rgb;
	vec3 small = texture(billow, q * 0.47 - own.yx + vec2(0.0, puff.x * 0.35)).rgb;
	float lumps = big.r * 0.62 + small.r * 0.38;
	float ball = sqrt(1.0 - out_);
	float body = (1.0 - out_) * 1.35 - (1.0 - lumps) * mix(0.80, 1.35, puff.x) * wisp;
	ALPHA = smoothstep(0.0, mix(0.55, 0.85, puff.x), body) * tint.a;
	vec2 slope = ((big.gb - 0.5) * 1.5 + (small.gb - 0.5) * 0.9) * roll;
	NORMAL = normalize(vec3(spot * 0.62 + slope, 0.20 + ball * 0.62) + side * 0.85);
	float fold = smoothstep(0.12, 0.78, lumps);
	ALBEDO = tint.rgb * mix(vec3(0.52, 0.51, 0.60), vec3(1.14, 1.12, 1.07), fold);
	EMISSION = tint.rgb * self_light * (1.0 - puff.x) * mix(0.55, 1.0, fold) + fire * puff.w * puff.w * ball * (0.4 + 0.6 * fold);
}

void light() {
	// Round and thick, so light gets a good way round it; in soft steps, like paint.
	float k = dot(NORMAL, LIGHT) * 0.5 + 0.5;
	float tone = 0.22 + 0.48 * smoothstep(0.20, 0.55, k) + 0.50 * smoothstep(0.58, 0.90, k);
	float through = pow(clamp(-dot(VIEW, LIGHT), 0.0, 1.0), 5.0) * (1.0 - ALPHA * 0.7) * 0.7;
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (mix(k * k, tone, 0.65) + through) / PI;
}
