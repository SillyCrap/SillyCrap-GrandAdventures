extends RefCounted
## Flight-only anime speed strokes and soft local blur. The real wings keep their own cadence.
## This plane uses the real rear wing rig's coordinate system and ordinary depth testing.

const SHADER_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
uniform float phase = 0.0;
uniform float flight_blur : hint_range(0.0, 1.0) = 1.0;

float sweep(vec2 p, float height, float center, float first, float last, float width) {
	float x = abs(p.x);
	float u = smoothstep(first, first + .085, x) * (1.0 - smoothstep(last - .09, last, x));
	float curve = height + 1.15 * (x - center) * (x - center);
	return u * (1.0 - smoothstep(width * .20, width, abs(p.y - curve)));
}

void fragment() {
	vec2 p = (UV - vec2(.5)) * vec2(2.0, 1.0);
	float beat = phase * 6.2831853;
	p.y += .016 * sin(beat);
	// Three tapered anime sweeps. Each has a narrow core and a wider,
	// feathered echo; the echoes fake wing-local exposure blur.
	float front = sweep(p, -.046, .74, .53, .944, .021);
	float upper = sweep(p, .065, .78, .65, .993, .016);
	float tail = sweep(p, -.139, .78, .57, .906, .012);
	float ghost = max(sweep(p, -.036, .74, .46, .981, .101),
				max(sweep(p, .070, .81, .57, .998, .071),
					sweep(p, -.130, .79, .54, .952, .062)));
	float sharp = max(front * .64, max(upper * .51, tail * .34));
	float angle_fade = smoothstep(.13, .70, abs(dot(normalize(NORMAL), normalize(VIEW))));
	float near_fade = 1.0 - smoothstep(3.0, 7.0, length(VERTEX));
	float wave = .82 + .18 * abs(cos(beat));
	ALBEDO = mix(vec3(.91, .91, .87), vec3(1.0, .95, .81), min(1.0, sharp * 2.0));
	ALPHA = clamp(sharp + ghost * .30, 0.0, .82) * angle_fade * near_fade * flight_blur * wave;
}
"""

static func add_to(model: Node3D) -> ShaderMaterial:
	var strokes := MeshInstance3D.new()
	strokes.name = "CloseWingMotionLines"
	var plate := QuadMesh.new()
	plate.size = Vector2(1.16, .42)
	strokes.mesh = plate
	strokes.position = Vector3(0.0, .56, -.28)
	strokes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	strokes.visibility_range_end = 7.1
	strokes.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = SHADER_CODE
	strokes.material_override = material
	model.add_child(strokes)
	return material
