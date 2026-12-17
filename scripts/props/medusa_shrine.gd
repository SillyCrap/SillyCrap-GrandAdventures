extends Node3D
class_name MedusaShrine
## The old shrine: up in the hills above the east side of town, a little temple and hut on a rock with a
## waterfall and a bridge, on the way up the ridge to Cloud Dock. (Medusa used to keep shop here; she has her
## own hollow now, off the Jade Valley pass: medusa_hollow.gd.)

const SPOT := Vector2(52.0, 4.0)     # where it stands (x, z)
const SIZE := 20.0                  # the model's 1 m tall; this is how big it really is
const AREA := Rect2(36.0, -12.0, 32.0, 32.0)   # (no trees here)

var mesh_faces := PackedVector3Array()   # (world space, for finding the floor)
var courtyard := Vector3.ZERO       # where Medusa keeps shop: before the temple doors


func build(terrain: Terrain, town := Vector3.ZERO) -> MedusaShrine:
	name = "MedusaShrine"
	var at := Vector3(SPOT.x, terrain.ground_y(SPOT.x, SPOT.y) - 1.5, SPOT.y)
	position = at
	var to := town - at
	rotation.y = atan2(to.x, to.z)                                       # (its front looks down at the town)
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
	courtyard = floor_at(Vector3(0.3, 0, 0.18) * SIZE)                   # (before the temple, on the right)
	return self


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
