@tool
extends EditorPlugin
## Never install in shared source checkout. Only disposable candidate project.
const FILES={
	"res://assets/shared/world_detail/snow_01_color.webp":{"sha":"a6f5c56788a4daa8da00af5ca5fa4c697f8dd089417cbcf2bfbe2729baa15e11","normal_map":0},
	"res://assets/shared/world_detail/snow_01_normal.webp":{"sha":"15aa004285e090314249b1606ff97cff85ebfafdbefc0850d1e57459848728e0","normal_map":1}}
const MARKER="res://.isolated-world-texture-profile"
func _enter_tree()->void:
	call_deferred("_run")
func nodes(root:Node)->Array[Node]:
	var out:Array[Node]=[root]
	for ch in root.get_children():out.append_array(nodes(ch))
	return out
func wait_frames(n:=10)->void:
	for _i in n:await get_tree().process_frame
func wait_import()->void:
	var fs:=EditorInterface.get_resource_filesystem()
	await wait_frames(8)
	while fs.is_scanning() or fs.is_importing():await get_tree().process_frame
func _fail(msg:String)->void:
	push_error(msg+"; discard disposable build candidate. Shared source is untouched.")
	get_tree().quit(2)
func _pixels(path:String)->Dictionary:
	var tex:=ResourceLoader.load(path,"Texture2D",ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
	if not tex:return {}
	var im:=tex.get_image()
	if not im or im.is_empty():return {}
	var mips:=im.get_mipmap_count()
	if im.is_compressed() and im.decompress()!=OK:return {}
	im.convert(Image.FORMAT_RGBA8)
	return {"bytes":im.get_data(),"size":im.get_size(),"mips":mips,"type":tex.get_class()}
func _run()->void:
	var profile:=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--world-texture-profile="):
			profile=arg.trim_prefix("--world-texture-profile=")
	if profile not in ["standard","streamed"]:
		print("No explicit world texture profile; no changes")
		return
	if not FileAccess.file_exists(MARKER) or FileAccess.get_file_as_string(MARKER).strip_edges()!="DISPOSABLE BUILD CHECKOUT":
		_fail("Missing isolated build marker")
		return
	await wait_import()
	# Full game has a dynamically constructed snow_01 shader consumer. Native
	# material profile is allowed only on the exact candidate-only feedback shader.
	const LOADER="res://scripts/visual/ridge_snow_surface.gd"
	const LANE="res://scripts/ridge_patrol_lane.gd"
	const SHADER="res://scripts/visual/ridge_snow_surface.gdshader"
	if FileAccess.file_exists(LOADER) or FileAccess.file_exists(LANE):
		if FileAccess.get_sha256(LOADER)!="dc1293d0d2bd4e36dc3d3033ebaf7fb51473a2185fb13ced09a225415def029e" or FileAccess.get_sha256(LANE)!="23cfa4d93628505810604ff26362e0ea4985b94952d77a413cc644b63b580e11":
			_fail("Material consumers changed; re-audit dynamic paths")
			return
		var shader_hash:=FileAccess.get_sha256(SHADER)
		if profile=="streamed" and shader_hash!="b6d2726e8a4952af48f570a1fc23c4e77f801922426f59195b6c9550ffb8d2ca":
			_fail("Install exact candidate ridge shader in disposable worktree first")
			return
		if profile=="standard" and shader_hash not in ["b6d2726e8a4952af48f570a1fc23c4e77f801922426f59195b6c9550ffb8d2ca","60fca82605924ce70ca8403e6ef16ee69be654dbc6ba95a7347addc8aa9009c0"]:
			_fail("Unexpected ridge shader; restore original")
			return
	# Fail before changing any texture if the authoritative master differs.
	for path:String in FILES:
		if FileAccess.get_sha256(path)!=FILES[path].sha:
			_fail("Source digest changed "+path)
			return
	var target:="streamed_texture_2d" if profile=="streamed" else "texture"
	var expected:="StreamedTexture2D" if profile=="streamed" else "CompressedTexture2D"
	for path:String in FILES:
		var before:=_pixels(path)
		if before.is_empty() or before.size!=Vector2i(512,512) or before.mips!=9:
			_fail("Native regular/stream baseline missing or unexpected mip chain "+path)
			return
		EditorInterface.get_file_system_dock().navigate_to_path(path)
		await wait_frames(12)
		var dock:Node
		for n in nodes(EditorInterface.get_base_control()):
			if n.get_class()=="ImportDock":dock=n
		if not dock:
			_fail("Native Import Dock unavailable")
			return
		var selector:OptionButton
		var inspector:EditorInspector
		var apply:Button
		for ch in nodes(dock):
			if ch is OptionButton and ch.item_count>0:selector=ch
			if ch is EditorInspector:inspector=ch
			if ch is Button and not ch is OptionButton and ch.text=="Reimport":apply=ch
		if not selector or not inspector or not apply:
			_fail("Native import controls unavailable")
			return
		var item:=-1
		for j in selector.item_count:
			if str(selector.get_item_metadata(j))==target:item=j
		if item<0:
			_fail("Native importer unavailable "+target)
			return
		selector.select(item)
		selector.emit_signal("item_selected",item)
		await wait_frames(7)
		var obj:Object=inspector.get_edited_object()
		if not obj:
			_fail("Native import parameter object unavailable")
			return
		# Preserve the existing project VRAM format, including normal treatment.
		var settings={"compress/mode":2,"compress/high_quality":false,
			"compress/normal_map":FILES[path].normal_map,"compress/channel_pack":0,
			"mipmaps/generate":true,"process/size_limit":0,"detect_3d/compress_to":0,
			"streaming/min_lod_override":0,"streaming/max_lod_override":0}
		for param in settings:
			if param in obj:
				obj.set(param,settings[param])
				inspector.emit_signal("property_edited",StringName(param))
		await wait_frames(4)
		apply.emit_signal("pressed")
		await wait_frames(6)
		for n in nodes(dock):
			if n is ConfirmationDialog and n.visible:
				n.emit_signal("confirmed")
				n.hide()
		await wait_import()
		var after:=_pixels(path)
		if after.is_empty() or after.type!=expected or before.size!=after.size or before.mips!=after.mips or before.bytes!=after.bytes:
			_fail("Full decoded native mip chain parity or resource type failed "+path)
			return
		print("PASS native source/full mip parity ",path," ",before.type," -> ",after.type)
	# Startup-only setting on this disposable export candidate, never current shared project.
	ProjectSettings.set_setting("rendering/textures/streaming/enabled",profile=="streamed")
	ProjectSettings.set_setting("rendering/textures/streaming/min_lod",0)
	ProjectSettings.set_setting("rendering/textures/streaming/max_lod",3)
	if ProjectSettings.save()!=OK:
		_fail("Candidate project setting save failed")
		return
	print("PASS profile ",profile," two exact candidate resources. Restart required; native renderer gate; graphical QA still required.")
	get_tree().quit(0)
