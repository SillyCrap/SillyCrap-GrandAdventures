extends Node3D
class_name MedusaShrine
## The abandoned temple sits on a secluded spur above the eastern ravine, reached by an unmarked path
## behind Cloud Dock. Medusa herself still lives in her separate hollow off the Jade Valley pass.

const ShrineArchitecture := preload("res://scripts/props/medusa_shrine_architecture.gd")

const SPOT := Vector2(104.0, -57.0)
const BASE_Y := 32.0
const SIZE := 20.0
const AREA := Rect2(90.4, -73.4, 27.2, 32.8)  # footprint of the quarter-turned temple rock
const TRAIL := [
	Vector3(64.8, 32.0, -50.5),
	Vector3(70.5, 32.6, -50.5),
	Vector3(75.5, 33.4, -53.0),
	Vector3(81.0, 34.2, -57.0),
	Vector3(87.0, 35.1, -57.5),
	Vector3(92.5, 35.8, -55.2),
	Vector3(95.0, 37.23, -54.1),
	Vector3(97.5, 37.36, -54.0),
	Vector3(100.0, 36.22, -54.0),
	Vector3(102.5, 36.17, -54.0),
]

var mesh_faces := PackedVector3Array()   # (world space, for finding the floor)
var courtyard := Vector3.ZERO       # where Medusa keeps shop: before the temple doors


func build() -> MedusaShrine:
	name = "MedusaShrine"
	var at := Vector3(SPOT.x, BASE_Y, SPOT.y)
	position = at
	rotation.y = -PI * 0.5                                               # the old front steps face the path from the west
	var path := "res://assets/models/props/medusa_shrine.glb"
	if not ResourceLoader.exists(path):
		courtyard = at + Vector3(0, 1.5, 0)
		return self
	var m: Node3D = (load(path) as PackedScene).instantiate()
	m.scale = Vector3.ONE * SIZE
	Anime.toonify(m, 0.008 / SIZE)                                       # (outlines as fine as everyone else's)
	add_child(m)
	var body := StaticBody3D.new()                                       # walk on it: its own shape
	add_child(body)
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var shape := (mi as MeshInstance3D).mesh.create_trimesh_shape()
		var cs := CollisionShape3D.new(); cs.shape = shape
		body.add_child(cs)
		cs.transform = _xf_to(mi, self)
		var faces := (mi as MeshInstance3D).mesh.get_faces()
		var xf := transform * _xf_to(mi, self)
		for f in faces:
			mesh_faces.append(xf * f)
		# Do not touch the original physics or floor query: replace only the visible triangles.
		(mi as MeshInstance3D).mesh = ShrineArchitecture.trim_old((mi as MeshInstance3D).mesh)
	var architecture := ShrineArchitecture.new().build()
	architecture.scale = Vector3.ONE * SIZE
	add_child(architecture)
	courtyard = floor_at(Vector3(0.3, 0, 0.18) * SIZE)                   # (before the temple, on the right)
	return self


## Sculpt the spur and winding approach into the same terrain that renders and collides everywhere else.
static func shape_land(x: float, z: float, h: float) -> float:
	if x < 59.0 or x > 133.0 or z < -94.0 or z > -35.0:
		return h
	var p := Vector2(x, z)
	# A bed for the entire sculpted rock, tapering into the surrounding mountain.
	var pad := ((p - SPOT) / Vector2(17.3, 20.0)).length()
	h = lerpf(h, BASE_Y + 0.06, 1.0 - smoothstep(0.94, 1.53, pad))
	# The cliff drops away behind the temple; the only walkable approach is on its west side.
	var rim := smoothstep(92.0, 101.0, x) * (1.0 - smoothstep(116.0, 132.0, x))
	var drop := smoothstep(73.0, 87.0, -z) * (1.0 - smoothstep(89.0, 94.0, -z))
	h = lerpf(h, minf(h, BASE_Y - 26.0), rim * drop)
	var trail := trail_at(p)
	# Blend the last couple of metres into the model's surveyed front courtyard strip.
	var end_fade := 1.0 - smoothstep(102.52, 105.5, x)
	return lerpf(h, trail.y, (1.0 - smoothstep(2.8, 6.0, trail.x)) * end_fade)


## [distance from the path, centreline height]. Leave nothing signposted; the worn snow gives it away.
static func trail_at(p: Vector2) -> Vector2:
	if p.x < 59.0 or p.x > 108.0 or p.y < -65.0 or p.y > -44.0:
		return Vector2(INF, BASE_Y)
	var best := INF
	var y := BASE_Y
	for i in TRAIL.size() - 1:
		var a: Vector3 = TRAIL[i]
		var b: Vector3 = TRAIL[i + 1]
		var aa := Vector2(a.x, a.z)
		var ab := Vector2(b.x, b.z) - aa
		var t := clampf((p - aa).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var d := p.distance_to(aa + ab * t)
		if d < best:
			best = d
			y = lerpf(a.y, b.y, t)
	return Vector2(best, y)


## A node's transform relative to [root] (before either is in the tree).
func _xf_to(n: Node, root: Node) -> Transform3D:
	var xf := Transform3D()
	var c := n
	while c != null and c != root:
		if c is Node3D:
			xf = (c as Node3D).transform * xf
		c = c.get_parent()
	return xf


## The top surface at a spot on the shrine ([local] x, z in its own turn), in the world.
func floor_at(local: Vector3) -> Vector3:
	var p := transform * Vector3(local.x, 0, local.z)
	var from := Vector3(p.x, position.y + SIZE * 2.0, p.z)
	var best := -INF
	for i in range(0, mesh_faces.size(), 3):
		var hit = Geometry3D.ray_intersects_triangle(from, Vector3.DOWN, mesh_faces[i], mesh_faces[i + 1], mesh_faces[i + 2])
		if hit != null and hit.y > best:
			best = hit.y
	return Vector3(p.x, best if best > -INF else position.y + 1.0, p.z)
