@tool
extends EditorPlugin
## Never install in shared source checkout. Only disposable candidate project.
const ROOT="res://assets/models/kit/"
const MANIFEST="res://addons/kit_profile/manifest_core.json"
var FILES:Dictionary={}
var MODELS:Dictionary={}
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
	var target_renderer:=""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--kit-texture-profile="):
			profile=arg.trim_prefix("--kit-texture-profile=")
		if arg.begins_with("--kit-target-renderer="):target_renderer=arg.trim_prefix("--kit-target-renderer=")
	if profile not in ["standard","streamed"]:
		print("No explicit opaque kit texture profile; no changes")
		return
	if not FileAccess.file_exists(MARKER) or FileAccess.get_file_as_string(MARKER).strip_edges()!="DISPOSABLE BUILD CHECKOUT":
		_fail("Missing isolated build marker")
		return
	if profile=="streamed":
		if target_renderer not in ["forward_plus","mobile"]:
			_fail("Explicit graphical Forward+/Mobile target required; Compatibility uses standard profile")
			return
		var config_key:="rendering/renderer/rendering_method.mobile" if target_renderer=="mobile" else "rendering/renderer/rendering_method"
		if str(ProjectSettings.get_setting(config_key,"forward_plus"))!=target_renderer:
			_fail("Target does not match disposable project's configured renderer; use standard profile")
			return
	await wait_import()
	# Verify actual shared kit path/material code. No source edit or material override.
	const KIT="res://scripts/kit.gd"
	const ANIME="res://scripts/anime.gd"
	if FileAccess.file_exists(KIT) or FileAccess.file_exists(ANIME):
		if FileAccess.get_sha256(KIT)!="45d479e224182da6a6d7ab6bdddf5d50eaec6e3d879555aed9b18b7153d2305d" or FileAccess.get_sha256(ANIME)!="01e2171c43a7d9304292413f03cd6ff94c2f1386cbd3cf509ad31974c201f5c0":
			_fail("Kit/material consumer changed; re-audit")
			return
	if FileAccess.get_sha256(MANIFEST)!="228b100ab3595be1fed320e2dbccf6ef99ba7cc315cc10dff1d8f3e00259488e":
		_fail("Verified core manifest changed")
		return
	var raw:Variant=JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	if not raw is Dictionary or raw.is_empty():
		_fail("Missing verified core manifest")
		return
	var manifests:Array=[raw]
	if "--kit-expanded" in OS.get_cmdline_user_args():
		if FileAccess.get_sha256("res://addons/kit_profile/manifest_expanded.json")!="0c31c225d10472dbe5695e4bffc505ead2b9a2bd0525baefc4aa785b6b6b8de3":
			_fail("Verified expansion manifest changed")
			return
		var expanded:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://addons/kit_profile/manifest_expanded.json"))
		if not expanded is Dictionary or expanded.is_empty():
			_fail("Missing verified expansion manifest")
			return
		manifests.append(expanded)
	for manifest:Dictionary in manifests:
		for model:String in manifest:
			var entry:Dictionary=manifest[model]
			var model_path:=ROOT+model+".glb"
			if FileAccess.get_sha256(model_path)!=entry.glb_sha:
				_fail("Source GLB changed "+model_path)
				return
			var path:String=ROOT+entry.texture
			FILES[path]={"sha":entry.texture_sha,"normal_map":0}
			MODELS[model_path]=path
	# Fail before changing any texture if the authoritative master differs.
	for path:String in FILES:
		if FileAccess.get_sha256(path)!=FILES[path].sha:
			_fail("Source digest changed "+path)
			return
	var target:="streamed_texture_2d" if profile=="streamed" else "texture"
	var expected:="StreamedTexture2D" if profile=="streamed" else "CompressedTexture2D"
	for path:String in FILES:
		var before:=_pixels(path)
		if before.is_empty() or before.size!=Vector2i(1024,1024) or before.mips!=10:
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
	# Native GLTF extractor must preserve the chosen streamed importer, even when
	# reimporting the original model. Source bytes remain authoritative.
	EditorInterface.get_resource_filesystem().reimport_files(PackedStringArray(MODELS.keys()))
	await wait_import()
	for path:String in FILES:
		var image:=_pixels(path)
		if image.is_empty() or image.type!=expected or FileAccess.get_sha256(path)!=FILES[path].sha:
			_fail("GLTF reimport did not preserve selected native format "+path)
			return
	# Startup-only setting on this disposable export candidate, never current shared project.
	ProjectSettings.set_setting("rendering/textures/streaming/enabled",profile=="streamed")
	ProjectSettings.set_setting("rendering/textures/streaming/min_lod",0)
	ProjectSettings.set_setting("rendering/textures/streaming/max_lod",3)
	if ProjectSettings.save()!=OK:
		_fail("Candidate project setting save failed")
		return
	print("PASS kit profile ",profile," exact candidates=",FILES.size(),". Restart required; fresh scene QA and graphical tests required.")
	get_tree().quit(0)
