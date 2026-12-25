extends RefCounted
## Source-only final author adapter. Requires explicit actual host owner
## certification and named actual owner keys; never scans a directory for
## assets to auto-enroll. Full standard packs must be in the same manifest.
const STREAM=preload("res://scripts/world/building_stream_owner.gd")
const BAKE=preload("res://scripts/buildings/assembly_bake.gd")
const MAKER=preload("res://scripts/buildings/building_maker.gd")
const FINE=preload("res://scripts/visual/how_fine.gd")
const PACKER=preload("res://tools/land/baked_cell_pack.gd")
func _hash_valid(s:String)->bool:
	if s.length()!=64:return false
	for c in s:
		if not c in "0123456789abcdef":return false
	return true
func _read(path:String,max_bytes:int)->Resource:
	if not FileAccess.file_exists(path) or not FileAccess.file_exists(path+".sha256"):return null
	var f=FileAccess.open(path,FileAccess.READ);var size=f.get_length();f.close()
	var side=FileAccess.open(path+".sha256",FileAccess.READ)
	if side.get_length()>128:return null
	var digest=side.get_as_text().strip_edges();side.close()
	if size<=0 or size>max_bytes or not _hash_valid(digest) or digest!=FileAccess.get_sha256(path):return null
	return ResourceLoader.load(path,"Resource",ResourceLoader.CACHE_MODE_IGNORE)
func _stable_descriptors(rows:Array)->Array:
	var stable=[]
	for raw in rows:
		if not raw is Dictionary:return []
		var row=raw.duplicate(true)
		if str(row.get("surface_name","")).begins_with("own:"):row["surface_name"]="own:source_material"
		stable.append(row)
	return stable
func inspect(key:String,full:Resource,proxy:Resource,source:String)->Dictionary:
	if OS.has_feature("template") or not _hash_valid(key) or not _hash_valid(source) or full==null or proxy==null:return {}
	if full.get_meta("version",-1)!=BAKE.VERSION or proxy.get_meta("version",-1)!=STREAM.VERSION or full.get_meta("source","")!=source or proxy.get_meta("source","")!=source or full.get_meta("key","")!=key or proxy.get_meta("key","")!=key:return {}
	var payload=full.get_meta("payload",{})
	var far=proxy.get_meta("far",{})
	var bytes=proxy.get_meta("data",null)
	if not payload is Dictionary or not payload.get("far") is Dictionary or not far is Dictionary or not bytes is PackedByteArray:return {}
	if not far.get("mesh") is ArrayMesh or not payload.far.get("mesh") is ArrayMesh or not far.get("materials") is Array or not payload.far.get("materials") is Array:return {}
	# Compare the actual stored native Far arrays/material labels before unpack
	# rebinds process-local imported material IDs. No geometry-only substitute.
	if not PACKER.new().exact_mesh(far.mesh,payload.far.mesh) or _stable_descriptors(far.materials)!=_stable_descriptors(payload.far.materials):return {}
	var row=bytes_to_var(bytes)
	if not row is Dictionary or not BAKE.pure(row) or not row.get("meta") is Dictionary or not row.get("bounds") is AABB:return {}
	var decoded=BAKE._unpack(payload,MAKER._bake_materials)
	if decoded.is_empty() or not STREAM._eligible(decoded.order,decoded.built):return {}
	var expected=STREAM._meta(decoded.order,decoded.built)
	var shapes=decoded.built.solids.size()+decoded.built.ramps.size()+decoded.built.hulls.size()
	if row.meta!=expected or row.bounds!=STREAM._bounds(decoded.built) or int(row.get("shapes",-1))!=shapes:return {}
	var rebound=STREAM._decode_proxy(key,proxy)
	if rebound.is_empty() or rebound.bounds!=row.bounds or rebound.meta!=expected:return {}
	# Exact native post-rebind channels; original material paths are preserved.
	for i in rebound.far.get_surface_count():
		var mesh=rebound.far;var other=decoded.built.far
		if mesh.surface_get_arrays(i)!=other.surface_get_arrays(i) or mesh.surface_get_format(i)!=other.surface_get_format(i):return {}
		var a=mesh.surface_get_material(i);var b=other.surface_get_material(i)
		if a!=b and (a==null or b==null or a.resource_path!=b.resource_path or a.resource_name!=b.resource_name or a.get_class()!=b.get_class()):return {}
	var box=row.bounds
	return {"key":key,"source":source,"proxy_version":STREAM.VERSION,"full_version":BAKE.VERSION,"bounds":[box.position.x,box.position.y,box.position.z,box.size.x,box.size.y,box.size.z],"shapes":shapes,"triangles":[expected.triangles.x,expected.triangles.y],"artifact":"building_proxies/"+key+".res","full_artifact":"buildings/"+key+".res"}
func add_to_manifest(manifest:Dictionary,stage:String,certified_rows:Dictionary,copy_exact:Callable,host_certified:bool,expanded_admission:bool)->bool:
	if OS.has_feature("template") or not host_certified or not expanded_admission or certified_rows.is_empty() or not copy_exact.is_valid() or not manifest.get("artifacts") is Dictionary or not manifest.get("profile") is Dictionary:return false
	var profile=manifest.profile
	if not profile.get("os","") in ["Linux","Windows"] or profile.get("lite")!=FINE.lite or profile.get("plain")!=FINE.plain_materials() or int(profile.get("handheld",-999))!=FINE.handheld:return false
	if manifest.has("building_proxy_owners"):return false
	var source=BAKE.source_context()
	if not _hash_valid(source) or manifest.get("building_source","")!=source:return false
	var records={};var verified={}
	for owner in certified_rows:
		if not owner is String or owner.is_empty() or owner.contains(".."):return false
		if owner.contains("/"):
			var parts=owner.split("/",false)
			if parts.size()!=2 or not parts[0] in ["LanternTown","JadeValley","HoneyBog"] or parts[1].is_empty():return false
		var key=str(certified_rows[owner])
		if not _hash_valid(key):return false
		if not verified.has(key):
			var full_path=BAKE.path_for(key);var proxy_path=STREAM._proxy_path(key)
			var full_rel="buildings/"+key+".res";var proxy_rel="building_proxies/"+key+".res"
			var full_row=manifest.artifacts.get(full_rel,{})
			if not full_row is Dictionary or manifest.artifacts.has(proxy_rel) or full_row.get("sha256","")!=FileAccess.get_sha256(full_path) or FileAccess.get_sha256(stage.path_join(full_rel))!=full_row.sha256:return false
			var full=_read(full_path,BAKE.MAX_PACK);var proxy=_read(proxy_path,STREAM.MAX_PROXY)
			var row=inspect(key,full,proxy,source)
			if row.is_empty():return false
			verified[key]=row
		records[owner]=verified[key].duplicate(true)
	for key in verified:
		var row=verified[key];var src=STREAM._proxy_path(key)
		if not copy_exact.call(src,stage,row.artifact,manifest):return false
		if manifest.artifacts.get(row.artifact,{}).get("sha256","")!=FileAccess.get_sha256(src):return false
	manifest["building_proxy_owners"]={"host_certified":true,"expanded_admission":true,"host_contract":"swept_xyz_and_explicit_destination_v1","owners":records,"author_source_sha":FileAccess.get_sha256("res://tools/land/shipped_building_proxies.gd"),"owner_source_sha":FileAccess.get_sha256("res://scripts/world/building_stream_owner.gd")}
	return true
