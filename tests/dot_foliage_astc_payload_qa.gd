extends SceneTree
func _initialize()->void:run.call_deferred()
func run()->void:
	if OS.get_user_data_dir().get_file()!="GA-Dot-20261231-QA":quit(3);return
	var dir:=OS.get_environment("DOT_FOLIAGE_QA_OUT");if dir.is_empty():quit(3);return
	for n in ["plants","old_leaves"]:
		var cf:=ConfigFile.new();if cf.load("res://assets/textures/land/"+n+".webp.import")!=OK:quit(4);return
		var path:String=cf.get_value("remap","path.astc","");var tex:=CompressedTexture2D.new();var result:=tex.load(path)
		if result!=OK:print("ASTC unable to load ",n," err=",result);quit(4);return
		var img:=tex.get_image();if img==null:quit(5);return
		print("ASTC disk ",n," size=",img.get_size()," format=",img.get_format()," compressed=",img.is_compressed()," bytes=",img.get_data().size()," mips=",img.get_mipmap_count())
		if img.is_compressed():
			result=img.decompress();if result!=OK:print("ASTC CPU decode unable ",result);quit(6);return
		img.convert(Image.FORMAT_RGBA8);img.save_png(dir.path_join(n+"-data.png"))
	quit(0)