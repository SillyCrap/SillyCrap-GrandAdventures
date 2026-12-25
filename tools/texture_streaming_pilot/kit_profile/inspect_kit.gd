extends SceneTree
const ROOT:="res://assets/models/kit/"
const MANIFEST="res://addons/kit_profile/manifest_core.json"
var models:Dictionary={}
func _initialize()->void:call_deferred("run")
func digest(bytes:PackedByteArray)->String:
	var h:=HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(bytes)
	return h.finish().hex_encode()
func tree(n:Node)->Array[Node]:
	var out:Array[Node]=[n]
	for c in n.get_children():out.append_array(tree(c))
	return out
func run()->void:
	var report:={}
	var failed:=0
	var core:Variant=JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	if not core is Dictionary or core.is_empty():
		push_error("Missing exact kit source manifest");quit(2);return
	models=core
	if "--kit-expanded" in OS.get_cmdline_user_args():
		var extra:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://addons/kit_profile/manifest_expanded.json"))
		if not extra is Dictionary or extra.is_empty():
			push_error("Missing exact kit expansion manifest");quit(2);return
		models.merge(extra,true)
	for name:String in models:
		var path:=ROOT+name+".glb"
		var entry:Dictionary=models[name]
		var expected_texture:String=ROOT+entry.texture
		if FileAccess.get_sha256(path)!=entry.glb_sha or FileAccess.get_sha256(expected_texture)!=entry.texture_sha:
			push_error("Exact source digest differs "+path);failed+=1;continue
		var packed:=load(path) as PackedScene
		if not packed:
			failed+=1;continue
		var scene:=packed.instantiate()
		var surfaces:Array[Dictionary]=[]
		for n in tree(scene):
			if not n is MeshInstance3D or not n.mesh:continue
			for i in n.mesh.get_surface_count():
				var m:=n.get_active_material(i) as BaseMaterial3D
				if not m or not m is StandardMaterial3D or not m.albedo_texture or m.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED:
					failed+=1;continue
				var tex:=m.albedo_texture
				var image:=tex.get_image()
				if not image or image.is_empty():
					failed+=1;continue
				var count:=image.get_mipmap_count()
				var format:=image.get_format()
				if image.is_compressed() and image.decompress()!=OK:
					failed+=1;continue
				image.convert(Image.FORMAT_RGBA8)
				var source:=tex.resource_path
				var wanted:String="StreamedTexture2D" if "--kit-streamed" in OS.get_cmdline_user_args() else "CompressedTexture2D"
				if tex.get_class()!=wanted or source!=expected_texture or image.get_size()!=Vector2i(1024,1024) or count!=10 or m.normal_texture!=null or m.roughness_texture!=null or m.metallic_texture!=null or m.uv1_triplanar:
					failed+=1
				surfaces.push_back({"node":str(n.name),"surface":i,"mesh":digest(var_to_bytes(n.mesh.surface_get_arrays(i))),"aabb":str(n.mesh.get_aabb()),"transform":str(n.transform),"material":m.get_class(),"transparency":m.transparency,"uv_scale":str(m.uv1_scale),"albedo":str(m.albedo_color),"roughness":m.roughness,"metallic":m.metallic,"texture":source,"texture_sha":FileAccess.get_sha256(source),"texture_type":tex.get_class(),"format":format,"size":str(image.get_size()),"mips":count,"pixels":digest(image.get_data())})
		if surfaces.is_empty():failed+=1
		report[name]={"glb_sha":FileAccess.get_sha256(path),"surfaces":surfaces}
		scene.free()
	var output:="user://kit_streamed.json" if "--kit-streamed" in OS.get_cmdline_user_args() else "user://kit_standard.json"
	var file:=FileAccess.open(output,FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"  "))
	file.close()
	print("REPORT ",ProjectSettings.globalize_path(output)," failed=",failed," renderer=",RenderingServer.get_current_rendering_method()," display=",DisplayServer.get_name())
	for key in report:print(key," ",report[key])
	quit(failed)
