extends Node3D
class_name HoneyBog
## The honey bog, down in Jade Valley at the foot of the bee cave's cliff (docs/refs/honey_bog.jpg): honey
## seeping out of the mountain into golden pools, boardwalks on stilts with rope rails over them, little red
## houses and pavilions with lanterns, a pagoda, lily pads, reeds and bamboo. Frogs live here (folk.gd). Wade
## into the honey and it's sticky: you slow right down.

const POOLS := [Vector3(-172.0, -118.0, 9.0), Vector3(-184.0, -98.0, 7.0), Vector3(-166.0, -88.0, 9.0),
	Vector3(-180.0, -70.0, 8.0), Vector3(-163.0, -56.0, 7.0)]          # (x, z, radius)
const DEEP := 0.9                    # how far the pools sink below the valley floor
const SURFACE := 0.35                # the honey's surface, below the floor
const WALKS := [[Vector2(-172.0, -105.0), Vector2(-172.0, -129.0)], [Vector2(-154.0, -88.0), Vector2(-178.0, -88.0)],
	[Vector2(-184.0, -88.0), Vector2(-184.0, -108.0)], [Vector2(-169.0, -70.0), Vector2(-191.0, -70.0)],
	[Vector2(-163.0, -46.0), Vector2(-163.0, -66.0)]]
const WALK_W := 1.7
const HOUSES := [Vector3(-190.0, -84.0, 0.5), Vector3(-155.0, -121.0, -0.4), Vector3(-189.0, -54.0, 1.2), Vector3(-153.0, -70.0, -1.6)]
const PAGODA := Vector2(-187.0, -119.0)

var walks: Array = []                # the boardwalk bodies (tests)
var y := 0.0


## The land: each pool a bowl sunk into the valley floor.
static func shape(x: float, z: float, h: float) -> float:
	var vy: float = Valley.Y
	for p in POOLS:
		var d := Vector2(x, z).distance_to(Vector2(p.x, p.y))
		if d < p.z:
			h = minf(h, lerpf(vy - DEEP, vy, smoothstep(p.z * 0.5, p.z, d)))
	return h


## In the honey (wading): sticky.
static func sticky(at: Vector3) -> bool:
	var vy: float = Valley.Y
	if at.y > vy - 0.05 or at.y < vy - 3.0:
		return false
	for p in POOLS:
		if Vector2(at.x, at.z).distance_to(Vector2(p.x, p.y)) < p.z * 0.85:
			return true
	return false


func build(_level) -> HoneyBog:
	name = "HoneyBog"
	y = Valley.Y
	var goop := Valley.goop_material()
	for p in POOLS:
		var disc := MeshInstance3D.new(); var cm := CylinderMesh.new()
		cm.top_radius = p.z * 0.92; cm.bottom_radius = p.z * 0.92; cm.height = 0.1; cm.radial_segments = 40
		disc.mesh = cm; disc.material_override = goop
		disc.set_instance_shader_parameter("len", 0.0)
		disc.position = Vector3(p.x, y - SURFACE, p.y)
		add_child(disc)
	for w in WALKS:
		_boardwalk(w[0], w[1])
	_pavilion(Vector3(-166.0, y, -88.0), 0.0)
	_pavilion(Vector3(-180.0, y, -70.0), PI * 0.5)
	for h in HOUSES:
		var house := Architecture.house(4.2, 3.6, 1, "grey")
		house.position = Vector3(h.x, y - 0.1, h.y); house.rotation.y = h.z
		add_child(house)
	var pg := Architecture.pagoda(4.0, 3)
	pg.position = Vector3(PAGODA.x, y, PAGODA.y)
	add_child(pg)
	_lily_pads()
	_reeds()
	for i in 14:                                                       # bamboo round the edge, and a few cherry trees
		var k := i / 14.0
		var at := Vector3(-196.0 + (i % 2) * 1.5, y, -132.0 + k * 90.0)
		Kit.place(self, "bamboo", at, i * 1.3, 3.2 + (i % 3) * 0.8)
	for c in [Vector2(-158.0, -104.0), Vector2(-176.0, -48.0), Vector2(-152.0, -130.0)]:
		Kit.place(self, "cherry_tree", Vector3(c.x, y, c.y), c.x, 5.0)
	for s in [Vector2(-160.0, -96.0), Vector2(-176.0, -110.0), Vector2(-170.0, -62.0), Vector2(-186.0, -78.0)]:
		_stone_lantern(Vector3(s.x, y, s.y))
	var sign := Label3D.new(); sign.text = "THE HONEY BOG"; sign.font_size = 48; sign.pixel_size = 0.008
	sign.modulate = Color(1.0, 0.85, 0.4); sign.outline_size = 10
	sign.position = Vector3(-150.5, y + 2.8, -60.0); sign.rotation.y = PI * 0.5
	add_child(sign)
	return self


