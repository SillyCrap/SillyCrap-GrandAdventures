extends "res://tests/cloud_dock_range_qa.gd"
## Both terrain fallback and image layers ship; exercise the real East Quay afterward.
func _count_scenery()->bool:
	if not super():
		return false
	var cards:=game.find_child("CloudDockImageParallax",true,false)
	var fallback:=game.find_child("CloudDockDistantRanges",true,false)
	if not cards or cards.get_child_count()!=3:
		return false
	for child:Node in cards.get_children():
		var card:=child as MeshInstance3D
		if card==null or not card.mesh is QuadMesh or card.get_child_count()!=0:
			return false
		var mat:=card.material_override as ShaderMaterial
		var tex:Texture2D=mat.get_shader_parameter("ridge_image") if mat else null
		var backup:=fallback.get_node_or_null(NodePath(card.name)) as MeshInstance3D
		if not tex or tex.get_size()!=Vector2(1536,1024) or not tex.get_image().has_mipmaps():
			return false
		if not backup or not backup.material_override.get_shader_parameter("has_card"):
			return false
		if card.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			return false
		if mat.shader.code.find("CAMERA_POSITION_WORLD")==-1:
			return false
	var near:Vector3=cards.get_node("NearRavine").global_position
	var far:Vector3=cards.get_node("FarWest").global_position
	if (far-near).dot(Vector3(.838,0,.546))<60.0:
		return false
	print("CLOUD DOCK PARALLAX PASS three depth-separated cards and per-camera 3D fallback")
	return true
