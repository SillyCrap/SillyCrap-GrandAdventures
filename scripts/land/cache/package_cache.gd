extends RefCounted
## Read-only, opt-in packed artifact access. A package-authored compiled
## signature is outside any user-editable data folder. No user:// paths,
## source writes, default enable, or native route certificate are implied.
const ROOT="res://assets/prebaked_cache/"
const MANIFEST=ROOT+"manifest.json"
const SIGNATURE=ROOT+"signature.gd"
const SCHEMA=1
const MAX_MANIFEST=4*1024*1024
var _manifest:Dictionary={}
var _validated:Dictionary={}
var _artifact_lock:=Mutex.new()
# Native headless release smoke only. The actual decoded-success key
# census is separate from the artifact SHA allowlist (which may validate
# cold full pack bytes without decoding them). No records in normal play.
var _smoke_census_enabled:=OS.has_feature("template") and not OS.is_debug_build() and DisplayServer.get_name()=="headless" and "--cache-release-smoke" in OS.get_cmdline_user_args()
var _smoke_building_reads:Dictionary={}
var error:=""
static var _shared_gate
static var _shared_key:Array=[]
static var _shared_lock:=Mutex.new()
static var _auto_checked:=false
static var _auto_requested:=false
static var _startup_fallback_reported:=false
# Describes why automatic admission was not requested; does not request or
# open a package and never reads outside the compiled resource tree.
static func request_absence_reason()->String:
	if not OS.has_feature("template"):return "source runtime does not require a packaged cache"
	if not FileAccess.file_exists("res://project.binary"):return "packed project missing"
	if not FileAccess.file_exists(MANIFEST):return "embedded manifest missing"
	if not ResourceLoader.exists(SIGNATURE):return "compiled signature missing"
	return "embedded package not requested"
# Main calls once on its ordinary-startup path, never for every cell/read.
static func report_startup_fallback(reason:String)->void:
	if _startup_fallback_reported:return
	_startup_fallback_reported=true
	print("WORLD STREAM STARTUP OFF: ",reason,"; ordinary startup path")
static func requested()->bool:
	if "--packaged-cache-proof" in OS.get_cmdline_user_args():return true
	# Normal exported release tries only an embedded candidate. No source
	# checkout / user:// manifest or cache can opt a game in by itself.
	if not OS.has_feature("template"):return false
	if not _auto_checked:
		_auto_requested=FileAccess.file_exists("res://project.binary") and FileAccess.file_exists(MANIFEST) and ResourceLoader.exists(SIGNATURE)
		_auto_checked=true
	return _auto_requested
static func shared(lite:bool,plain:bool,handheld:int):
	if not requested():return null
	var probe=OS.is_debug_build() and "--packaged-cache-editor-qa" in OS.get_cmdline_user_args()
	var key=[lite,plain,handheld,probe]
	_shared_lock.lock()
	if _shared_gate==null or _shared_key!=key:
		_shared_key=key
		_shared_gate=load("res://scripts/land/cache/package_cache.gd").new()
		_shared_gate.open(lite,plain,handheld,probe)
	var chosen=_shared_gate if _shared_gate.ready() else null
	_shared_lock.unlock()
	return chosen
# A diagnostic-only snapshot of the exact shared open that just failed.
# Another profile may have replaced the gate; do not attribute its failure
# to this caller. No verification or cache selection is retriggered.
static func shared_rejection_reason(lite:bool,plain:bool,handheld:int)->String:
	var probe=OS.is_debug_build() and "--packaged-cache-editor-qa" in OS.get_cmdline_user_args()
	var reason:="immutable package gate rejected"
	_shared_lock.lock()
	if _shared_gate!=null and _shared_key==[lite,plain,handheld,probe] and not _shared_gate.ready() and not _shared_gate.error.is_empty():
		reason=_shared_gate.error
	_shared_lock.unlock()
	return reason
func _reject(reason:String)->bool:
	_manifest.clear();_validated.clear();_smoke_building_reads.clear();error=reason
	return false
func _length(path:String)->int:
	var f=FileAccess.open(path,FileAccess.READ)
	if f==null:return -1
	var n=f.get_length();f.close();return n
func _relative(path:String)->bool:
	return not path.is_empty() and not path.begins_with("/") and not path.contains("..") and not path.contains(":") and not path.contains("\\")
func _hash_valid(value)->bool:
	if not value is String or value.length()!=64:return false
	for c in value:
		if not c in "0123456789abcdef":return false
	return true
func _verify(path:String,row:Dictionary)->bool:
	if not _hash_valid(row.get("sha256")) or not row.get("bytes") is float and not row.get("bytes") is int:return false
	var n=int(row.bytes)
	if n<=0 or _length(path)!=n:return false
	return FileAccess.get_sha256(path)==row.sha256
