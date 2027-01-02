extends SceneTree
## Source-only authoring manifest. No writes to project, no user-controlled
## runtime manifest acceptance. Copy successful stage under res://assets/
## prebaked_cache of isolated final export checkout, then verify native PCK.
const CACHE_PATH="res://tools/land/region_bake_cache.gd"
const PACK_PATH="res://tools/land/baked_cell_pack.gd"
var errors:Array[String]=[]
func _initialize():call_deferred("_run")
func fail(reason:String):
	errors.append(reason);push_error(reason);quit(1)
func _info(path:String)->Dictionary:
	var f=FileAccess.open(path,FileAccess.READ)
	if f==null:return {}
	var n=f.get_length();f.close()
	var sha=FileAccess.get_sha256(path)
	return {"bytes":n,"sha256":sha} if n>0 and sha.length()==64 else {}
func _write(path:String,bytes:PackedByteArray)->bool:
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))!=OK:return false
	var f=FileAccess.open(path,FileAccess.WRITE)
	if f==null:return false
	f.store_buffer(bytes);f.close()
	return true
func _copy(src:String,stage:String,rel:String,manifest:Dictionary)->bool:
	if rel.is_empty() or rel.begins_with("/") or rel.contains("..") or rel.contains(":") or manifest.artifacts.has(rel):return false
	var info=_info(src)
	if info.is_empty():return false
	var dst=stage.path_join(rel)
	if not _write(dst,FileAccess.get_file_as_bytes(src)) or _info(dst)!=info:return false
	manifest.artifacts[rel]=info
	return true
func _dependency_resource(dep:String)->String:
	# get_dependencies carries UID/type/fallback path, preserve the actual
	# text source path (resolve UID only when no text fallback exists).
	for token in dep.split("::"):
		if token.begins_with("res://"):return token
	for token in dep.split("::"):
		if token.begins_with("uid://"):
			var id=ResourceUID.text_to_id(token)
			if ResourceUID.has_id(id):return ResourceUID.get_id_path(id)
	return ""
func _add_import(path:String,out:Dictionary)->bool:
	if not path.begins_with("res://.godot/imported/") or path.contains(".."):return false
	if out.has(path):return true
	var info=_info(path)
	if info.is_empty():return false
	out[path]=info;return true
# Godot 4.8 writes BPTC for high-quality desktop VRAM textures and
# ASTC for their mobile counterparts. Keep the exact selected imported
# bytes, never substitute the other platform or a fabricated extension.
static func _selected_import(cfg:ConfigFile,mobile:bool)->String:
	var choices:Array[String]=[]
	var has_common:=cfg.has_section_key("remap","path")
	for key in cfg.get_section_keys("remap"):
		if not key.begins_with("path."):continue
		if key not in ["path.s3tc","path.bptc","path.etc2","path.astc"]:return ""
		if has_common:return ""
		if key in (["path.etc2","path.astc"] if mobile else ["path.s3tc","path.bptc"]):choices.append(key)
	if has_common:choices.append("path")
	if choices.size()!=1:return ""
	var key:=choices[0]
	var path:Variant=cfg.get_value("remap",key,null)
	if not path is String or path.is_empty() or not path.begins_with("res://.godot/imported/") or path.contains(".."):return ""
	var dest:Variant=cfg.get_value("deps","dest_files",[])
	if not (dest is Array or dest is PackedStringArray) or not path in dest:return ""
	if key=="path":
		for format in ["s3tc","bptc","etc2","astc"]:
			if path.ends_with("."+format+".ctex"):return ""
	else:
		var metadata:Variant=cfg.get_value("remap","metadata",{})
		var family:="etc2_astc" if mobile else "s3tc_bptc"
		if not metadata is Dictionary or metadata.get("vram_texture")!=true or not metadata.get("imported_formats") is Array or not family in metadata.imported_formats:return ""
		if not path.ends_with("."+key.get_slice(".",1)+".ctex"):return ""
	return path

