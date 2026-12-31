extends SceneTree
## Derive exact half-size linear-view fallback images from original source
## art; never changes the full source or camera/shader/asset transforms.
const ROWS=[
	["res://assets/scenery/cloud_turtle_impostor/Cloud-Turtle-Angles.webp","res://assets/scenery/cloud_turtle_impostor/Cloud-Turtle-Angles-far.webp"],
	["res://assets/scenery/alf_east_parallax/NearTeton.webp","res://assets/scenery/alf_east_parallax/NearTeton-far.webp"],
	["res://assets/scenery/alf_east_parallax/Alaska-Snowrange.webp","res://assets/scenery/alf_east_parallax/Alaska-Snowrange-far.webp"],
]
func _initialize():call_deferred("_run")
func _run():
	if not OS.is_debug_build() or OS.has_feature("template") or not "--author-far-vista-fallbacks" in OS.get_cmdline_user_args():quit(2);return
	for row in ROWS:
		var original:=Image.load_from_file(row[0])
		if original==null or original.is_empty() or FileAccess.file_exists(row[1]):quit(1);return
		var size:=original.get_size()
		original.resize(size.x/2,size.y/2,Image.INTERPOLATE_LANCZOS)
		if original.save_webp(row[1],false)!=OK:quit(1);return
		print(row[1]," ",size," -> ",original.get_size()," SHA ",FileAccess.get_sha256(row[1]))
	quit()
