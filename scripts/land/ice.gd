extends RefCounted
## What the cold makes of water: falls frozen into curtains with the stream still running down the middle, and icicles.

const R := preload("res://scripts/land/rocks.gd")
static var _paint: ShaderMaterial


static func paint() -> ShaderMaterial:
	if _paint == null: _paint = ShaderMaterial.new(); _paint.shader = load("res://shaders/land_ice.gdshader"); _paint.set_shader_parameter("ice_tex", load("res://assets/textures/liquid/ice.png"))
	return _paint


## How frozen the water is there, 0..1. An order's "frozen" says so outright.
static func cold(land) -> float: return land.order.get("frozen", smoothstep(0.45, 1.0, maxf(land.place.get("cold", 0.0), land.place.get("snow", 0.0) * 0.9)))


## A drip of ice from [top], [long] metres down: fat and thin by turns, a point at the end unless it's reached the ground. [fore]: how far out in front of
## the others it is, 0..1. [solid]: how thick to draw it, if it's got more ice behind it than its own.
static func _drip(st: SurfaceTool, top: Vector3, long: float, thick: float, r: RandomNumberGenerator, stands := false, lean := Vector3.ZERO, fore := 0.8, solid := -1.0) -> void:
	const SIDES := 6; var rings := clampi(int(long / 0.7) + 2, 3, 9); var dice := r.randf(); var spin := r.randf() * TAU; var first := []; var at := Vector3.ZERO
	for j in rings + 1:
		var t := float(j) / rings; var wide := thick * ((1.0 - t * 0.35) if stands else pow(1.0 - t, 0.75)) * (1.0 + 0.32 * sin(t * 9.0 + spin) + r.randf_range(-0.12, 0.12)) + (thick * 0.9 * smoothstep(0.7, 1.0, t) if stands else 0.0); at = top + Vector3.DOWN * long * t + lean * t * t * long; var ring := []
		for i in SIDES: var a := spin + TAU * i / SIDES; var out := Vector3(cos(a), 0, sin(a)); ring.append([at + out * wide, (out + Vector3.DOWN * (0.0 if stands else 0.18)).normalized()])
		if j > 0:
			for i in SIDES:
				var k := (i + 1) % SIDES
				for q in [[first[i], t - 1.0 / rings], [first[k], t - 1.0 / rings], [ring[i], t], [first[k], t - 1.0 / rings], [ring[k], t], [ring[i], t]]: st.set_color(Color(dice, 1.0 - q[1], solid if solid >= 0.0 else clampf(thick * 2.2, 0.0, 1.0), fore)); st.set_normal(q[0][1]); st.add_vertex(q[0][0])
		first = ring


## A row of them, hung from y = 0 along x, about a metre and a half of it.
static func icicles(seed_: int) -> ArrayMesh:
	var r := R._dice(seed_ + 3300); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var longest := r.randf_range(-0.4, 0.4)
	for i in 11: var x := (i - 5) * 0.15 + r.randf_range(-0.05, 0.05); _drip(st, Vector3(x, 0.06, r.randf_range(-0.05, 0.08)), (0.25 + 1.15 * exp(-pow((x - longest) * 1.9, 2.0))) * r.randf_range(0.5, 1.15), r.randf_range(0.035, 0.085), r)
	st.index(); return st.commit()


