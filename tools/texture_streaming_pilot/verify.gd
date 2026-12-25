extends SceneTree
var failed:=0
const SHA={"footing_albedo.webp":"80e682b2a623767558043bc0b9fdd96e6169bed569da58ecb3027a5bb8b4113f","wool_016_color.webp":"5b9bf953c2f496f354fd74eda87116818c520fe2b67544d7b98dd679c91c48d3"}
func check(ok:bool,msg:String)->void:
	print("PASS " if ok else "FAIL ",msg)
	if not ok: failed+=1
func _initialize()->void:
	call_deferred("verify")
func inspect_image(im:Image, label:String)->Image:
	if im==null or im.is_empty():
		print("UNAVAILABLE ",label," full image readback")
		return null
	print(label," size=",im.get_size()," format=",im.get_format()," mipmaps=",im.get_mipmap_count()," compressed=",im.is_compressed())
	if im.is_compressed():
		if im.decompress()!=OK:return null
	im.clear_mipmaps()
	im.convert(Image.FORMAT_RGBA8)
	return im
func verify()->void:
	print("backend ",DisplayServer.get_name()," ",RenderingServer.get_current_rendering_method())
	for name in ["footing_albedo.webp","wool_016_color.webp"]:
		var p="res://standard/"+name
		var q="res://streamed/"+name
		check(FileAccess.get_sha256(p)==SHA[name] and FileAccess.get_sha256(q)==SHA[name],name+" source bytes unchanged")
		var a=load(p)
		var b=load(q)
		check(a is CompressedTexture2D,name+" standard native type")
		check(b is StreamedTexture2D,name+" streaming native type")
		if a==null or b==null:continue
		check(a.get_size()==Vector2(512,512) && b.get_size()==a.get_size(),name+" full dimensions")
		var source_image=Image.new()
		check(source_image.load_webp_from_buffer(FileAccess.get_file_as_bytes(p))==OK,name+" original source decodes")
		var src=inspect_image(source_image,"source")
		var image_a:Image=a.get_image()
		var image_b:Image=b.get_image()
		check(image_a!=null and image_b!=null and image_a.get_mipmap_count()==9 and image_b.get_mipmap_count()==9,name+" native full mip chains")
		var im_a=inspect_image(image_a,"standard")
		var im_b=inspect_image(image_b,"streamed")
		if im_a!=null and im_b!=null:
			check(im_a.get_data()==im_b.get_data(),name+" decoded full-resolution pixel parity")
		else:
			check(false,name+" standard/stream full-image readback parity unavailable")
		if src!=null and im_b!=null:
			var a_bytes=src.get_data()
			var b_bytes=im_b.get_data()
			var mse=0.
			for i in a_bytes.size():
				mse+=pow(float(a_bytes[i])-float(b_bytes[i]),2)
			mse/=a_bytes.size()
			var psnr=INF if mse==0 else 10.0*log(255.0*255.0/mse)/log(10.0)
			print(name," source vs streamed decoded PSNR=",psnr)
	print("failed=",failed)
	quit(failed)
