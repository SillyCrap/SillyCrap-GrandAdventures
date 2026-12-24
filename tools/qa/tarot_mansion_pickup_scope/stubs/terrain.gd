extends RefCounted
class_name Terrain
# Exact relevant native kit loading excerpt. Grown forest kit is outside the test.
static var _kit_meshes := {}
const GROVES := {}
static func _grown(_name: String) -> Array: return []
static func kit_mesh(name: String) -> Array:
	if not _kit_meshes.has(name) and GROVES.has(name): _kit_meshes[name] = _grown(name)
	if not _kit_meshes.has(name):
		_kit_meshes[name] = []
		var path := "res://assets/models/kit/%s.glb" % name
		if ResourceLoader.exists(path):
			var n: Node = (load(path) as PackedScene).instantiate()
			for mi in n.find_children("*", "MeshInstance3D", true, false):
				var m: Mesh = (mi as MeshInstance3D).mesh
				var h := m.get_aabb().size.y
				if h > 0.001:
					_kit_meshes[name] = [m, 1.0 / h]
					break
			n.free()
	return _kit_meshes[name]


