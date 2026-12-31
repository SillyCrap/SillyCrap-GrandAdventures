extends RefCounted
## Real original native station geometry is imported once from the
## image-URI-only derived GLTF. Do not mutate the shared imported
## materials or instantiate a second full mesh to acquire near textures.
const DIR="res://assets/scenery/two_spoons/"
const FULL_SCENE=DIR+"station_shell_rebuilt.gltf"
const FAR_SCENE=DIR+"station_shell_rebuilt_far.gltf"
const MAP={
	"station_station_color-far.png":"station_station_color.jpg",
	"station_refined_normal-far.png":"station_refined_normal.png",
	"station_refined_roughness-far.png":"station_refined_roughness.png",
	"station_structural_relief_n-far.png":"station_structural_relief_n.png",
}
const SOURCE_SHA={
	FULL_SCENE:"c27d6b366093b969afa273ef4b9ef4353a373a7c3a5ba9d259f4d964a985823c",
	FAR_SCENE:"eb29c2266010b67317877a24d344de8c73d7bf68ce07060cf59ac51665516ac5",
	DIR+"station_shell_rebuilt.bin":"acb876298ad211971120b91643963837c5f753fa4be57e7b53f6ca42f192aeb6",
}
const CHANNELS:Array[StringName]=[&"albedo_texture",&"normal_texture",&"roughness_texture",&"metallic_texture",&"ao_texture",&"emission_texture"]
const ENTER:=Vector3(105.,70.,105.)
const KEEP:=Vector3(135.,90.,135.)

static func available(manager:Node)->bool:
	if not is_instance_valid(manager) or not manager.has_method("register_material_set") or not ResourceLoader.exists(FAR_SCENE,"PackedScene") or not ResourceLoader.exists(FULL_SCENE,"PackedScene"):return false
	# Source/editor builds catch a future edited master before using old
	# derived URIs. Exported assets use the tested compiled import remap;
	# do not insist that original raw GLTF/BIN source is shipped.
	for path in SOURCE_SHA:
		if not FileAccess.file_exists(path):
			if not OS.has_feature("template"):return false
			continue
		if FileAccess.get_sha256(path)!=SOURCE_SHA[path]:return false
	for name in MAP:
		if not ResourceLoader.exists(DIR+name,"Texture2D") or not ResourceLoader.exists(DIR+MAP[name],"Texture2D"):return false
	return true

static func _full_path(texture:Texture2D)->String:
	if texture==null:return ""
	var path:=texture.resource_path
	if not path.begins_with(DIR) or not MAP.has(path.get_file()):return ""
	return DIR+MAP[path.get_file()]

static func enroll(shop:Node3D,manager:Node,site:Vector3)->bool:
	if not is_instance_valid(shop) or not is_instance_valid(manager):return false
	var materials:Array[StandardMaterial3D]=[]
	var channels:Array[StringName]=[]
	var paths:=PackedStringArray()
	var fallback:Array[Texture2D]=[]
	var copies:Dictionary={};var found:Dictionary={}
	for node in shop.find_children("*","MeshInstance3D",true,false):
		var mesh:=node as MeshInstance3D
		if mesh.mesh==null:continue
		for i in mesh.mesh.get_surface_count():
			var original:=mesh.get_active_material(i) as StandardMaterial3D
			if original==null:continue
			# Reuse one exact private copy for all surfaces sharing an
			# active source material, while leaving the loaded source mesh
			# and any other instance's PBR properties unchanged.
			var id:=original.get_instance_id()
			var copy:StandardMaterial3D=copies.get(id)
			if copy==null:
				for channel in CHANNELS:
					var source:=original.get(channel) as Texture2D
					var path:=_full_path(source)
					if path.is_empty():continue
					if copy==null:copy=original.duplicate() as StandardMaterial3D
					materials.append(copy);channels.append(channel);paths.append(path);fallback.append(source)
					found[[path,channel]]=true
				if copy!=null:
					copies[id]=copy;copies[copy.get_instance_id()]=copy
			if copy!=null:
				if mesh.material_override!=null:mesh.material_override=copy
				else:mesh.set_surface_override_material(i,copy)
	# Roughness and metallic MUST share the original same map, and the
	# actual corrected structural normal is not replaced by a generic map.
	for required in [[DIR+"station_station_color.jpg",&"albedo_texture"],[DIR+"station_refined_roughness.png",&"roughness_texture"],[DIR+"station_refined_roughness.png",&"metallic_texture"],[DIR+"station_structural_relief_n.png",&"normal_texture"]]:
		if not found.has(required):return false
	return manager.register_material_set(shop,materials,channels,paths,fallback,AABB(site-ENTER,ENTER*2.),AABB(site-KEEP,KEEP*2.))
