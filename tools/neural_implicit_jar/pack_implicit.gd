extends SceneTree
func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	var source:=args[0]
	var dest:=args[1]
	var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(source+"/manifest.json"))
	var formats:Dictionary={"RH":Image.FORMAT_RH,"R8":Image.FORMAT_R8,"RGBA8":Image.FORMAT_RGBA8,"RGBF":Image.FORMAT_RGBF}
	for key:String in manifest["chunks"]:
		var d:Dictionary=manifest["chunks"][key]
		var bytes:=FileAccess.get_file_as_bytes(source+"/"+key+".bin")
		var img:=Image.create_from_data(int(d["width"]),int(d["height"]),false,int(formats[d["format"]]),bytes)
		if ResourceSaver.save(img,dest+"/"+key+".res",ResourceSaver.FLAG_COMPRESS)!=OK:
			push_error("Cannot save "+key);quit(1);return
	print("Packed ",manifest["chunks"].size()," exact native image chunks")
	quit()