## One fall: {"at", "to", "wide", "way"} (features/water.gd). It freezes from the sides in: one skin of ice, creeping over the edge and down, in lobes and
## flutes, swelling out over ledges on the way with a fringe of icicles under each of them, and spreading where it lands.
static func fall(land, f: Dictionary, much: float) -> MeshInstance3D:
	var r := R._dice(int(f.at.x * 13.0 + f.at.z * 7.0) + land.seed_); var tall: float = f.at.y - f.to; var way := Vector3(f.way.x, 0, f.way.y); var side := way.cross(Vector3.UP); var half: float = f.wide * 0.5 + 0.9; var open := half * clampf(1.05 - much * 0.85, 0.0, 1.0); var n := FastNoiseLite.new(); n.seed = r.randi() % 9999; n.frequency = 0.5; n.fractal_octaves = 2
	const OVER := 5; var across := maxi(8, int(half * 2.0 / 0.17)); var down := clampi(int(tall / 0.24), 6, 60); var step := clampf(tall * 0.3, 0.9, 2.6); var dice := r.randf(); var v := PackedVector3Array(); var nn := PackedVector3Array(); var c := PackedColorArray(); var idx := PackedInt32Array(); var fringe := []
	for i in across + 1:
		var x := (float(i) / across * 2.0 - 1.0) * half; var rim := smoothstep(0.0, 0.9, half - absf(x)); var shut := smoothstep(open - 0.7, open + 0.7, absf(x) + 0.7 * n.get_noise_1d(x * 1.4)); var jag := n.get_noise_1d(x * 5.0 + 30.0)
		var stands: float = smoothstep(0.45, 0.75, shut + 0.25 * n.get_noise_1d(x * 0.9 + 80.0)) * smoothstep(0.35, 0.75, rim + 0.25 * jag); var long: float = minf(lerpf(tall * (0.10 + 0.34 * shut) * (1.0 + 1.1 * jag) + 0.25, tall + 0.35, stands), tall + 0.35); var was := 0.0
		for j in down + OVER + 1:
			var y := long * (j - OVER) / down; var p: Vector3; var fore := 0.6
			if j < OVER:                                                       # over the top
				var u := float(j) / OVER; p = side * x + way * lerpf(-0.9 - 0.3 * n.get_noise_1d(x + 9.0), 0.34, u) + Vector3.UP * (lerpf(-0.12, 0.16 + 0.42 * n.get_noise_1d(x * 1.7), smoothstep(0.0, 0.8, u)) * rim - 0.2 * (1.0 - rim)); was = 0.0
			else:
				var lobe := 1.0 - absf(n.get_noise_2d(x * 0.95 + 0.25 * sin(y * 0.8), y * 0.16)) * 2.4; var flute := 1.0 - absf(n.get_noise_2d(x * 3.1 + 50.0, y * 0.22)) * 2.4; var at := (y + 1.1 * n.get_noise_1d(x * 0.8 + 200.0)) / step + dice; var saw := at - floorf(at); var hangs := pow(saw, 1.6) * (1.0 - smoothstep(0.90, 1.0, saw)); var tip := 1.0 - smoothstep(long - 0.55, long, y) * (1.0 - stands)
				var out := 0.34 + (0.42 * lobe + 0.20 * flute + 0.50 * hangs * step * 0.5) * smoothstep(0.0, 0.8, y); out += stands * (0.7 + 0.4 * flute) * pow(smoothstep(tall - 1.5, tall + 0.2, y), 1.6); out = lerpf(-0.45, out, rim * (0.35 + 0.65 * tip)); p = side * x + way * out + Vector3.UP * ((0.16 + 0.42 * n.get_noise_1d(x * 1.7)) * exp(-y * 3.0) - y - 0.02); fore = clampf(0.30 + 0.42 * lobe + 0.24 * flute - 0.45 * smoothstep(0.92, 1.0, saw), 0.0, 1.0)
				if was > 0.0 and saw < was - 0.5 and r.randf() < 0.75 and rim > 0.4 and tip > 0.5: if y > 0.5: fringe.append([p + way * 0.18 * step * 0.5, r.randf_range(0.25, 0.95) * minf(step * 0.5, 1.1)])
				was = saw
			v.append(p); nn.append(Vector3.ZERO); c.append(Color(dice, 1.0 - clampf(y / tall, 0.0, 1.0), 0.95, fore))
		if stands < 0.4 and rim > 0.3 and long > 0.7: fringe.append([v[v.size() - 4], r.randf_range(0.3, 1.0) * clampf(tall * 0.2, 0.3, 1.3)])
	var many := down + OVER + 1
	for i in across: for j in many - 1: var k := i * many + j; idx.append_array([k, k + many, k + 1, k + many, k + many + 1, k + 1])
	var toward := 0.0
	for t in range(0, idx.size(), 3): var o := v[idx[t]]; var q := (v[idx[t + 2]] - o).cross(v[idx[t + 1]] - o); toward += q.dot(way); for e in 3: nn[idx[t + e]] += q
	if toward < 0.0: idx.reverse(); for i in nn.size(): nn[i] = -nn[i]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in idx: st.set_color(c[k]); st.set_normal(nn[k].normalized() if nn[k].length_squared() > 1e-12 else way); st.add_vertex(v[k])
	for q in fringe: _drip(st, q[0] + Vector3.UP * 0.16, q[1], r.randf_range(0.035, 0.085), r, false, Vector3.ZERO, 1.0, 0.9)
	st.index(); var m := MeshInstance3D.new(); m.name = "FrozenFall"; m.mesh = st.commit(); m.material_override = paint(); m.position = f.at; m.visibility_range_end = 260.0; return m
