extends SceneTree
const PREP=preload("res://scripts/land/high_prepared_generation.gd")
const DIR="res://assets/models/kit/"
const PATHS=["base_stone","wall_stone","platform_wood","gate_red","wall_moon","wall_red","bell_post","dock_gate","cliff_stairs","cliff_balcony","cliff_gate","cliff_house","pavilion","stone_steps","cave_mushrooms","cave_rope_bridge","bridge_stone","bridge_wood","stairs_stone","stairs_stone2"]
const SNAP="user://kit-atlas-original-native.json"
var checks:=0
var bad:=0
func _initialize():call_deferred("run")
func check(ok:bool,label:String):
	checks+=1;bad+=int(not ok);print(("PASS " if ok else "FAIL ")+label)
func snapshot_texture(texture:Texture2D)->Array:
	if texture==null:return []
	var im:=texture.get_image()
	if im==null:return []
	return [im.get_width(),im.get_height(),im.get_format(),im.has_mipmaps(),PREP._hash(im.get_data())]
func snap_scene(n:Node3D)->Dictionary:
	var result:Dictionary={}
	for mesh:MeshInstance3D in n.find_children("*","MeshInstance3D",true,false):
		var rows:Array=[]
		for i in mesh.mesh.get_surface_count():
			var surface:=RenderingServer.mesh_get_surface(mesh.mesh.get_rid(),i)
			var m:=mesh.get_active_material(i) as BaseMaterial3D
			var fields:Array=[]
			if m!=null:
				for p in m.get_property_list():
					if not p.usage&PROPERTY_USAGE_STORAGE or p.name in ["resource_path","resource_scene_unique_id","resource_local_to_scene","script"]:continue
					var value:Variant=m.get(p.name)
					if value is Texture2D:value=snapshot_texture(value)
					if value is Object:continue
					fields.append([p.name,value])
			rows.append([mesh.mesh.surface_get_arrays(i),mesh.mesh.surface_get_primitive_type(i),mesh.mesh.surface_get_format(i),surface.get("lods",{}),fields])
		result[String(n.get_path_to(mesh))]=PREP._hash([mesh.transform,mesh.mesh.get_aabb(),rows])
	return result
func run():
	var baseline:bool="--baseline" in OS.get_cmdline_user_args()
	var before:=Performance.get_monitor(Performance.MEMORY_STATIC)
	var nodes:Array[Node3D]=[];var ids:Dictionary={};var tex_paths:Dictionary={};var snapshots:Dictionary={}
	for name in PATHS:
		var scene:=ResourceLoader.load(DIR+name+".glb") as PackedScene
		if scene==null:check(false,"real native kit scene "+name);continue
		var node:=scene.instantiate() as Node3D;root.add_child(node);nodes.append(node)
		for mesh:MeshInstance3D in node.find_children("*","MeshInstance3D",true,false):
			for i in mesh.mesh.get_surface_count():
				var m:=mesh.get_active_material(i) as BaseMaterial3D
				if m!=null and m.albedo_texture!=null:
					ids[m.albedo_texture.get_rid()]=true;tex_paths[m.albedo_texture.resource_path]=true
	var after:=Performance.get_monitor(Performance.MEMORY_STATIC)
	print("KIT ATLAS NATIVE static delta ",after-before," albedo RIDs ",ids.size()," paths ",tex_paths.keys())
	for i in nodes.size():snapshots[PATHS[i]]=snap_scene(nodes[i])
	check(snapshots.size()==PATHS.size() and snapshots.values().all(func(v):return not v.is_empty() and v.values().all(func(h):return not h.is_empty())),"actual submesh geometry, LOD and material signature")
	if baseline:
		check(ids.size() in [PATHS.size()-2,PATHS.size()],"source baseline duplicate texture RIDs (with or without first verified pair)")
		var f:=FileAccess.open(SNAP,FileAccess.WRITE);f.store_string(JSON.stringify(snapshots));f.close()
	else:
		var original:Variant=JSON.parse_string(FileAccess.get_file_as_string(SNAP if FileAccess.file_exists(SNAP) else "res://tests/kit-atlas-original-native.json"))
		check(original is Dictionary and original==snapshots,"exact native imported geometry/LOD/UV and stored material fields/all texture byte signatures")
		check(ids.size()==6 and tex_paths.size()==6,"exact six canonical full albedos shared by 20 actual native kit scenes")
	for n in nodes:n.free()
	print("KIT EXACT ATLAS ",checks-bad,"/",checks);quit(int(bad>0))