## A boardwalk on stilts from [a] to [b], with rope rails; it sits just above the floor so you step on.
func _boardwalk(a: Vector2, b: Vector2) -> void:
	var span := a.distance_to(b)
	var mid := (a + b) * 0.5
	var yaw := atan2(-(b - a).y, (b - a).x)
	var body := StaticBody3D.new()
	body.position = Vector3(mid.x, y, mid.y); body.rotation.y = yaw
	var deck := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(span, 0.12, WALK_W); bm.material = Mats.wood()
	deck.mesh = bm; deck.position.y = 0.1
	body.add_child(deck)
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(span, 0.3, WALK_W)
	cs.shape = bs; cs.position.y = 0.01
	body.add_child(cs)
	var dark := Mats.dark_wood()
	var n := int(span / 2.2)
	for i in n + 1:
		var x := -span * 0.5 + span * i / float(maxi(n, 1))
		for side in [-1.0, 1.0]:
			var post := MeshInstance3D.new(); var pm := CylinderMesh.new(); pm.top_radius = 0.07; pm.bottom_radius = 0.09
			pm.height = 1.9; pm.material = dark
			post.mesh = pm; post.position = Vector3(x, -0.2, side * (WALK_W * 0.5 + 0.05))
			body.add_child(post)
	var rope := StandardMaterial3D.new(); rope.albedo_color = Color(0.55, 0.45, 0.3); rope.roughness = 0.9
	for side in [-1.0, 1.0]:
		var r := MeshInstance3D.new(); var rm := CylinderMesh.new(); rm.top_radius = 0.025; rm.bottom_radius = 0.025
		rm.height = span; rm.material = rope
		r.mesh = rm; r.rotation.z = PI * 0.5; r.position = Vector3(0, 0.72, side * (WALK_W * 0.5 + 0.05))
		body.add_child(r)
	add_child(body)
	walks.append(body)
	for end in [a, b]:                                                   # a lantern at each end
		var side := Vector3(0, 0, WALK_W * 0.5 + 0.3).rotated(Vector3.UP, yaw)
		add_child(HangingLantern.new().build(Vector3(end.x, y + 1.9, end.y) + side, 0.35, false))


## A little pavilion on a platform in the middle of a pool (the boardwalk runs through it).
func _pavilion(at: Vector3, yaw: float) -> void:
	var deck := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(5.0, 0.14, 5.0); bm.material = Mats.wood()
	deck.mesh = bm; deck.position = at + Vector3(0, 0.1, 0); deck.rotation.y = yaw
	add_child(deck)
	var body := StaticBody3D.new(); body.position = at; body.rotation.y = yaw
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(5.0, 0.3, 5.0); cs.shape = bs; cs.position.y = 0.01
	body.add_child(cs)
	add_child(body)
	if Kit.place(self, "pavilion", at + Vector3(0, 0.16, 0), yaw, 4.8) == null:
		for px in [-2.1, 2.1]:
			for pz in [-2.1, 2.1]:
				var post := MeshInstance3D.new(); var pm := BoxMesh.new(); pm.size = Vector3(0.18, 2.6, 0.18); pm.material = Mats.lacquer()
				post.mesh = pm; post.position = at + Vector3(px, 1.4, pz).rotated(Vector3.UP, yaw)
				add_child(post)
		var roof := Architecture.roof(5.0, 5.0, 1.2)
		roof.position = at + Vector3(0, 2.7, 0); roof.rotation.y = yaw
		add_child(roof)
	for c in [Vector3(1.9, 2.3, 1.9), Vector3(-1.9, 2.3, -1.9)]:
		add_child(HangingLantern.new().build(at + c.rotated(Vector3.UP, yaw), 0.35, false))


