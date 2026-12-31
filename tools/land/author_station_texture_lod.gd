extends SceneTree
## Original source scene and .bin unchanged. Derived GLTF differs only by
## the three image URI literals; the fourth material-override normal is
## derived separately. Source editor imports these references normally.
const DIR="res://assets/scenery/two_spoons/"
const MAP=[
	["station_station_color.jpg","station_station_color-far.png",false],
	["station_refined_normal.png","station_refined_normal-far.png",true],
	["station_refined_roughness.png","station_refined_roughness-far.png",false],
	["station_structural_relief_n.png","station_structural_relief_n-far.png",true],
]
func _initialize():call_deferred("_run")
func _run():
	if not OS.is_debug_build() or OS.has_feature("template") or not "--author-station-texture-lod" in OS.get_cmdline_user_args():quit(2);return
	var original:=FileAccess.get_file_as_string(DIR+"station_shell_rebuilt.gltf")
	var output:=original
	if original.is_empty() or FileAccess.file_exists(DIR+"station_shell_rebuilt_far.gltf"):quit(1);return
	for i in MAP.size():
		var row:Array=MAP[i]
		if FileAccess.file_exists(DIR+row[1]):quit(1);return
		var image:=Image.load_from_file(DIR+row[0])
		if image==null or image.is_empty() or image.get_size()!=Vector2i(2048,2048):quit(1);return
		image.resize(1024,1024,Image.INTERPOLATE_LANCZOS)
		if row[2]:
			# Preserve unit tangent normals after resampling, including
			# the original alpha if present. Never change near source maps.
			for y in image.get_height():
				for x in image.get_width():
					var c:=image.get_pixel(x,y)
					var n:=Vector3(c.r,c.g,c.b)*2.-Vector3.ONE
					n=n.normalized() if n.length_squared()>.0001 else Vector3(0,0,1)
					n=n*.5+Vector3.ONE*.5
					image.set_pixel(x,y,Color(n.x,n.y,n.z,c.a))
		if image.save_png(DIR+row[1])!=OK:quit(1);return
		if i<3:
			var key:='"'+String(row[0])+'"'
			if output.count(key)!=1:quit(1);return
			output=output.replace(key,'"'+String(row[1])+'"')
		print("DERIVED ",row[1]," ",FileAccess.get_sha256(DIR+row[1]))
	var file:=FileAccess.open(DIR+"station_shell_rebuilt_far.gltf",FileAccess.WRITE)
	if file==null:quit(1);return
	file.store_string(output);file.close()
	print("ORIGINAL ",FileAccess.get_sha256(DIR+"station_shell_rebuilt.gltf")," BIN ",FileAccess.get_sha256(DIR+"station_shell_rebuilt.bin")," DERIVED ",FileAccess.get_sha256(DIR+"station_shell_rebuilt_far.gltf"))
	quit()
