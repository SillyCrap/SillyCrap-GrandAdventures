extends SceneTree
# Store actual trained tensors in lossless float Image resources. No lossy
# texture compression or import color conversion. Export dependency is native.
func _initialize() -> void:
	for entry in [["weights",67,131,Image.FORMAT_RF],["latent_a",64,320,Image.FORMAT_RGBAF],["latent_b",64,320,Image.FORMAT_RGBAF]]:
		_pack(entry[0],entry[1],entry[2],entry[3])
	for i in range(8):
		_pack("proxy%d"%i,96,96,Image.FORMAT_RF)
	quit()
func _pack(name:String,w:int,h:int,fmt:int) -> void:
	var b:=FileAccess.get_file_as_bytes("res://assets/%s.bin"%name)
	var img:=Image.create_from_data(w,h,false,fmt,b)
	assert(not img.is_empty())
	assert(ResourceSaver.save(img,"res://assets/%s.res"%name)==OK)
	print(name," ",img.get_size()," ",img.get_format())
