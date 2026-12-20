shader_type spatial;

// Preserve the original scan/UV painting. Layer long leaf fibers and fine
// crinkles into the matte wrap; the baked amber drips stay smooth and glossy.
uniform sampler2D original_albedo : source_color, filter_linear_mipmap_anisotropic;
uniform float honey_ignited : hint_range(0.0, 1.0) = 0.0;
varying vec3 roll_pos;

void vertex() {
	roll_pos = VERTEX;
}

float hash21(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise_at(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0)), f.x), f.y);
}

float grain(vec2 p) {
	return noise_at(p * vec2(50.0, 10.0)) * 0.52
		+ noise_at(p * vec2(137.0, 39.0) + 7.1) * 0.30
		+ noise_at(p * vec2(155.0, 121.0) - 3.2) * 0.18;
}

void fragment() {
	vec3 original = texture(original_albedo, UV).rgb;
	float amber = smoothstep(0.09, 0.24, (original.r - original.b) / max(0.13, original.r))
		* smoothstep(1.19, 1.48, original.r / max(0.04, original.g));
	vec2 p = vec2(roll_pos.x + roll_pos.z * .20, roll_pos.y - roll_pos.z * .47);
	p.x += .055 * sin(p.y * 24.0);
	float g = grain(p);
	float contrast = 1.0 + (g - .54) * .62;
	vec3 wrap = original * vec3(.85, 1.04, .81) * contrast;
	vec3 syrup = original * (1.01 + noise_at(p * 69.0) * .055);
	ALBEDO = mix(wrap, syrup, amber);
	ROUGHNESS = mix(.82, .30, amber);
	METALLIC = 0.0;
	SPECULAR = mix(.27, .58, amber);
	// Only the UV-painted honey emits. Vary the core so solid amber
	// rivulets stay legible rather than flattening into a white decal.
	float glaze = smoothstep(.31, .83, amber);
	float lit_grain = .83 + noise_at(p * 44.0) * .24;
	vec3 hot_honey = mix(vec3(1.0,.22,.017), vec3(1.0,.60,.069),
		smoothstep(.22,.88,original.r));
	EMISSION = hot_honey * (1.62*glaze + .87*pow(glaze,3.0)) * lit_grain * honey_ignited;
	// Derivatives of the small height field add real lighting response
	// without another texture asset or sharp geometry on the shared model.
	vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX);
	vec3 sx = cross(dy, NORMAL), sy = cross(NORMAL, dx);
	float det = dot(dx, sx);
	float height = g * (1.0 - amber) * .00036;
	vec3 bump = sign(det) * (dFdx(height) * sx + dFdy(height) * sy);
	NORMAL = normalize(max(abs(det), .00000001) * NORMAL - bump);
}
