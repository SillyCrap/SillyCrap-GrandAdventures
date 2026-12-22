extends RefCounted
## What the cold makes of water: falls frozen into curtains with the stream still running down the middle, and icicles.

const R := preload("res://scripts/land/rocks.gd")
static var _paint: ShaderMaterial


static func paint() -> ShaderMaterial:
	if _paint == null: _paint = ShaderMaterial.new(); _paint.shader = load("res://shaders/land_ice.gdshader"); _paint.set_shader_parameter("ice_tex", load("res://assets/textures/liquid/ice.png"))
	return _paint


## How frozen the water is there, 0..1. An order's "frozen" says so outright.
static func cold(land) -> float: return land.order.get("frozen", smoothstep(0.45, 1.0, maxf(land.place.get("cold", 0.0), land.place.get("snow", 0.0) * 0.9)))


## A drip of ice from [top], [long] metres down: fat and thin by turns, a point at the end unless it's reached the ground.
static func _drip(st: SurfaceTool, top: Vector3, long: float, thick: float, r: RandomNumberGenerator, stands := false, lean := Vector3.ZERO) -> void:
	const SIDES := 6; var rings := clampi(int(long / 0.7) + 2, 3, 9); var dice := r.randf(); var spin := r.randf() * TAU; var first := []; var at := Vector3.ZERO
	for j in rings + 1:
		var t := float(j) / rings; var wide := thick * ((1.0 - t * 0.35) if stands else pow(1.0 - t, 0.75)) * (1.0 + 0.32 * sin(t * 9.0 + spin) + r.randf_range(-0.12, 0.12)) + (thick * 0.9 * smoothstep(0.7, 1.0, t) if stands else 0.0); at = top + Vector3.DOWN * long * t + lean * t * t * long; var ring := []
		for i in SIDES: var a := spin + TAU * i / SIDES; var out := Vector3(cos(a), 0, sin(a)); ring.append([at + out * wide, (out + Vector3.DOWN * (0.0 if stands else 0.18)).normalized()])
		if j > 0:
			for i in SIDES:
				var k := (i + 1) % SIDES
				for q in [[first[i], t - 1.0 / rings], [first[k], t - 1.0 / rings], [ring[i], t], [first[k], t - 1.0 / rings], [ring[k], t], [ring[i], t]]: st.set_color(Color(dice, 1.0 - q[1], clampf(thick * 2.2, 0.0, 1.0))); st.set_normal(q[0][1]); st.add_vertex(q[0][0])
		first = ring


## A row of them, hung from y = 0 along x, about a metre and a half of it.
static func icicles(seed_: int) -> ArrayMesh:
	var r := R._dice(seed_ + 3300); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var longest := r.randf_range(-0.4, 0.4)
	for i in 11: var x := (i - 5) * 0.15 + r.randf_range(-0.05, 0.05); _drip(st, Vector3(x, 0.06, r.randf_range(-0.05, 0.08)), (0.25 + 1.15 * exp(-pow((x - longest) * 1.9, 2.0))) * r.randf_range(0.5, 1.15), r.randf_range(0.035, 0.085), r)
	st.index(); return st.commit()


## One fall: {"at", "to", "wide", "way"} (features/water.gd). It freezes from the sides in.
static func fall(land, f: Dictionary, much: float) -> MeshInstance3D:
	var r := R._dice(int(f.at.x * 13.0 + f.at.z * 7.0) + land.seed_); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var tall: float = f.at.y - f.to; var way := Vector3(f.way.x, 0, f.way.y); var side := way.cross(Vector3.UP); var half: float = f.wide * 0.5 + 0.7; var open := half * clampf(1.05 - much * 0.85, 0.0, 1.0); var gap := clampf(tall * 0.07, 0.34, 0.8); var n := int(half * 2.0 / gap)
	for i in n + 1:
		var x := -half + i * gap + r.randf_range(-0.1, 0.1); var shut := smoothstep(open - 0.6, open + 0.9, absf(x) + r.randf_range(-0.4, 0.4)); var root: Vector3 = f.at + side * x + way * 0.7
		if absf(x) > f.wide * 0.5 + (0.2 if land.g.height(root.x, root.z) < f.at.y - 0.1 else 0.4): continue                 # (nothing there to hang from)
		for k in 2:
			var thick := gap * r.randf_range(0.42, 0.72) * (1.0 if k == 0 else 0.6); var out := 0.55 + (0.35 if k == 0 else 0.75) * r.randf_range(0.7, 1.3); var stands: bool = shut > 0.55 and k == 0; var long := tall * (1.04 if stands else r.randf_range(0.15, 0.55) * maxf(shut, 0.35)); _drip(st, side * x + way * out + Vector3.UP * 0.10, long, thick, r, stands, way * 0.03)
	st.index(); var m := MeshInstance3D.new(); m.name = "FrozenFall"; m.mesh = st.commit(); m.material_override = paint(); m.position = f.at; m.visibility_range_end = 260.0; return m
