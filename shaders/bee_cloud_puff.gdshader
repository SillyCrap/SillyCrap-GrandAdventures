shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled, depth_draw_never, skip_vertex_transform;
// A loose bit of cloud over Bee-lantis (fun_clouds.gd puff()): a square that always looks your way, as big as the particle is.
#include "res://shaders/bee_cloud.gdshaderinc"
uniform sampler2D billow : filter_linear_mipmap, repeat_enable;      // r: how thick; g, b: which way it bulges
varying vec3 at; varying vec3 side; varying vec3 above; varying vec2 q; varying float dice;

void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz; float size = length(MODEL_MATRIX[1].xyz); dice = fract(sin(float(INSTANCE_ID) * 12.9898) * 43758.5); q = UV * 2.0 - 1.0; q.y = -q.y;
	side = INV_VIEW_MATRIX[0].xyz; above = INV_VIEW_MATRIX[1].xyz; at = c + (side * q.x + above * q.y) * size; VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz; NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec3 t = texture(billow, UV * 0.5 + vec2(dice * 7.3, dice * 3.1) + TIME * 0.01).rgb; float r = length(q); float a = smoothstep(0.05, 0.75, (1.0 - smoothstep(0.0, 1.0, r)) * 1.7 - (1.0 - t.r) * 0.8);
	vec3 eye = normalize(CAMERA_POSITION_WORLD - at); vec3 m = normalize(side * (q.x + 1.2 * (t.g - 0.5)) + above * (q.y + 1.2 * (t.b - 0.5)) + eye * 0.5);
	a *= 0.9 * smoothstep(0.3, 2.0, distance(at, CAMERA_POSITION_WORLD)); if (a < 0.004) discard; float rim = 0.4 * (1.0 - a);
	ALBEDO = paint(bee_haze(cloud_late(cloud_colour(m, eye, 0.92, 0.0, rim), m, eye, rim), -eye, distance(at, CAMERA_POSITION_WORLD), 0.55)); ALPHA = a;
}