func open(lite:bool,plain:bool,handheld:int,allow_editor_probe:=false)->bool:
	_manifest.clear();_validated.clear();_smoke_building_reads.clear();error=""
	if not requested():return _reject("not requested")
	if not FileAccess.file_exists("res://project.binary") or not OS.has_feature("template") and not allow_editor_probe:return _reject("not an actual packed runtime")
	if not ResourceLoader.exists(SIGNATURE) or _length(MANIFEST)<=0 or _length(MANIFEST)>MAX_MANIFEST:return _reject("missing packaged manifest/signature")
	var signature=load(SIGNATURE)
	if not signature is Script:return _reject("invalid compiled signature")
	var expected=signature.get_script_constant_map().get("MANIFEST_SHA","")
	if not _hash_valid(expected) or FileAccess.get_sha256(MANIFEST)!=expected:return _reject("manifest digest mismatch")
	var data=JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	if not data is Dictionary or int(data.get("schema",-1))!=SCHEMA or not data.get("profile") is Dictionary or not data.get("artifacts") is Dictionary or not data.get("imports") is Dictionary or not data.get("regions") is Dictionary:return _reject("manifest schema")
	var ver=Engine.get_version_info();var profile=data.profile
	if profile.get("engine_hash")!=ver.hash or profile.get("engine_string")!=ver.string or profile.get("game_version")!=str(ProjectSettings.get_setting("application/config/version","")) or profile.get("os")!=OS.get_name() or not OS.has_feature(str(profile.get("arch",""))):return _reject("engine/platform profile mismatch")
	if profile.get("lite")!=lite or profile.get("plain")!=plain or int(profile.get("handheld",-999))!=handheld:return _reject("quality profile mismatch")
	if not profile.get("features",[]) is Array:return _reject("invalid export features")
	for feature in profile.get("features",[]):
		if not feature is String or not OS.has_feature(feature):return _reject("export feature mismatch")
	if not _hash_valid(data.get("building_source","")) or data.imports.is_empty() or not data.get("lower") is Dictionary:return _reject("source/identity manifest incomplete")
	for region in data.regions:
		if not region is String or not _relative(region) or "/" in region:return _reject("invalid region name")
		var rec=data.regions[region]
		if not rec is Dictionary or not rec.has_all(["context","source_sha","generation","cells"]) or not rec.context is Dictionary or not _hash_valid(rec.source_sha) or not rec.generation is String or int(rec.cells)<=0:return _reject("invalid region record")
		var c=rec.context
		if not c.has_all(["schema","region","planned_sha","source","quality_lite","quality_handheld","live_plan_required","water_features_preserved","rivers","roads","bridges","caves"]) or c.region!=region or not _hash_valid(c.planned_sha) or not c.source is Dictionary or not c.source.has_all(["schema","engine","engine_hash","scripts_sha","script_count","lower_sha"]) or not _hash_valid(c.source.scripts_sha) or c.source.engine_hash!=profile.engine_hash or c.source.engine!=profile.engine_string or not _hash_valid(c.source.lower_sha):return _reject("invalid region source context")
	for rel in data.artifacts:
		if not rel is String or not _relative(rel) or not data.artifacts[rel] is Dictionary or not _hash_valid(data.artifacts[rel].get("sha256")):return _reject("invalid artifact allowlist")
	for path in data.imports:
		if not path is String or not path.begins_with("res://.godot/imported/") or not _relative(path.trim_prefix("res://.godot/imported/")) or not data.imports[path] is Dictionary or not _verify(path,data.imports[path]):return _reject("actual imported payload identity mismatch")
	_manifest=data
	return true
func ready()->bool:return not _manifest.is_empty()
func building_source()->String:return str(_manifest.get("building_source",""))
func artifact_path(relative:String)->String:
	if not ready() or not _relative(relative) or not _manifest.artifacts.has(relative):return ""
	var path=ROOT+relative
	_artifact_lock.lock()
	var valid=_validated.has(relative)
	if not valid:
		valid=_verify(path,_manifest.artifacts[relative])
		if valid:_validated[relative]=true
	_artifact_lock.unlock()
	return path if valid else ""
func load_artifact(relative:String)->Resource:
	var path=artifact_path(relative)
	return null if path.is_empty() else ResourceLoader.load(path,"Resource",ResourceLoader.CACHE_MODE_IGNORE)
func source_info(region:String)->Dictionary:
	if not ready() or not _manifest.regions.has(region):return {}
	var context=_manifest.regions[region].get("context",{})
	var lower=_manifest.get("lower",{})
	if not lower is Dictionary or not _verify("res://assets/land/lower_slopes.res",lower):return {}
	var source=context.get("source",{})
	if not source is Dictionary or source.get("lower_sha")!=lower.sha256 or not _hash_valid(source.get("scripts_sha","")):return {}
	# JSON numeric types are normalized for the original native hash contract.
	return {"schema":int(source.schema),"engine":str(source.engine),"engine_hash":str(source.engine_hash),"scripts_sha":str(source.scripts_sha),"script_count":int(source.script_count),"lower_sha":str(source.lower_sha)}
