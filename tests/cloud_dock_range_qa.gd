extends "res://tests/east_quay_qa.gd"
## Desktop Compatibility: source-only scenery and the unchanged real quay.
func _ready() -> void:
	pass


func _count_scenery() -> bool:
	var range_node := game.find_child("CloudDockDistantRanges",true,false)
	if not range_node or range_node.get_child_count()!=3:
		return false
	var names := {}
	var vertices := 0
	for part in range_node.get_children():
		if not part is MeshInstance3D or part.get_child_count()!=0 or part.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			return false
		if not part.material_override is ShaderMaterial or part.material_override.shader.code.find("CAMERA_POSITION_WORLD")==-1:
			return false
		var box:AABB = part.mesh.get_aabb()
		if box.size.x <= 20.0 or box.size.y <= 20.0 or box.size.z <= 20.0:
			return false
		var middle := box.get_center()
		if middle.distance_to(Vector3(58.4,0,-87.4))<140.0:
			return false
		names[part.name]=middle
		vertices+=part.mesh.surface_get_array_len(0)
	if not names.has("NearRavine") or not names.has("FarWest"):
		return false
	if (names["FarWest"]-names["NearRavine"]).dot(Vector3(.838,0,.546))<50.0:
		return false
	print("DOCK RANGES PASS ",names.keys()," ; ",vertices," vertices, independent camera gate, no solid bodies")
	return true


func _clear(shoulder: Node3D, quay) -> bool:
	return _count_scenery() and super(shoulder,quay)
