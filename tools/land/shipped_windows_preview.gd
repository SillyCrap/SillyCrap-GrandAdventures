extends RefCounted
## Source-only author for a Windows *hardware preview*, never a native
## Windows certificate. Reuses unchanged, independently approved Linux
## evidence only after a separately reviewed exact source-delta audit.
const PHYSICAL=preload("res://tools/land/shipped_physical_owners.gd")
const TERRAIN=preload("res://tools/land/shipped_terrain_stream.gd")
const BUILDINGS=preload("res://tools/land/shipped_building_certificate.gd")
const MARKER="windows_physical_preview"
const CONTRACT="windows_x86_64_full_desktop_hardware_preview_v1"
const REFERENCE_BLOCKS=["terrain_stream","physical_stream_profile","building_proxy_owners","cave_owners"]
const SPEC_FIELDS=["schema","root_reviewed","reference_source_commit","target_source_commit","reference_host_sha","reference_building_sha","reference_runtime_rows","changed_files"]
# Geometry, original asset, shader, building or placement changes are not
# a portable reference delta. Only exact preview infrastructure is allowed.
const RUNTIME_PATHS=["scripts/main.gd","scripts/world/verified_world_stream_package.gd","scripts/world/windows_preview_scope.gd"]
const AUTHOR_PATHS=["tools/land/prepare_shipped_cache.gd","tools/land/shipped_windows_preview.gd"]

func _hex(value:Variant,n:int=64)->bool:
	if not value is String or value.length()!=n:return false
	for ch in value:
		if not ch in "0123456789abcdef":return false
	return true

func _allowed(path:String)->bool:
	if path in RUNTIME_PATHS or path in AUTHOR_PATHS:return true
	# Source-only tests/docs/launcher are never provider or game geometry.
	return path.begins_with("tests/windows_preview") and path.ends_with(".gd") or path.begins_with("tests/windows_physical_preview") and path.ends_with(".gd") or path.begins_with("docs/windows-physical-preview") and path.ends_with(".md") or path=="tools/windows-physical-preview.cmd"

func _relative(path:Variant)->bool:
	return path is String and not path.is_empty() and not path.begins_with("/") and not path.contains("..") and not path.contains(":") and not path.contains("\\")

func _runtime_paths(folder:String,output:Array[String])->bool:
	var dir=DirAccess.open(folder)
	if dir==null:return false
	for n in dir.get_directories():
		if not n.begins_with(".") and not _runtime_paths(folder.path_join(n),output):return false
	for n in dir.get_files():
		if n.ends_with(".gd"):output.append(folder.path_join(n))
	return true

func _reference_rows(rows:Variant)->Dictionary:
	var result={}
	if not rows is Array or rows.is_empty():return {}
	var prior=""
	for item in rows:
		if not item is Array or item.size()!=2 or not _relative(item[0]) or not item[0].begins_with("scripts/") or not item[0].ends_with(".gd") or not _hex(item[1]) or item[0]<=prior:return {}
		result[item[0]]=item[1];prior=item[0]
	return result

func _actual_runtime()->Dictionary:
	var paths:Array[String]=[]
	if not _runtime_paths("res://scripts",paths):return {}
	var result={}
	for path in paths:
		var digest=FileAccess.get_sha256(path)
		if not _hex(digest):return {}
		result[path.trim_prefix("res://")]=digest
	return result

func _audit_delta(spec:Variant,target:String,actual:Dictionary)->bool:
	if not spec is Dictionary or spec.size()!=SPEC_FIELDS.size() or not spec.has_all(SPEC_FIELDS):return false
	if not (spec.schema is int or spec.schema is float) or float(spec.schema)!=1.0 or spec.root_reviewed!=true or not spec.root_reviewed is bool:return false
	if not _hex(target,40) or spec.target_source_commit!=target or not _hex(spec.reference_source_commit,40) or spec.reference_source_commit==target or not _hex(spec.reference_host_sha) or not _hex(spec.reference_building_sha):return false
	var prior=_reference_rows(spec.reference_runtime_rows)
	if prior.is_empty() or actual.is_empty() or not spec.changed_files is Array or spec.changed_files.is_empty():return false
	var changes={}
	for row in spec.changed_files:
		if not row is Dictionary or row.size()!=3 or not row.has_all(["path","reference_sha256","target_sha256"]) or not _relative(row.path) or not _allowed(row.path) or changes.has(row.path):return false
		if not row.reference_sha256 is String or not row.reference_sha256.is_empty() and not _hex(row.reference_sha256) or not _hex(row.target_sha256) or row.reference_sha256==row.target_sha256:return false
		if FileAccess.get_sha256("res://"+row.path)!=row.target_sha256:return false
		changes[row.path]=row
		if row.path.begins_with("scripts/") and (prior.get(row.path,"")!=row.reference_sha256 or actual.get(row.path,"")!=row.target_sha256):return false
	# Derive complete runtime source delta independently, not only the
	# author-provided changed-path claims. No deletions or geometry paths.
	for path in prior:
		if not actual.has(path):return false
		if prior[path]!=actual[path] and not changes.has(path):return false
	for path in actual:
		if not prior.has(path) and not changes.has(path):return false
	# Subsequent releases may have exactly the same runtime as the independently
	# reviewed Linux reference. The signed preview still uses a distinct target
	# commit and exact platform payload. Permit an explicitly reviewed author-
	# only successor when every runtime script is byte-identical, not a forged
	# replay of the original first-installation delta.
	if prior==actual:
		if not changes.has("tools/land/shipped_windows_preview.gd"):return false
		for path in changes:
			if path.begins_with("scripts/"):return false
		return true
	for path in RUNTIME_PATHS+AUTHOR_PATHS:
		if not changes.has(path):return false
	return true