func _imports(bake,mobile:=false)->Dictionary:
	var paths:Array[String]=[]
	for p in bake.FILES:paths.append(p)
	for dir in bake.SCANS:
		if not bake._paths(dir,paths):return {}
	var pending:Array[String]=[]
	for path in paths:
		if path.ends_with(".import") and not pending.has(path):pending.append(path)
	var done:Dictionary={}
	var out:Dictionary={}
	while not pending.is_empty():
		var side:String=pending.pop_back()
		if done.has(side):continue
		done[side]=true
		var cfg=ConfigFile.new()
		if cfg.load(side)!=OK:push_error("invalid import metadata "+side);return {}
		var imported:String=_selected_import(cfg,mobile)
		if imported.is_empty() or not _add_import(imported,out):push_error("selected platform import unavailable "+side);return {}
		var source:String=cfg.get_value("deps","source_file","")
		if source.is_empty() or not ResourceLoader.exists(source):push_error("imported source unavailable "+side);return {}
		# Imported scenes may point to a different shared source texture;
		# follow each actual external dependency, not a filename guess.
		for dep in ResourceLoader.get_dependencies(source):
			var path=_dependency_resource(dep)
			if path.is_empty():push_error("unresolved native import dependency "+dep);return {}
			if path.begins_with("res://.godot/imported/"):
				if mobile and (path.contains(".s3tc.") or path.contains(".bptc.")):push_error("Android desktop-only native dependency "+path);return {}
				if not _add_import(path,out):return {}
			elif FileAccess.file_exists(path+".import"):
				if not done.has(path+".import"):pending.append(path+".import")
			elif path.begins_with("res://assets/"):
				# A non-imported external asset would need its own exported-byte
				# policy before this strict desktop author can certify it.
				push_error("non-imported asset dependency not certified "+path);return {}
			else:push_error("unexpected dependency "+path);return {}
	return out
