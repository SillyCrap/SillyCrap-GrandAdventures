shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled, depth_draw_never, skip_vertex_transform;
// The soft edge of somebody in cloud (scripts/world/cloud_folk.gd): squares that always look your way, each hanging on to its spot on the body.
// All four corners are in the same place; UV says which one it is, UV2 how big and a dice. Blown to bits, they fly off, swell and thin out.
#include "res://shaders/bee_cloud.gdshaderinc"
uniform sampler2D billow : filter_linear_mipmap, repeat_enable;      // r: how thick; g, b: which way it bulges
uniform float unit = 1.0;
uniform float apart = 0.0;
varying vec3 at; varying vec3 n; varying vec3 side; varying vec3 above; varying float dice; varying float edge;

void vertex() {
	float grown = length(MODEL_MATRIX[0].xyz); float size = UV2.x * grown; dice = UV2.y; vec3 c = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = normalize(mat3(MODEL_MATRIX) * NORMAL + vec3(0.0, 1e-5, 0.0));
	float gone = apart * apart * (3.0 - 2.0 * apart); float whole = grown / unit;                                                              // (whole: from the middle of them out, in metres)
	c += n * size * (0.10 + 0.10 * sin(TIME * (0.5 + dice) + dice * 40.0));
	c += (n * (0.35 + 0.75 * dice) + vec3(sin(dice * 91.0), 0.35 + 0.5 * sin(dice * 53.0), cos(dice * 77.0)) * 0.35) * whole * 0.75 * gone;
	size *= (1.05 + 0.35 * sin(dice * 61.0)) * (1.0 + 1.5 * gone);
	edge = max(1.0 - smoothstep(0.10, 0.62, dot(n, normalize(CAMERA_POSITION_WORLD - c))), smoothstep(0.02, 0.3, apart));                         // (not before the face of them: only round the edge)
	if (edge < 0.01) size = 0.0;
	float turn = dice * TAU + TIME * 0.16 * (dice - 0.5); vec2 q = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * UV; side = INV_VIEW_MATRIX[0].xyz; above = INV_VIEW_MATRIX[1].xyz;
	at = c + (side * q.x + above * q.y) * size * 1.7; n += (side * q.x + above * q.y) * 0.75; UV = UV * 0.5 + 0.5;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz; NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec3 t = texture(billow, UV * 0.42 + vec2(dice * 7.3, dice * 3.1) + TIME * 0.004).rgb; vec2 q = UV * 2.0 - 1.0; float soft = 1.0 - smoothstep(0.0, 1.0, length(q)); float a = smoothstep(0.06, 0.62, soft * 1.5 - (1.0 - t.r) * 0.85);
	vec3 eye = normalize(CAMERA_POSITION_WORLD - at); vec3 m = normalize(n + 0.9 * (side * (t.g - 0.5) + above * (t.b - 0.5)));
	a *= 0.62 * edge * (1.0 - smoothstep(0.35 + 0.4 * dice, 1.0, apart)) * smoothstep(1.0, 5.0, distance(at, CAMERA_POSITION_WORLD)); if (a < 0.004) discard;
	float rim = 0.35 * (1.0 - a);
	ALBEDO = paint(bee_haze(cloud_late(cloud_colour(m, eye, 0.92, 0.0, rim), m, eye, rim), -eye, distance(at, CAMERA_POSITION_WORLD), 0.55)); ALPHA = a;
}