func _stone_lantern(at: Vector3) -> void:
	var stone := Mats.stone()
	var parts := [[Vector3(0.5, 0.2, 0.5), 0.1], [Vector3(0.22, 0.6, 0.22), 0.5], [Vector3(0.45, 0.35, 0.45), 0.98], [Vector3(0.6, 0.12, 0.6), 1.21]]
	var root := StaticBody3D.new(); root.position = at
	for p in parts:
		var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = p[0]; bm.material = stone
		m.mesh = bm; m.position.y = p[1]
		root.add_child(m)
	var glow := MeshInstance3D.new(); var gm := BoxMesh.new(); gm.size = Vector3(0.3, 0.2, 0.46); gm.material = Mats.paper(2.2)
	glow.mesh = gm; glow.position.y = 0.98
	root.add_child(glow)
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(0.5, 1.3, 0.5); cs.shape = bs; cs.position.y = 0.65
	root.add_child(cs)
	add_child(root)


## Lily pads floating on the honey (one multimesh).
func _lily_pads() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 4417
	var pad := CylinderMesh.new(); pad.top_radius = 0.32; pad.bottom_radius = 0.32; pad.height = 0.03; pad.radial_segments = 10
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.32, 0.55, 0.25); m.roughness = 0.6
	pad.material = m
	var xs: Array = []
	for p in POOLS:
		for i in int(p.z * 2.2):
			var a := rng.randf() * TAU; var r: float = sqrt(rng.randf()) * p.z * 0.8
			var at := Vector3(p.x + cos(a) * r, y - SURFACE + 0.07, p.y + sin(a) * r)
			var s := rng.randf_range(0.7, 1.5)
			xs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, 1, s)), at))
	_multi(pad, xs, "LilyPads")


## Reeds (cattails) round the pools' edges.
func _reeds() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 2231
	var stalk := CylinderMesh.new(); stalk.top_radius = 0.02; stalk.bottom_radius = 0.035; stalk.height = 1.4; stalk.radial_segments = 4
	var sm := StandardMaterial3D.new(); sm.albedo_color = Color(0.42, 0.55, 0.25); stalk.material = sm
	var head := CapsuleMesh.new(); head.radius = 0.06; head.height = 0.34; head.radial_segments = 6; head.rings = 2
	var hm := StandardMaterial3D.new(); hm.albedo_color = Color(0.4, 0.24, 0.12); head.material = hm
	var stalks: Array = []; var heads: Array = []
	for p in POOLS:
		for i in int(p.z * 4.0):
			var a := rng.randf() * TAU; var r: float = p.z * rng.randf_range(0.78, 0.95)
			var base := Vector3(p.x + cos(a) * r, y - SURFACE, p.y + sin(a) * r)
			var tilt := Basis(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized(), rng.randf_range(0.0, 0.18))
			var s := rng.randf_range(0.7, 1.2)
			stalks.append(Transform3D(tilt.scaled(Vector3(1, s, 1)), base + tilt * Vector3(0, 0.7 * s, 0)))
			heads.append(Transform3D(tilt, base + tilt * Vector3(0, 1.3 * s, 0)))
	_multi(stalk, stalks, "Reeds")
	_multi(head, heads, "ReedHeads")


func _multi(mesh: Mesh, xs: Array, nm: String) -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.name = nm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
