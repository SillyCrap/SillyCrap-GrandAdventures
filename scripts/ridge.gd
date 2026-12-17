extends Terraces
class_name Ridge
## From the terrace bridge, up the east ridge towards the summit side: a switchback of stone ledges and
## stairs climbing to the next peak, Cloud Dock: a windy plateau with a watchtower and a
## timber cargo dock hanging out over the drop (a crane, crates, the porters who work it).

# the ledges up the ridge: [x0, z0, x1, z1, top] (then the peak itself, last)
const LEDGES := [[51.0, -19.0, 58.0, -12.5, 17.5], [55.0, -27.0, 62.0, -20.0, 20.5], [49.0, -34.0, 56.0, -27.5, 23.5],
	[55.0, -41.5, 62.0, -34.5, 26.5], [49.0, -48.5, 56.0, -41.5, 29.5]]
const PEAK := [44.0, -70.0, 66.0, -48.5, 32.0]
const BRIDGE_CLEAR := Rect2(36.0, -12.0, 32.0, 32.0) # preserve the existing clear bridge approach
const FIRST_STAIR := Vector3(54.0, 16.2, -8.5)
const LEDGE_FALL := [62.0, -24.0, 1, 1.8]     # a thin fall off one ledge, for the look of it

var tower: Node3D
var dock: Node3D
var crane: Node3D
var ferry: DolphinFerry


static func lay_ridge(level) -> void:
	for t in LEDGES:
		level.ground(Vector3(t[0], t[4], t[1]), Vector3(t[2], t[4], t[3]))
	level.ground(Vector3(PEAK[0], PEAK[4], PEAK[1]), Vector3(PEAK[2], PEAK[4], PEAK[3]))


## The open bridge landing and the path behind it, fitted into the heightfield under the deck.
static func shape_landing(x: float, z: float, h: float) -> float:
	if x < 46.5 or x > 62.5 or z < -14.0 or z > 11.0:
		return h
	var center := lerpf(FIRST_STAIR.x, BRIDGE_LANDING.x, smoothstep(FIRST_STAIR.z, BRIDGE_LANDING.z, z))
	var width := 1.0 - smoothstep(3.25, 6.3, absf(x - center))
	var near_end := 1.0 - smoothstep(7.55, 10.7, z)
	var far_end := smoothstep(-14.0, -12.5, z)
	var grade := lerpf(17.35, FIRST_STAIR.y - 0.03, clampf((z + 13.3) / 4.8, 0.0, 1.0))
	# Keep the last suspended deck spans above the shore until they meet the trail.
	grade -= clampf((z - 6.05) * 0.36, 0.0, 1.45)
	return lerpf(h, grade, width * near_end * far_end)


func build(level) -> Terraces:
	name = "Ridge"
	# The old shrine landing is a normal trail now; the stairs no longer depend on a model's collider.
	_stairs(FIRST_STAIR, Vector3(54.5, LEDGES[0][4], LEDGES[0][3] - 0.8), 2.4)
	for i in LEDGES.size() - 1:
		var a: Array = LEDGES[i]; var b: Array = LEDGES[i + 1]
		var ax := clampf((b[0] + b[2]) * 0.5, a[0] + 1.6, a[2] - 1.6)
		var bx := clampf((a[0] + a[2]) * 0.5, b[0] + 1.6, b[2] - 1.6)
		_stairs(Vector3(ax, a[4], a[1] + 0.9), Vector3(bx, b[4], b[3] - 0.8), 2.2)
	var last: Array = LEDGES[-1]
	_stairs(Vector3(52.5, last[4], last[1] + 0.9), Vector3(52.5, PEAK[4], PEAK[3] - 0.8), 2.6)
	_fall(Vector3(LEDGE_FALL[0], LEDGES[LEDGE_FALL[2]][4], LEDGE_FALL[1]), LEDGES[0][4] - 3.0, LEDGE_FALL[3])
	for t in LEDGES:                                                       # a lantern on each ledge
		_lantern(Vector3(t[0] + 0.8, t[4], (t[1] + t[3]) * 0.5))
	_peak()
	var y: float = PEAK[4]                                               # the dolphin ferry, off the dock's end
	ferry = DolphinFerry.new().build(null,                               # (main hands itself over once it's built)
		Vector3(58.0, y + 0.15, PEAK[1] - 9.0), Vector3(2.0, MountainLevel.SUMMIT.y + 17.0, -172.0),
		Vector3(58.0, y, PEAK[1] + 1.5), Vector3(4.0, MountainLevel.SUMMIT.y, -171.0))
	add_child(ferry)
	return self


