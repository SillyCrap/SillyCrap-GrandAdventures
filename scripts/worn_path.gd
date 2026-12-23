extends RefCounted
class_name WornPath
## A trail people have walked bare, laid over the ground along a line of points: loam, chips of stone, and an edge that peters out.
## (For the old valley and the forest road. Land made with the land tool has roads of its own.)

const ROAD_SHADER := """
shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
varying vec2 terrain_xz;
void vertex() {
	terrain_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}
float hash_tile(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
void fragment() {
	vec2 p = terrain_xz;
	float patch = sin(p.x * 0.79 + sin(p.y * 0.84) * 2.1) * sin(p.y * 0.68 + p.x * 0.59);
	float grit = sin(p.x * 33.1 + p.y * 27.6) * sin(p.y * 41.0 - p.x * 19.3);
	float broad = sin(p.x * 0.23 + p.y * 0.19);
	vec2 cell = vec2(p.x + p.y * 0.34, p.y - p.x * 0.26) * vec2(2.9, 4.2);
	cell.x += fract(floor(cell.y) * 0.618) * 1.9;
	float wear = hash_tile(floor(cell));
	vec2 q = abs(fract(cell) - 0.5);
	float chip = 1.0 - smoothstep(0.30, 0.46, max(q.x, q.y));
	chip *= smoothstep(0.42, 0.78, wear) * smoothstep(-0.40, 0.55, patch + broad * 0.27);
	vec3 loam = mix(vec3(0.22, 0.168, 0.119), vec3(0.26, 0.184, 0.102), COLOR.g);
	vec3 stone = mix(vec3(0.29, 0.275, 0.237), vec3(0.40, 0.345, 0.242), COLOR.g);
	ALBEDO = mix(loam, stone * (0.85 + wear * 0.22), chip) * (1.0 + patch * 0.12 + grit * 0.04);
	ROUGHNESS = 0.92;
	SPECULAR = 0.18;
	float edge_break = (patch * 0.17 + grit * 0.08) * (1.0 - COLOR.a);
	ALPHA = clamp(COLOR.a * (0.95 + edge_break), 0.0, 1.0);
}
"""
static var _road_finish: ShaderMaterial


## Lay it along [line] (Vector3s: x and z count, the height's the ground's), [widths] metres to either side at each of them. [warmth] 0..1: how golden.
static func guide_trail(parent: Node3D, terrain, line: Array, widths: Array, warmth := 0.0) -> void:
	if line.size() < 2 or widths.size() != line.size():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const COLS := 13
	var rows := 0
	for i in line.size() - 1:
		var a: Vector3 = line[i]
		var b: Vector3 = line[i + 1]
		var before: Vector3 = line[maxi(0, i - 1)]
		var after: Vector3 = line[mini(line.size() - 1, i + 2)]
		var axis_a := Vector2(b.x - before.x, b.z - before.z).normalized()
		var axis_b := Vector2(after.x - a.x, after.z - a.z).normalized()
		var slices := maxi(3, ceili(Vector2(a.x - b.x, a.z - b.z).length() / 0.62))
		for row in range(slices + (1 if i == line.size() - 2 else 0)):
			var t := float(row) / float(slices)
			var phase := (float(i) + t) / float(line.size() - 1)
			var axis := axis_a.lerp(axis_b, t).normalized()
			var across := Vector2(-axis.y, axis.x)
			var center := Vector2(a.x, a.z).lerp(Vector2(b.x, b.z), t)
			var span := lerpf(float(widths[i]), float(widths[i + 1]), t) * (0.93 + 0.12 * sin(phase * 18.5))
			var entry := smoothstep(0.0, 0.08, phase) * (1.0 - smoothstep(0.92, 1.0, phase))      # (doesn't fade just before a fork or a bridge)
			for col in COLS:
				var u := 2.0 * float(col) / float(COLS - 1) - 1.0
				var p := center + across * u * span
				var fray := 0.08 * sin(p.x * 1.31 + p.y * 0.72) + 0.038 * cos(p.y * 3.1)
				var coverage := entry * (1.0 - smoothstep(0.48, 0.98, absf(u) + fray))
				st.set_color(Color(phase, warmth, 0.0, coverage * 0.91))
				st.add_vertex(Vector3(p.x, terrain.ground_y(p.x, p.y) + 0.051, p.y))
			rows += 1
	for row in rows - 1:
		for col in COLS - 1:
			var n := row * COLS + col
			for ix: int in [n, n + COLS, n + 1, n + 1, n + COLS, n + COLS + 1]:
				st.add_index(ix)
	st.generate_normals()
	if _road_finish == null:
		_road_finish = ShaderMaterial.new()
		_road_finish.shader = Shader.new()
		_road_finish.shader.code = ROAD_SHADER
	var ribbon := MeshInstance3D.new()
	ribbon.name = "FeatheredDryLoam"
	ribbon.mesh = st.commit()
	ribbon.material_override = _road_finish
	ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ribbon)
