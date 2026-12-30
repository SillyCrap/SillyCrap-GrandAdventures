extends RefCounted
class_name Paths
## The worn paths, painted into the land: where feet have packed the snow down to earth and pebbles. The
## terrain's mesh carries how "worn" each spot is (its vertex colour's red) and its shader draws the path with
## ragged edges. Big trails are plain to see; Medusa's is only faintly trodden (you have to look).

## One index for the fixed trail polylines. The envelope includes the entire
## blend into the high slopes, so grading, planting and path paint can share it.
## Preserve segment order at bends where two projections are equally close.
const CELL := 24.0
const OLD_HOLLOW := preload("res://scripts/world/old_hollow.gd")
const EMPTY: Array = []
static var _upper := {}
static var _valley := {}
static var _hollow := {}


static func _cell(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.y / CELL))


static func _index(points: Array, reach: float, xy: bool) -> Dictionary:
	var cells := {}
	for i in points.size() - 1:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var start := Vector2(a.x, a.y if xy else a.z)
		var end := Vector2(b.x, b.y if xy else b.z)
		var lo := _cell(start.min(end) - Vector2.ONE * reach)
		var hi := _cell(start.max(end) + Vector2.ONE * reach)
		for z in range(lo.y, hi.y + 1):
			for x in range(lo.x, hi.x + 1):
				var key := Vector2i(x, z)
				if not cells.has(key):
					cells[key] = []
				cells[key].append(i)
	return cells


static func upper_segments(p: Vector2) -> Array:
	if _upper.is_empty():
		_upper = _index(HighMountain.TRAIL, HighMountain.TRAIL_W * 3.2, true)
	return _upper.get(_cell(p), EMPTY)


## How worn the ground is at (x, z): 1 on a trail's middle, fading out past its edge. 0 off every path.
static func weight(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var key := _cell(p)
	if _valley.is_empty():
		_valley = _index(Valley.public_trail(), Valley.TRAIL_W * 0.7 + 2.0, true)
		_hollow = _index(OLD_HOLLOW.PATH, OLD_HOLLOW.PATH_W * 0.7 + 2.0, false)
	var w := 0.0
	var near := upper_segments(p)
	if not near.is_empty():
		w = _along(p, HighMountain.TRAIL, near, HighMountain.TRAIL_W * 0.75, 1.0, true)
	if _valley.has(key):
		w = maxf(w, _along(p, Valley.public_trail(), _valley[key], Valley.TRAIL_W * 0.7, 1.0, true))
	if _hollow.has(key):
		w = maxf(w, _along(p, OLD_HOLLOW.PATH, _hollow[key], OLD_HOLLOW.PATH_W * 0.7, 0.45, false))
	var hidden := MedusaShrine.trail_at(p).x
	return maxf(w, 0.47 * (1.0 - smoothstep(0.62, 2.0, hidden)))


static func _along(p: Vector2, pts: Array, indices: Array, half: float, strength: float, xy: bool) -> float:
	var best := INF
	for i: int in indices:
		var pa: Vector3 = pts[i]
		var pb: Vector3 = pts[i + 1]
		var a := Vector2(pa.x, pa.y if xy else pa.z)
		var b := Vector2(pb.x, pb.y if xy else pb.z)
		var t := clampf((p - a).dot(b - a) / maxf((b - a).length_squared(), 0.0001), 0.0, 1.0)
		best = minf(best, p.distance_to(a.lerp(b, t)))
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
