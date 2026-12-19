extends RefCounted
class_name Paths
## The worn paths, painted into the land: where feet have packed the snow down to earth and pebbles. The
## terrain's mesh carries how "worn" each spot is (its vertex colour's red) and its shader draws the path with
## ragged edges. Big trails are plain to see; Medusa's is only faintly trodden (you have to look).

## How worn the ground is at (x, z): 1 on a trail's middle, fading out past its edge. 0 off every path.
static func weight(x: float, z: float) -> float:
	var w := _along(x, z, Valley.TRAIL, Valley.TRAIL_W * 0.7, 1.0, true)
	w = maxf(w, _along(x, z, HighMountain.TRAIL, HighMountain.TRAIL_W * 0.75, 1.0, true))
	w = maxf(w, _along(x, z, MedusaHollow.PATH, MedusaHollow.PATH_W * 0.7, 0.45, false))
	var hidden := MedusaShrine.trail_at(Vector2(x, z)).x
	if hidden < 2.8:
		# Keep the turnoff discreet. The worn middle emerges gradually as the path
		# climbs; sheltered bends catch a little more snow than exposed stretches.
		var climb := smoothstep(67.5, 86.0, x)
		var edge := 2.36 + 0.31 * sin(x * 0.61 + z * 0.37)
		var wear := lerpf(0.42, 0.88, climb) * (0.86 + 0.14 * sin(x * 0.47 - z * 0.19))
		w = maxf(w, wear * (1.0 - smoothstep(0.48, edge, hidden)))
	return w


## Near a polyline of points ([pts]: (x, z, height), or (x, height, z) when not [xz_in_xy]).
static func _along(x: float, z: float, pts: Array, half: float, strength: float, xz_in_xy: bool) -> float:
	var p := Vector2(x, z)
	var best := INF
	for i in pts.size() - 1:
		var pa: Vector3 = pts[i]; var pb: Vector3 = pts[i + 1]
		var a := Vector2(pa.x, pa.y) if xz_in_xy else Vector2(pa.x, pa.z)
		var b := Vector2(pb.x, pb.y) if xz_in_xy else Vector2(pb.x, pb.z)
		var lo := Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2.ONE * (half + 2.0)
		var hi := Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2.ONE * (half + 2.0)
		if p.x < lo.x or p.y < lo.y or p.x > hi.x or p.y > hi.y:
			continue
		var t := clampf((p - a).dot(b - a) / maxf((b - a).length_squared(), 0.0001), 0.0, 1.0)
		best = minf(best, p.distance_to(a.lerp(b, t)))
	if best == INF:
		return 0.0
	return strength * (1.0 - smoothstep(half, half + 1.6, best))


## A cairn: a little stack of flat stones (with a prayer flag on top), marking the way.
static func cairn(parent: Node3D, at: Vector3, seed_: int) -> Node3D:
	var rng := RandomNumberGenerator.new(); rng.seed = seed_ * 77 + 5
	var root := Node3D.new(); root.name = "Cairn"; root.position = at
	var stone := Mats.stone()
	var y := 0.0
	var r := 0.55
	for k in 5:
		var m := MeshInstance3D.new(); var sm := SphereMesh.new()
		sm.radius = r; sm.height = r * 0.9; sm.radial_segments = 8; sm.rings = 4; sm.material = stone
		m.mesh = sm
		m.position = Vector3(rng.randf_range(-0.06, 0.06), y + r * 0.4, rng.randf_range(-0.06, 0.06))
		m.rotation = Vector3(rng.randf_range(-0.12, 0.12), rng.randf() * TAU, rng.randf_range(-0.12, 0.12))
		root.add_child(m)
		y += r * 0.75
		r *= 0.78
	var flag := MeshInstance3D.new(); var fm := BoxMesh.new(); fm.size = Vector3(0.36, 0.22, 0.02)
	var fmat := StandardMaterial3D.new(); fmat.albedo_color = [Color(0.85, 0.2, 0.15), Color(0.2, 0.5, 0.85), Color(0.95, 0.8, 0.2)][seed_ % 3]
	fm.material = fmat; flag.mesh = fm
	flag.position = Vector3(0.2, y + 0.45, 0)
	root.add_child(flag)
	var stick := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.02; cm.bottom_radius = 0.02; cm.height = 0.7
	cm.material = Mats.dark_wood(); stick.mesh = cm; stick.position = Vector3(0, y + 0.3, 0)
	root.add_child(stick)
	parent.add_child(root)
	return root


## How scorched the land is at (x, z): black ash round Mount Gloom, fading out into the snow.
static func scorch(x: float, z: float) -> float:
	var pd: Array = HighMountain.PADS["gloom"]
	var d := Vector2(x - pd[0], z - pd[1]).length()
	return 1.0 - smoothstep(pd[3] * 0.9, pd[3] * 2.4, d)


## How lush the ground is at (x, z): the honey bog's moss and grass, warm from the honey, fading into the snow.
static func lush(x: float, z: float) -> float:
	var r: Rect2 = Valley.BOG.grow(-2.0)
	var dx := maxf(maxf(r.position.x - x, x - r.end.x), 0.0); var dz := maxf(maxf(r.position.y - z, z - r.end.y), 0.0)
	return 1.0 - smoothstep(0.0, 14.0, Vector2(dx, dz).length())


## Heat rises around fracture-fed springs on the west side. These are local
## terrain/air masks rather than a weather change for the whole level.
static func thermal(at: Vector3) -> float:
	if at.x > -83.0 or at.z > -12.0 or at.z < -160.0 or at.y < -35.5 or at.y > -5.0:
		return 0.0
	var p := Vector2(at.x, at.z)
	var upper := 0.41 * _heat_lobe(p, Vector2(-108.0, -40.5), Vector2(27.0, 19.0))
	var pass_ := 0.70 * _heat_lobe(p, Vector2(-133.0, -39.0), Vector2(26.0, 17.0))
	var lower := 1.05 * _heat_lobe(p, Vector2(-158.0, -56.0), Vector2(28.0, 35.0))
	var basin := _heat_lobe(p, Vector2(-181.0, -94.0), Vector2(48.0, 56.0))
	var flank := 0.47 * _heat_lobe(p, Vector2(-151.0, -115.0), Vector2(24.0, 26.0))
	var heats := 1.0 - (1.0-upper) * (1.0-pass_) * (1.0-minf(1.0,lower)) * (1.0-basin) * (1.0-flank)
	var height := smoothstep(-35.5,-33.5,at.y) * (1.0-smoothstep(-22.0,-7.0,at.y))
	return heats * height


static func _heat_lobe(p: Vector2, origin: Vector2, span: Vector2) -> float:
	var q := ((p-origin)/span).length()
	return 1.0 - smoothstep(0.12,1.10,q)