func _lantern(p: Vector3) -> void:
	var post := MeshInstance3D.new(); var pm := BoxMesh.new(); pm.size = Vector3(0.16, 2.8, 0.16)
	pm.material = Mats.dark_wood(); post.mesh = pm; post.position = p + Vector3(0, 1.4, 0)
	add_child(post)
	var arm := MeshInstance3D.new(); var am := BoxMesh.new(); am.size = Vector3(0.7, 0.1, 0.1)
	am.material = Mats.dark_wood(); arm.mesh = am; arm.position = p + Vector3(0.3, 2.75, 0)
	add_child(arm)
	add_child(HangingLantern.new().build(p + Vector3(0.6, 2.7, 0), 0.4, false))


## Cloud Dock: the watchtower, the dock over the drop with its crane, cargo everywhere.
func _peak() -> void:
	var y: float = PEAK[4]
	var wood := Mats.wood(); var dark := Mats.dark_wood()
	tower = _watchtower(Vector3(48.0, y, -66.0))
	# the dock: a timber deck out over the ravine on the north edge, on long posts down into the rock
	dock = StaticBody3D.new(); dock.name = "CargoDock"
	dock.position = Vector3(58.0, y, PEAK[1])
	add_child(dock)
	_box(dock, Vector3(6.0, 0.25, 6.0), Vector3(0, -0.12, -3.0), wood, true)
	for px in [-2.7, 2.7]:
		for pz in [-0.6, -5.4]:
			_box(dock, Vector3(0.3, 14.0, 0.3), Vector3(px, -7.1, pz), dark, false)
			_box(dock, Vector3(0.14, 1.0, 0.14), Vector3(px, 0.5, pz), dark, false)
	for px in [-2.95, 2.95]:                                              # rails along the sides (the far end's open:
		_box(dock, Vector3(0.12, 0.12, 6.0), Vector3(px, 0.95, -3.0), dark, true)   # that's where the ferry waits)
	# the crane: a post, a long arm out over the drop, a rope, a net of cargo swinging
	crane = Node3D.new(); crane.name = "Crane"
	crane.position = Vector3(63.0, y, PEAK[1] + 1.0)
	add_child(crane)
	_box(crane, Vector3(0.35, 5.0, 0.35), Vector3(0, 2.5, 0), dark, false)
	var arm := _box(crane, Vector3(0.3, 0.3, 5.5), Vector3(0, 4.9, -2.2), dark, false)
	arm.rotation.x = -0.08
	var rope := MeshInstance3D.new(); var rm := CylinderMesh.new(); rm.top_radius = 0.03; rm.bottom_radius = 0.03; rm.height = 3.0
	var rmat := StandardMaterial3D.new(); rmat.albedo_color = Color(0.42, 0.31, 0.19); rm.material = rmat
	rope.mesh = rm; rope.position = Vector3(0, 3.8, -4.6); crane.add_child(rope)
	var net := MeshInstance3D.new(); var nm := SphereMesh.new(); nm.radius = 0.6; nm.height = 1.1
	var nmat := StandardMaterial3D.new(); nmat.albedo_color = Color(0.55, 0.42, 0.25); nm.material = nmat
	net.mesh = nm; net.position = Vector3(0, 2.1, -4.6); net.name = "Net"; crane.add_child(net)
	# cargo: crates and barrels about the plateau
	var rng := RandomNumberGenerator.new(); rng.seed = 12
	for k in 14:
		var p := Vector3(rng.randf_range(PEAK[0] + 3.0, PEAK[2] - 2.0), y, rng.randf_range(PEAK[1] + 3.0, PEAK[3] - 4.0))
		if p.distance_to(Vector3(48.0, y, -66.0)) < 4.0:
			continue
		if rng.randf() < 0.6:
			var s := rng.randf_range(0.7, 1.1)
			var c := StaticBody3D.new(); c.position = p + Vector3(0, s * 0.5, 0); c.rotation.y = rng.randf() * TAU
			_box(c, Vector3(s, s, s), Vector3.ZERO, wood, true)
			add_child(c)
		else:
			var b := StaticBody3D.new(); b.position = p + Vector3(0, 0.55, 0)
			var bm := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.42; cm.bottom_radius = 0.38; cm.height = 1.1
			cm.material = dark; bm.mesh = cm; b.add_child(bm)
			var cs := CollisionShape3D.new(); var sh := CylinderShape3D.new(); sh.radius = 0.42; sh.height = 1.1; cs.shape = sh; b.add_child(cs)
			add_child(b)
	for p in [Vector3(46.0, y, -50.5), Vector3(63.0, y, -51.0), Vector3(58.0, y, -68.0)]:
		_lantern(p)
	Kit.place(self, "rocks_a", Vector3(45.5, y, -55.0), 0.6, 3.0, "box")
	Kit.place(self, "pine_clump", Vector3(60.0, y, -67.5), 2.0, 3.0)
	var sign := Label3D.new(); sign.text = "CLOUD DOCK"; sign.font_size = 64; sign.pixel_size = 0.008
	sign.modulate = Color(1.0, 0.9, 0.65); sign.outline_size = 12; sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.position = Vector3(52.5, y + 3.2, -49.5)
	add_child(sign)


