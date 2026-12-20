extends RefCounted
## Optional close-range wing speed marks, separate from the Queen's actual wing skin.
## This plane uses the real rear wing rig's coordinate system and ordinary depth testing.

const SHADER_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
uniform float phase = 0.0;
void fragment() {
	vec2 p = (UV - vec2(.5)) * vec2(2.0, 1.0);
	float x = abs(p.x);
	// Two small curved dashes per outer wing, with tapered heads and tails.
	float q = abs(p.y + .04 - .85 * (x - .76) * (x - .76));
	float d1 = (1.0 - smoothstep(.008, .023, q))
		* smoothstep(.61, .68, x) * (1.0 - smoothstep(.82, .91, x));
	float d2 = (1.0 - smoothstep(.006, .018, abs(p.y - .061 - .85 * (x - .76) * (x - .76))))
		* smoothstep(.72, .79, x) * (1.0 - smoothstep(.86, .96, x));
	float angle_fade = smoothstep(.32, .77, abs(dot(NORMAL, VIEW)));
	float near_fade = 1.0 - smoothstep(3.0, 7.0, length(VERTEX));
	ALBEDO = vec3(1.0, .91, .73);
	ALPHA = max(d1 * .38, d2 * .20) * angle_fade * near_fade
		* (.64 + .36 * abs(cos(phase * 6.2831853)));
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