func _review_spec(path:String,approved_sha:String,target:String)->Dictionary:
	if not path.begins_with("user://windows_preview_review/") or path.contains("..") or not _hex(approved_sha):return {}
	var f=FileAccess.open(path,FileAccess.READ)
	if f==null:return {}
	var length=f.get_length()
	if length<=0 or length>1024*1024:f.close();return {}
	var raw=f.get_as_text();f.close()
	if FileAccess.get_sha256(path)!=approved_sha:return {}
	var spec=JSON.parse_string(raw)
	return spec if _audit_delta(spec,target,_actual_runtime()) else {}

func add_to_manifest(manifest:Dictionary,stage:String,copy_exact:Callable,spec_path:String,approved_sha:String)->bool:
	if OS.has_feature("template") or OS.get_name()!="Linux" or not copy_exact.is_valid() or manifest.has(MARKER):return false
	var target=manifest.get("profile",{})
	if not target is Dictionary or target.get("os")!="Windows" or target.get("arch")!="x86_64" or target.get("features")!=["windows"] or target.get("lite")!=false or target.get("plain")!=false or target.get("handheld")!=-1:return false
	var spec=_review_spec(spec_path,approved_sha,manifest.get("source_commit",""))
	if spec.is_empty():return false
	if FileAccess.get_sha256(TERRAIN.CERT)!=spec.reference_host_sha or FileAccess.get_sha256(BUILDINGS.CERT)!=spec.reference_building_sha:return false
	var h=ResourceLoader.load(TERRAIN.CERT,"Resource",ResourceLoader.CACHE_MODE_IGNORE)
	var b=ResourceLoader.load(BUILDINGS.CERT,"Resource",ResourceLoader.CACHE_MODE_IGNORE)
	if h==null or b==null:return false
	var host=h.get_meta("world_stream_host_certificate",{})
	var building=b.get_meta("building_proxy_host_certificate",{})
	if not host is Dictionary or not building is Dictionary or host.get("actual_native_host_verified")!=true or building.get("actual_native_host_verified")!=true or host.get("source_commit")!=spec.reference_source_commit or building.get("source_commit")!=spec.reference_source_commit:return false
	var profile=host.get("profile",{})
	if not profile is Dictionary or profile.get("os")!="Linux" or profile.get("features")!=[] or profile!=building.get("profile"):return false
	for key in ["engine_hash","engine_string","game_version","arch","lite","plain","handheld"]:
		if profile.get(key)!=target.get(key):return false
	# Original reference cert bytes and native report remain unchanged.
	# The strict original author validates a separate Linux-only view;
	# it never certifies the outer Windows target profile/source.
	var reference=manifest.duplicate(true)
	reference.profile=profile.duplicate(true)
	reference.source_commit=spec.reference_source_commit
	if not PHYSICAL.new().add_if_requested(true,reference,stage,copy_exact):return false
	var nested={"profile":profile.duplicate(true),"source_commit":spec.reference_source_commit}
	for key in REFERENCE_BLOCKS:
		if not reference.get(key) is Dictionary or manifest.has(key):return false
		nested[key]=reference[key].duplicate(true)
	manifest.artifacts=reference.artifacts
	var preview=load("res://scripts/world/windows_preview_scope.gd")
	if preview==null:return false
	var digest=preview.payload_digest(manifest)
	if not _hex(digest):return false
	manifest[MARKER]={"schema":1,"contract":CONTRACT,"native_windows_verified":false,"actual_native_host_verified":false,"source_commit":manifest.source_commit,"reference_source_commit":spec.reference_source_commit,"reference_host_sha":spec.reference_host_sha,"reference_building_sha":spec.reference_building_sha,"source_delta_digest":approved_sha,"target_payload_digest":digest,"linux_source_evidence":nested}
	# Same pure verifier as Windows runtime. An invalid preview stage stays
	# unsigned, not an accidental ordinary or native-certified package.
	return not preview.inspect(manifest).is_empty()

## v0.5.3 source-only Windows review: final loading-guard reference and Windows
## build share byte-identical runtime scripts. The target carries only this
## author note; the original strict reference/delta guards remain unchanged.