func _context_matches(context:Dictionary,expected:Dictionary)->bool:
	for key in ["schema","region","planned_sha","quality_lite","quality_handheld","live_plan_required","water_features_preserved","rivers","roads","bridges","caves"]:
		if not context.has(key) or not expected.has(key) or context[key]!=expected[key]:return false
	var a=context.get("source",{});var b=expected.get("source",{})
	for key in ["schema","engine","engine_hash","scripts_sha","script_count","lower_sha"]:
		if not a.has(key) or not b.has(key) or a[key]!=b[key]:return false
	return true
func header_index(region:String,live_context:Dictionary)->Dictionary:
	if source_info(region).is_empty() or not _manifest.regions.has(region):return {}
	var rec=_manifest.regions[region]
	if not _context_matches(live_context,rec.get("context",{})):return {}
	var prefix="regions/"+region+"/"
	var index=load_artifact(prefix+"index.res")
	var plan=index.get_meta("pack_index",{}) if index else {}
	if not plan is Dictionary or int(plan.get("schema",-1))!=1 or plan.get("source_sha","")!=rec.source_sha or plan.get("generation","")!=rec.generation or plan.get("native_route_certificate",true) or plan.get("admission_owner_verified",true):return {}
	if not plan.has_all(["rows","grid_keys","header_path","header_sha256","header_size_bytes"]) or not plan.rows is Array or plan.rows.size()!=int(rec.cells) or not plan.grid_keys is PackedStringArray or plan.grid_keys.size()!=plan.rows.size():return {}
	if plan.get("header_path")!="header.res":return {}
	var hrel=prefix+"header.res"
	if not _manifest.artifacts.has(hrel) or _manifest.artifacts[hrel].sha256!=plan.header_sha256 or int(_manifest.artifacts[hrel].bytes)!=plan.header_size_bytes:return {}
	var h=load_artifact(hrel)
	if h==null or h.get_meta("schema",-1)!=1 or h.get_meta("source_sha","")!=rec.source_sha:return {}
	var header=h.get_meta("header",{})
	if not header is Dictionary or not header.has_all(["w","d","from","step","h","lies","maps","order","notes","strewn"]) or not header.notes is Dictionary or not header.notes.get("context") is Dictionary or not header.lies is Dictionary or not header.maps is Dictionary or not header.strewn is Dictionary or not _context_matches(live_context,header.notes.context):return {}
	var seen:={}
	for i in plan.rows.size():
		var row=plan.rows[i]
		if not row is Dictionary or not row.has_all(["shape_index","key","path","bounds","sha256","size_bytes","near_surfaces","plain_surfaces"]) or row.shape_index!=i or row.key!=plan.grid_keys[i] or seen.has(row.key) or not row.path is String or not row.path.is_valid_filename() or not row.bounds is AABB:return {}
		seen[row.key]=true
		var rel=prefix+row.path
		if not _manifest.artifacts.has(rel) or _manifest.artifacts[rel].sha256!=row.sha256 or int(_manifest.artifacts[rel].bytes)!=row.size_bytes:return {}
	return {"region":region,"index":plan,"header":header}
func region_cell(opened:Dictionary,i:int)->Array:
	if opened.is_empty() or not opened.has_all(["region","index","header"]) or i<0 or i>=opened.index.rows.size():return []
	var row=opened.index.rows[i]
	var res=load_artifact("regions/"+opened.region+"/"+row.path)
	if res==null or res.get_meta("schema",-1)!=1 or res.get_meta("source_sha","")!=opened.index.source_sha or res.get_meta("key","")!=row.key or res.get_meta("shape_index",-1)!=i:return []
	var near=res.get_meta("near",null);var plain=res.get_meta("plain",null)
	if not near is ArrayMesh or not plain is ArrayMesh or near.get_surface_count()!=row.near_surfaces or plain.get_surface_count()!=row.plain_surfaces or near.get_aabb().merge(plain.get_aabb())!=row.bounds:return []
	return [near,plain]
func building_payload(key:String,version:int,source:String)->Dictionary:
	if not ready() or not _hash_valid(key) or not _hash_valid(source) or source!=_manifest.get("building_source",""):return {}
	var res=load_artifact("buildings/"+key+".res")
	if res==null or res.get_meta("version",-1)!=version or res.get_meta("key","")!=key or res.get_meta("source","")!=source:return {}
	var payload=res.get_meta("payload",{})
	if not payload is Dictionary:return {}
	if _smoke_census_enabled and not payload.is_empty():
		_artifact_lock.lock()
		_smoke_building_reads[key]=int(_smoke_building_reads.get(key,0))+1
		_artifact_lock.unlock()
	return payload
func smoke_building_reads()->Dictionary:
	if not _smoke_census_enabled:return {}
	_artifact_lock.lock()
	var out=_smoke_building_reads.duplicate()
	_artifact_lock.unlock()
	return out

