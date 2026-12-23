extends RefCounted
class_name Kit
## The building kit: pieces cut out of the asset packs (bridges, stairs, rock clusters, fences, walls,
## gates...; tools/blender/split_kit.py), in assets/models/kit/<name>.glb. Each sits on its base, centred.

static var _scenes := {}
const WAGON_ULTRA_NORMAL := "res://assets/textures/quality/honey_wagon_timber_normal.png"


## A kit piece, its longest side [size] metres (keeping its proportions), at [at] turned [yaw].
## [solid]: "" no collision, "box" its bounding box, "mesh" its own shape (walk on it, over it, through it).
## [squash] flattens it (heights only); [mat] dresses it in one of the game's own materials (so it matches).
static func place(parent: Node, name: String, at: Vector3, yaw := 0.0, size := 2.0, solid := "", squash := 1.0, mat: Material = null) -> Node3D:
	if solid == "" and mat == null and load("res://scripts/terrain.gd").GROVES.has(name):      # (the pines are grown now: scripts/land/plants.gd)
		var grown: Mesh = load("res://scripts/terrain.gd").kit_mesh(name)[0]; var box := grown.get_aabb(); var by := size / maxf(maxf(box.size.x, box.size.z), 0.001)
		var clump := Node3D.new(); clump.name = "Kit_" + name; var trees := MeshInstance3D.new(); trees.mesh = grown; trees.scale = Vector3(by, by * squash, by); clump.add_child(trees)
		parent.add_child(clump); clump.position = at; clump.rotation.y = yaw
		return clump
	var path := "res://assets/models/kit/%s.glb" % name
	if not ResourceLoader.exists(path):
		return null
	if not _scenes.has(name):
		_scenes[name] = load(path)
	var root := StaticBody3D.new() if solid != "" else Node3D.new()
	root.name = "Kit_" + name
	var m: Node3D = (_scenes[name] as PackedScene).instantiate()
	root.add_child(m)
	var aabb := _bounds(m)
	var longest := maxf(aabb.size.x, aabb.size.z)
	var s := size / maxf(longest, 0.001)
	m.scale = Vector3(s, s * squash, s)
	Anime.toonify(m, 0.008 / maxf(s, 0.01) * 1.5)
	for mi in m.find_children("*", "MeshInstance3D", true, false):       # (both sides: thin cloth from inside showed through)
		var mm := mi as MeshInstance3D
		if mm.mesh:
			for i in mm.mesh.get_surface_count():
				var sm := mm.get_active_material(i)
				if sm is BaseMaterial3D:
					(sm as BaseMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
				if name == "honey_wagon" and mat == null and sm is StandardMaterial3D:
					var original := sm as StandardMaterial3D
					if original.normal_enabled or original.normal_texture != null:
						continue
					var finish := original.duplicate() as StandardMaterial3D
					GameGraphics.register_texture_detail(finish, &"normal_texture", null,
						PackedStringArray(["", WAGON_ULTRA_NORMAL]), SaveGame.get_setting("texture_detail"), &"normal_enabled")
					mm.set_surface_override_material(i, finish)
	if mat:
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = mat
	if solid == "box":
		var cs := CollisionShape3D.new(); var bs := BoxShape3D.new()
		bs.size = aabb.size * Vector3(s, s * squash, s)
		cs.shape = bs; cs.position = aabb.get_center() * Vector3(s, s * squash, s)
		root.add_child(cs)
	elif solid == "mesh":
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			var cs2 := CollisionShape3D.new()
			cs2.shape = (mi as MeshInstance3D).mesh.create_trimesh_shape()
			cs2.transform = _xf_to(mi, root)
			root.add_child(cs2)
	parent.add_child(root)
	root.position = at                                                  # (parents sit at the origin)
	root.rotation.y = yaw
	return root


static func _bounds(n: Node) -> AABB:
	var out := AABB(); var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = _xf_to(mi, n) * (mi as MeshInstance3D).mesh.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out


static func _xf_to(n: Node, root: Node) -> Transform3D:
	var xf := Transform3D()
	var c := n
	while c != null and c != root:
		if c is Node3D:
			xf = (c as Node3D).transform * xf
		c = c.get_parent()
	return xf
