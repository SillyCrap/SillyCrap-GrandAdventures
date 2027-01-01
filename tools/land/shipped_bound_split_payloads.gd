extends RefCounted
## Source-author-only closed split/footprint inventory. This cannot certify
## a host or sign a package. The existing physical owner author must first
## independently approve and verify the real native host certificate scope.
const DATA=preload("res://scripts/land/bound_slope_data.gd")
const INVENTORY=preload("res://tools/land/bound_slope_inventory.gd")
const INDEX=preload("res://scripts/land/slope_scatter_index.gd")
const FINE=preload("res://scripts/visual/how_fine.gd")
const SPLIT=preload("res://scripts/land/slope_split_reader.gd")
const PREP=preload("res://scripts/land/high_prepared_generation.gd")
const REPORT="user://world_stream_host_native_acceptance.log"
const OWNERS=["lower","high"]

static func _info(path:String)->Dictionary:
	var size:=SPLIT.file_size(path);var digest:=FileAccess.get_sha256(path)
	return {"sha256":digest,"bytes":size} if size>0 and SPLIT.hash_ok(digest) else {}

## Native source identity is independently checked at author time; no host
## certificate is implied by successfully reading exact original assets.
static func audit_owner(owner:String)->Dictionary:
	if not OS.is_debug_build() or OS.has_feature("template") or owner not in OWNERS:return {}
	var collected:=INVENTORY.collect(owner)
	if collected.is_empty() or collected.actual_native_host_verified!=false:return {}
	var record:Dictionary=collected.record
	var data=DATA.open_bound_data(owner,record,collected.artifacts,record.source_sha)
	if data==null:return {}
	var author_path:="user://scope-bound-"+("mobile" if FINE.lite else "v2")+"-"+owner+"-scatter.res"
	var rel:="terrain_split/"+owner+"/scatter_footprints.res"
	var info:=_info(author_path)
	if info.is_empty():return {}
	var index=INDEX.new()
	if not index.open(data._split,record.split_index_sha,author_path,info.sha256):return {}
	var r=ResourceLoader.load(author_path,"Resource",ResourceLoader.CACHE_MODE_IGNORE)
	var meta:Dictionary=r.get_meta("slope_scatter_footprints",{}) if r!=null else {}
	var identity:=INDEX.native_identity()
	if identity.is_empty() or meta.get("native_identity",{})!=identity or index.row_ids().is_empty():return {}
	var footprint={"path":rel,"sha256":info.sha256,"bytes":info.bytes,"native_identity":identity,"row_count":index.row_ids().size()}
	var plan:Dictionary=data._split.manifest()
	if not plan.get("dependency_sha256") is Dictionary or plan.dependency_sha256.is_empty():return {}
	for path in plan.dependency_sha256:
		# A protected source proof may refer to project source/import
		# dependencies, never a mutable user data directory.
		if not path is String or not path.begins_with("res://") or path.contains("..") or not SPLIT.hash_ok(plan.dependency_sha256[path]):return {}
	var dependency={"source_path":plan.source_path,"source_sha":plan.source_sha,"source_bytes":plan.source_bytes,"generation":plan.generation,"dependency_sha256":plan.dependency_sha256.duplicate(true)}
	return {"record":record,"footprint":footprint,"dependency":dependency,"artifacts":collected.artifacts,"footprint_source":author_path,"actual_native_host_verified":false}

## Both records are closed, exact and independently audited; no caller
## can map another owner's source or add path/row aliases.
static func audit_scope(scope:Dictionary)->Dictionary:
	var payloads=scope.get("split_payloads")
	var footprints=scope.get("split_scatter_footprints")
	var dependencies=scope.get("split_dependencies")
	if not payloads is Dictionary or not footprints is Dictionary or not dependencies is Dictionary or payloads.size()!=2 or footprints.size()!=2 or dependencies.size()!=2 or not payloads.has_all(OWNERS) or not footprints.has_all(OWNERS) or not dependencies.has_all(OWNERS):return {}
	var out:Dictionary={}
	for owner in OWNERS:
		var actual:=audit_owner(owner)
		if actual.is_empty() or payloads[owner]!=actual.record or footprints[owner]!=actual.footprint or dependencies[owner]!=actual.dependency:return {}
		out[owner]=actual
	return out

## Called only *after* existing shipped_terrain_stream._cert_ok has passed
## and its report has been independently approved by the operator. This
## author repeats the essential provenance checks; it never promotes a
## false draft, invents a certificate, or writes the compiled signature.
static func add_to_manifest(manifest:Dictionary,stage:String,copy_exact:Callable,certificate:Dictionary)->Dictionary:
	if OS.has_feature("template") or not copy_exact.is_valid() or not manifest.get("artifacts") is Dictionary or not manifest.get("profile") is Dictionary:return {}
	if certificate.get("schema")!=1 or certificate.get("actual_native_host_verified")!=true or certificate.get("source_commit")!=manifest.get("source_commit") or certificate.get("engine_hash")!=Engine.get_version_info().hash:return {}
	if not certificate.get("scope") is Dictionary or not certificate.get("profile") is Dictionary or not SPLIT.hash_ok(certificate.get("native_report_sha","")) or FileAccess.get_sha256(REPORT)!=certificate.native_report_sha:return {}
	var cprofile:Dictionary=certificate.profile;var mprofile:Dictionary=manifest.profile
	for value in ["os","lite","plain","handheld"]:
		if not cprofile.has(value) or not mprofile.has(value) or cprofile[value]!=mprofile[value]:return {}
	if cprofile.lite!=FINE.lite or cprofile.plain!=FINE.plain_materials() or cprofile.handheld!=FINE.handheld:return {}
	var scope:Dictionary=certificate.scope;var audited:=audit_scope(scope)
	if audited.is_empty():return {}
	var expected:Dictionary={}
	for owner in OWNERS:
		var actual:Dictionary=audited[owner]
		for rel in actual.artifacts:
			if rel=="terrain_stream/high_prepared.res":
				# Existing original terrain author owns this exact file.
				if manifest.artifacts.get(rel,{})!=actual.artifacts[rel]:return {}
				continue
			if expected.has(rel) or manifest.artifacts.has(rel):return {}
			expected[rel]={"info":actual.artifacts[rel],"src":DATA.ROOT+rel}
		var fp:Dictionary=actual.footprint
		if expected.has(fp.path) or manifest.artifacts.has(fp.path):return {}
		expected[fp.path]={"info":{"sha256":fp.sha256,"bytes":fp.bytes},"src":actual.footprint_source}
	for rel in manifest.artifacts:
		if rel is String and rel.begins_with("terrain_split/"):return {}
	var paths:=expected.keys();paths.sort()
	for rel in paths:
		var row:Dictionary=expected[rel]
		if _info(row.src)!=row.info or not copy_exact.call(row.src,stage,rel,manifest) or manifest.artifacts.get(rel,{})!=row.info:return {}
	return {"schema":1,"scope_digest":PREP._hash([scope.split_payloads,scope.split_scatter_footprints,scope.split_dependencies]),"artifacts":paths.size(),"source_author_only":true}
