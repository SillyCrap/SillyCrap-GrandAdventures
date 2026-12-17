extends RefCounted
## Visible outflow on the cave's east shoulder. No water volumes, collision or
## sticky coverage are created, and the approach and all existing basin rules stay dry.
const KNOTS := [
	Vector2(5.10, 0.30), Vector2(5.27, 1.18), Vector2(6.0, 2.62),
	Vector2(7.9, 4.60), Vector2(11.1, 5.90), Vector2(14.0, 8.20),
	Vector2(15.9, 11.95), Vector2(15.25, 14.50), Vector2(14.05, 15.72)
]
const SHOULDER := [-1.0, -0.81, -0.63, -0.32, 0.0, 0.32, 0.63, 0.81, 1.0]
const FINISH := """
shader_type spatial;
render_mode cull_disabled, blend_mix, depth_prepass_alpha;

void fragment() {
	float across = abs(UV.x);
	float stream = 1.0 - smoothstep(0.58, 0.81, across);
	float bank = 1.0 - smoothstep(0.79, 1.0, across);
	float wash = sin(UV.y * 1.95 - TIME * 0.62 + sin(UV.x * 11.0 + UV.y * 0.43) * 0.65);
	float pull = sin(UV.y * 7.3 - TIME * 1.7 + UV.x * 5.4);
	float grain = sin(UV.x * 23.5 + UV.y * 0.58 + 0.39 * sin(UV.y * 1.36));
	float thread = pow(clamp(0.53 + wash * 0.47 + 0.07 * pull, 0.0, 1.0), 3.0);
	float lip = smoothstep(0.51, 0.65, across) * (1.0 - smoothstep(0.65, 0.79, across));
	vec3 caramel = mix(vec3(0.23, 0.075, 0.012), vec3(0.62, 0.28, 0.040), 0.47 + 0.30 * wash + 0.17 * grain);
	vec3 gilded = mix(caramel, vec3(0.98, 0.56, 0.105), 0.29 * thread + lip * 0.35);
	vec3 damp = mix(vec3(0.11, 0.066, 0.029), vec3(0.29, 0.159, 0.046), 0.60 + 0.17 * grain + 0.17 * wash);
	ALBEDO = mix(damp, gilded, stream);
	ROUGHNESS = mix(0.76, 0.31 + wash * 0.066, stream);
	SPECULAR = mix(0.26, 0.67, stream);
	EMISSION = vec3(0.84, 0.34, 0.034) * stream * (0.065 + 0.115 * thread + lip * 0.065);
	NORMAL_MAP = vec3(0.5 + (grain * 0.17 + lip * sign(UV.x) * 0.21) * stream,
		0.5 + (pull * 0.105 + wash * 0.094) * stream, 1.0);
	NORMAL_MAP_DEPTH = 0.62;
	ALPHA = bank * COLOR.a;
}
"""


static func add_to(parent: Node3D, terrain: Terrain, mouth: Vector3, basin_surface: float) -> void:
	var course := PackedVector2Array()
	var origin := Vector2(mouth.x, mouth.z)
	for knot: Vector2 in KNOTS:
		course.append(origin + knot)
	var run := PackedVector2Array()
	for i in course.size() - 1:
		var a := course[i]
		var b := course[i+1]
		var previous := course[maxi(0, i - 1)]
		var later := course[mini(i+2, course.size()-1)]
		var count := maxi(3, ceili(a.distance_to(b) / 0.26))
		for j in count:
			var t := float(j) / count
			run.append(a.cubic_interpolate(b, previous, later, t))
	run.append(course[-1])
	var marks := PackedFloat32Array([0.0])
	for i in range(1, run.size()):
		marks.append(marks[i-1] + run[i-1].distance_to(run[i]))
	var length := marks[-1]
	var ground := terrain.visual_surface_vertices()
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in run.size():
		var center := run[i]
		var d := marks[i]
		var direction := (run[mini(run.size()-1, i+1)] - run[maxi(0, i-1)]).normalized()
		var side := Vector2(direction.y, -direction.x)
		var funnel := smoothstep(0.0, 2.1, d)
		var out := smoothstep(length - 4.0, length - 0.9, d)
		var width := lerpf(0.265, 0.57 + 0.105 * sin(d * 1.75) + 0.065 * sin(d * 3.12), funnel) + out * 0.23
		var drape := (1.0 - smoothstep(0.0, 2.1, d)) * 1.36
		var taper := 1.0 - smoothstep(length - 1.55, length, d)
		for u: float in SHOULDER:
			var p := center + side * (width * u)
			var land := terrain.visual_surface_y(p.x, p.y, ground)
			var crust := 0.029 + 0.05 * (1.0 - u*u)
			# A short run off the opening and onto the real rock plane, not a flat decal
			# floating across the entire bank. Soften where it disappears under the pool.
			var py := land + crust + drape
			if out > 0.0:
				py = lerpf(py, basin_surface + 0.016 - absf(u) * 0.018, out)
			mesh.set_uv(Vector2(u, d))
			mesh.set_color(Color(1.0, 1.0, 1.0, taper))
			mesh.add_vertex(Vector3(p.x, py, p.y))
	var strips := SHOULDER.size()
	for row in run.size() - 1:
		for col in strips - 1:
			var index := row * strips + col
			mesh.add_index(index)
			mesh.add_index(index+1)
			mesh.add_index(index+strips)
			mesh.add_index(index+1)
			mesh.add_index(index+strips+1)
			mesh.add_index(index+strips)
	mesh.generate_normals()
	mesh.generate_tangents()
	var shader := Shader.new()
	shader.code = FINISH
	var matter := ShaderMaterial.new()
	matter.shader = shader
	mesh.set_material(matter)
	var instance := MeshInstance3D.new()
	instance.name = "HoneyRiverFromCave"
	instance.mesh = mesh.commit()
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
