extends RefCounted
class_name Terrain
static func kit_mesh(key:String)->Array:
	var packed=load("res://assets/models/kit/"+key+".glb")
	if packed==null:return []
	var n=packed.instantiate();var found=n.find_children("*","MeshInstance3D",true,false)
	if found.is_empty():n.free();return []
	var m:Mesh=found[0].mesh
	n.free();return [m,1.0]
