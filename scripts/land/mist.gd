extends RefCounted
## A sea of cloud lying in the low ground between the peaks. It knows how high the ground is, so it thins to nothing where they
## meet; it thins round whoever's looking too. {"mist": 0.25} is how far up the land it comes (a share of the height); 0 for none.

const APART := 15.0


static func build(land, root: Node3D, much: float) -> void:
	if much <= 0.0: return
	var g = land.g; var lo := INF; var hi := -INF
	for v in g.h: lo = minf(lo, v); hi = maxf(hi, v)
	var level := lo + (hi - lo) * much; var box: Rect2 = g.box().grow(-4.0); var r := RandomNumberGenerator.new(); r.seed = land.seed_ + 77; var paint := ShaderMaterial.new(); paint.shader = load("res://shaders/land_mist.gdshader"); var billow = load("res://assets/textures/weather/smoke_billow.png"); paint.set_shader_parameter("billow", billow)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var w := maxi(int(box.size.x / 8.0), 2); var d := maxi(int(box.size.y / 8.0), 2)
	for layer in 2:                                                             # two sheets, for looking down on
		var y := level - 5.0 * layer
		for j in d + 1:
			for i in w + 1: var p := box.position + box.size * Vector2(float(i) / w, float(j) / d); var rim := minf(minf(i, w - i), minf(j, d - j)) / 3.0; st.set_color(Color(1, 1, 1, smoothstep(0.5, 9.0, y - g.height(p.x, p.y)) * clampf(rim, 0.0, 1.0))); st.set_uv(p / 60.0 + Vector2(0.37, 0.61) * layer); st.set_normal(Vector3.UP); st.add_vertex(Vector3(p.x, y, p.y))
		var first := layer * (w + 1) * (d + 1)
		for j in d: for i in w: var a := first + j * (w + 1) + i; for k in [a, a + 1, a + w + 1, a + 1, a + w + 2, a + w + 1]: st.add_index(k)
	var sheet := MeshInstance3D.new(); sheet.name = "SeaOfCloud"; sheet.mesh = st.commit(); sheet.material_override = paint; sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(sheet)
	var puffs := PackedFloat32Array(); var x := box.position.x                     # and billows standing in it, for looking across
	while x < box.end.x:
		var z := box.position.y
		while z < box.end.y:
			var p := Vector2(x + r.randf() * APART, z + r.randf() * APART); var deep: float = level - g.height(p.x, p.y); z += APART
			if deep < 4.0 or r.randf() > 0.75: continue
			var size := r.randf_range(18.0, 34.0); puffs.append_array(PackedFloat32Array([size, 0, 0, p.x, 0, size * 0.42, 0, level - minf(deep * 0.35, 5.0) + r.randf_range(-1.5, 2.0), 0, 0, size, p.y, 1.0, 1.0, 1.0, clampf(deep / 14.0, 0.0, 1.0), r.randf(), 1.0, 0.0, 0.0]))
		x += APART
	if puffs.is_empty(): return
	var quad := QuadMesh.new(); quad.size = Vector2.ONE; var many := MultiMeshInstance3D.new(); many.name = "Billows"; many.multimesh = load("res://scripts/land/dress.gd").many(quad, puffs); many.material_override = paint; many.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; many.custom_aabb = AABB(Vector3(box.position.x - 20, level - 25, box.position.y - 20), Vector3(box.size.x + 40, 50, box.size.y + 40)); root.add_child(many)