func _watchtower(at: Vector3) -> Node3D:
	var t := StaticBody3D.new(); t.name = "Watchtower"; t.position = at
	add_child(t)
	var dark := Mats.dark_wood(); var wood := Mats.wood()
	for px in [-1.4, 1.4]:
		for pz in [-1.4, 1.4]:
			_box(t, Vector3(0.28, 7.0, 0.28), Vector3(px, 3.5, pz), dark, true)
	_box(t, Vector3(3.6, 0.25, 3.6), Vector3(0, 6.0, 0), wood, true)          # the lookout floor
	for side in [[Vector3(3.6, 0.9, 0.12), Vector3(0, 6.55, 1.75)], [Vector3(3.6, 0.9, 0.12), Vector3(0, 6.55, -1.75)], [Vector3(0.12, 0.9, 3.6), Vector3(1.75, 6.55, 0)]]:
		_box(t, side[0], side[1], wood, true)
	var roof := Architecture.roof(3.2, 3.2, 1.2, 0.5, 0.35, Mats.roof("red"))
	roof.position = Vector3(0, 8.2, 0)
	t.add_child(roof)
	for k in 8:                                                           # a ladder up the open side
		_box(t, Vector3(0.9, 0.08, 0.08), Vector3(-1.75, 0.6 + k * 0.72, 0), dark, false)
	_lantern(at + Vector3(2.2, 0, 2.2))
	return t


func _box(parent: Node3D, size: Vector3, at: Vector3, mat: Material, solid: bool) -> MeshInstance3D:
	var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = size; bm.material = mat
	m.mesh = bm; m.position = at
	parent.add_child(m)
	if solid and parent is StaticBody3D:
		var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = size
		cs.shape = bs; cs.position = at
		parent.add_child(cs)
	return m


func _process(dt: float) -> void:
	if crane:                                                             # the cargo net swings in the wind
		var net := crane.get_node_or_null("Net")
		if net:
			var t := Time.get_ticks_msec() / 1000.0
			net.position.z = -4.6 + sin(t * 0.9) * 0.25
			net.position.x = sin(t * 1.3) * 0.2