func _run():
	if OS.has_feature("template") or "--packaged-cache-proof" in OS.get_cmdline_user_args():fail("source authoring only");return
	var args={}
	for item in OS.get_cmdline_user_args():
		var split=item.split("=",true,1)
		if split.size()==2:args[split[0]]=split[1]
	var physical=String(args.get("physical_stream","0"))
	if physical not in ["0","1","preview","android_preview","android_portable","windows_portable"]:fail("physical_stream must explicitly select ordinary, native, preview, or typed portable");return
	var target=String(args.get("target",""))
	if not target in ["Linux","Windows","Android"]:fail("unsupported target profile");return
	if (target=="Android")!=(physical in ["android_preview","android_portable"]):fail("Android requires explicit preview or typed portable author");return
	if physical in ["preview","windows_portable"] and target!="Windows":fail("Windows preview cannot certify another platform");return
	var out=String(args.get("out",""))
	if not out.begins_with("user://packaged_cache_stage/") or ".." in out or DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(out)):fail("unsafe/existing output");return
	var stage=out+".staging"
	if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(stage)):fail("existing staging output");return
	var cache=load(CACHE_PATH).new()
	var packer=load(PACK_PATH)
	var bake=load("res://scripts/buildings/assembly_bake.gd")
	var fine=load("res://scripts/visual/how_fine.gd")
	var quality:String=String(args.get("handheld",""))
	if not quality.is_empty():
		if quality=="1":
			if target!="Linux" or physical!="1" or not fine.lite:fail("Deck Lite requires a native Linux physical author and LIGHT_WORLD=1");return
			load("res://scripts/mats.gd").set_handheld_materials(true)
			load("res://scripts/terrain.gd").set_handheld_materials(true)
		elif target=="Android" or quality not in ["-1","0"] or fine.lite:fail("invalid explicit Full desktop author profile");return
		elif quality=="0":
			load("res://scripts/mats.gd").set_handheld_materials(false)
			load("res://scripts/terrain.gd").set_handheld_materials(false)
		elif fine.handheld!=-1:fail("not exact Auto full author profile");return
	if target=="Android":
		if not fine.lite:fail("Android preview author requires LIGHT_WORLD=1");return
		load("res://scripts/mats.gd").set_handheld_materials(true)
		load("res://scripts/terrain.gd").set_handheld_materials(true)
	var lower_sha=String(args.get("lower_sha",""))
	var lower_info=_info("res://assets/land/lower_slopes.res")
	var building_source=bake.source_context()
	if lower_info.is_empty() or lower_info.sha256!=lower_sha or building_source.is_empty():fail("exact current source identity unavailable");return
	var imports=_imports(bake,target=="Android")
	if imports.is_empty():fail("complete selected imported dependency bytes unavailable");return
	var manifest={"schema":1,"profile":{"engine_hash":Engine.get_version_info().hash,"engine_string":Engine.get_version_info().string,"game_version":str(ProjectSettings.get_setting("application/config/version","")),"os":target,"arch":"arm64" if target=="Android" else "x86_64","features":(["android","android_portable_stream"] if physical=="android_portable" else ["android","android_physical_preview"]) if target=="Android" else (["windows","windows_portable_stream"] if physical=="windows_portable" else (["windows"] if physical=="preview" else [])),"lite":fine.lite,"plain":fine.plain_materials(),"handheld":fine.handheld},"artifacts":{},"imports":imports,"regions":{},"building_source":building_source,"lower":lower_info}
	var author_tools={}
	for path in ["res://tools/land/prepare_shipped_cache.gd","res://tools/land/region_bake_cache.gd","res://tools/land/baked_cell_pack.gd"]:
		var hash=FileAccess.get_sha256(path)
		if hash.length()!=64:fail("author tool identity unavailable "+path);return
		author_tools[path]=hash
	manifest["author_tools"]=author_tools
	var source_commit=String(args.get("source_commit",""))
	if not source_commit.is_empty():
		if source_commit.length()!=40 or not source_commit.is_valid_hex_number():fail("invalid source commit");return
		manifest["source_commit"]=source_commit
	var selected=String(args.get("regions","lantern,jade,bog,farm,dock,stump")).split(",",false)
	if selected.is_empty():fail("no regions");return
	for region in selected:
		if not cache.REGIONS.has(region) or manifest.regions.has(region):fail("unknown/duplicate owner "+region);return
		var source_info=cache.source_context(lower_sha,region)
		if source_info.is_empty():fail("exact region dependency identity unavailable "+region);return
		var source="user://region_bakes/%s_proof.res"%region
		var folder="user://land_cell_packs/%s_proof"%region
		var reader=packer.new()
		if not reader.open_index(source,folder):fail("exact native source/index invalid "+region);return
		var h=reader.load_header()
		if h.is_empty() or not h.notes.has("context") or not cache._canonical_equal(h.notes.context.source,source_info) or h.notes.context.region!=region or h.notes.context.quality_lite!=fine.lite or h.notes.context.quality_handheld!=fine.handheld:fail("stale region context "+region);return
		var plan=reader.manifest
		var pre="regions/"+region+"/"
		if not _copy(folder.path_join("index.res"),stage,pre+"index.res",manifest) or not _copy(folder.path_join("header.res"),stage,pre+"header.res",manifest):fail("region index/header copy");return
		for i in plan.rows.size():
			var row=plan.rows[i]
			if reader.load_cell(i).size()!=2 or not _copy(folder.path_join(row.path),stage,pre+row.path,manifest):fail("region cell failed "+region+"/"+str(i));return
		manifest.regions[region]={"context":h.notes.context,"source_sha":plan.source_sha,"generation":plan.generation,"cells":plan.rows.size()}
	var building_count:=0
	for file in DirAccess.get_files_at("user://building_assembly_bakes_v3"):
		if not file.ends_with(".res"):continue
		var key=file.get_basename();var src="user://building_assembly_bakes_v3/"+file
		var info=_info(src)
		var r=ResourceLoader.load(src,"Resource",ResourceLoader.CACHE_MODE_IGNORE)
		if key.length()!=64 or info.is_empty() or FileAccess.get_file_as_string(src+".sha256").strip_edges()!=info.sha256 or r==null or r.get_meta("version",-1)!=bake.VERSION or r.get_meta("key","")!=key or r.get_meta("source","")!=building_source or not r.get_meta("payload",null) is Dictionary or not _copy(src,stage,"buildings/"+file,manifest):fail("stale/damaged standard building pack "+file);return
		building_count+=1
	if building_count==0:fail("no exact standard building packs");return
	if physical in ["1","preview","android_preview","android_portable","windows_portable"]:
		# Exact source-only author identity, actual closed native reports and
		# separately approved host/certificate bytes all required. Failure
		# leaves only an unsigned disposable .staging directory; no export.
		if source_commit.is_empty() or manifest.regions.size()!=6 or not manifest.regions.has_all(["lantern","jade","bog","farm","dock","stump"]):fail("physical package requires complete exact final-source six-region stage");return
		if physical in ["1","android_portable","windows_portable"]:
			var standards=load("res://tools/land/standard_building_inventory.gd")
			var closed:Dictionary=standards.load_exact(manifest.profile,building_source)
			var report:Variant=JSON.parse_string(FileAccess.get_file_as_string("user://world_stream_host_native_acceptance.log"))
			if closed.is_empty() or not standards.artifact_set_ok(closed.record,manifest.artifacts) or not report is Dictionary or report.get("source_commit")!=source_commit or report.get("standard_building_inventory_sha256")!=closed.sha256:fail("exact observed standard assembly inventory or native report binding refused");return
			manifest["standard_building_inventory"]={"schema":1,"native_record_sha256":closed.sha256,"count":closed.record.packs.size()}
			manifest.author_tools["res://tools/land/standard_building_inventory.gd"]=FileAccess.get_sha256("res://tools/land/standard_building_inventory.gd")
		elif building_count!=69:fail("legacy preview requires original 69 standard assembly packs");return
		for path in ["res://tools/land/shipped_physical_owners.gd","res://tools/land/shipped_terrain_stream.gd","res://tools/land/shipped_cave_artifact.gd","res://tools/land/shipped_building_proxies.gd","res://tools/land/shipped_building_certificate.gd"]:
			var hash=FileAccess.get_sha256(path)
			if hash.length()!=64:fail("physical author source identity missing "+path);return
			manifest.author_tools[path]=hash
		if physical in ["android_portable","windows_portable"]:
			var platform:String="android" if physical=="android_portable" else "windows"
			var author_path:String="res://tools/land/shipped_"+platform+"_portable.gd"
			var scope_path:String="res://scripts/world/"+platform+"_portable_stream_scope.gd"
			for path in [author_path,scope_path]:
				var hash=FileAccess.get_sha256(path)
				if hash.length()!=64:fail("typed portable source identity missing "+path);return
				manifest.author_tools[path]=hash
			var author=load(author_path).new()
			if not author.add_to_manifest(manifest,stage,_copy):fail("same-source native reference portable author rejected");return
			if not manifest.has(platform+"_portable_stream") or manifest.has("physical_stream_profile"):fail("invalid target-only portable profile");return
		elif physical=="android_preview":
			var author_path="res://tools/land/shipped_android_preview.gd"
			var scope_path="res://scripts/world/android_preview_scope.gd"
			for path in [author_path,scope_path]:
				var hash=FileAccess.get_sha256(path)
				if hash.length()!=64:fail("Android preview source identity missing "+path);return
				manifest.author_tools[path]=hash
			var preview_writer=load(author_path).new()
			if not preview_writer.add_to_manifest(manifest,stage,_copy):fail("Android same-source mobile Linux reference author rejected");return
			if not manifest.has("android_physical_preview") or manifest.has("physical_stream_profile"):fail("invalid provisional Android-only preview profile");return
		elif physical=="preview":
			var author_path="res://tools/land/shipped_windows_preview.gd"
			var scope_path="res://scripts/world/windows_preview_scope.gd"
			for path in [author_path,scope_path]:
				var hash=FileAccess.get_sha256(path)
				if hash.length()!=64:fail("Windows preview source identity missing "+path);return
				manifest.author_tools[path]=hash
			var preview_writer=load(author_path).new()
			if not preview_writer.add_to_manifest(manifest,stage,_copy,String(args.get("windows_preview_delta","")),String(args.get("windows_preview_delta_sha256",""))):fail("Windows physical preview reference/source-delta author stage rejected");return
			if not manifest.has("windows_physical_preview") or manifest.has("physical_stream_profile"):fail("invalid Windows-only preview profile");return
		else:
			var physical_writer=load("res://tools/land/shipped_physical_owners.gd").new()
			if not physical_writer.add_if_requested(true,manifest,stage,_copy):fail("actual joint physical owner/certificate author stage rejected");return
			if not manifest.has("physical_stream_profile"):fail("missing final physical profile");return
	var mpath=stage.path_join("manifest.json")
	if not _write(mpath,JSON.stringify(manifest,"  ",true,physical!="0").to_utf8_buffer()):fail("manifest write");return
	var digest=FileAccess.get_sha256(mpath)
	if digest.length()!=64 or not _write(stage.path_join("signature.gd"),("extends RefCounted\nconst MANIFEST_SHA=\""+digest+"\"\n").to_utf8_buffer()):fail("compiled signature source write");return
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(stage),ProjectSettings.globalize_path(out))!=OK:fail("atomic stage publish");return
	print("PACKAGE_STAGE_OK target=",target," version=",manifest.profile.game_version," regions=",manifest.regions.size()," buildings=",building_count," artifacts=",manifest.artifacts.size()," imported_payloads=",imports.size()," physical_stream=",physical," manifest_sha=",digest," building_source=",building_source," region_identity_schema=",cache.SCHEMA," out=",out)
	quit(0)

