extends RefCounted
## Offline BakedLand cell packaging + fail-closed lazy reader. No gameplay
## admission, no source mutation, no edits to authored .res or BakedLand.
const SCHEMA := 1
const HEADER_FIELDS := ["w","d","step","from","h","lies","maps","order","notes","strewn"]
const FLAGS := ResourceSaver.FLAG_COMPRESS | ResourceSaver.FLAG_BUNDLE_RESOURCES
const INDEX := "index.res"
const HEADER := "header.res"

var _manifest := {}
var manifest: Dictionary:
	get:
		return _manifest.duplicate(true)
var directory := ""
var read_cells := 0
var read_header := 0

func _file_size(path: String) -> int:
	var f := FileAccess.open(path, FileAccess.READ)
	return f.get_length() if f != null else -1

func _safe_output(path: String) -> bool:
	return (path.begins_with("res://assets/land/cell_packs/") or path.begins_with("user://land_cell_packs/")) and not ".." in path and not "\\" in path and not path.ends_with("/")

func _safe_child(name: String) -> bool:
	return not name.is_empty() and name == name.get_file() and not ".." in name and not "/" in name and not "\\" in name and name.get_extension() == "res"

func _sha_valid(sha: String) -> bool:
	return sha.length() == 64 and sha.is_valid_hex_number(false)

func _failure(reason: String, staging := "") -> Dictionary:
	# We only remove our own freshly created flat staging directory.
	if not staging.is_empty() and _safe_output(staging):
		var dir := DirAccess.open(staging)
		if dir != null:
			for file in dir.get_files():
				dir.remove(file)
			DirAccess.remove_absolute(ProjectSettings.globalize_path(staging))
	return {"ok":false,"error":reason}

func _stored_equal(a: Variant, b: Variant, seen := {}, depth := 0) -> bool:
	if typeof(a) != typeof(b) or depth > 48:
		return false
	if a is Resource:
		if not b is Resource or a.get_class() != b.get_class():
			return false
		if a == b:
			return true
		var key := "%d:%d" % [a.get_instance_id(),b.get_instance_id()]
		if seen.has(key):
			return true
		seen[key] = true
		if a is ArrayMesh:
			return _mesh_equal(a,b,seen,depth+1)
		# All persisted material/shader/texture/metadata properties; ignore only
		# serialization location/UID differences introduced by an independent pack.
		for p in a.get_property_list():
			var name_: String = p.name
			if not p.usage & PROPERTY_USAGE_STORAGE or name_ in ["resource_path","resource_scene_unique_id"]:
				continue
			if name_ == "script":
				var sa = a.get(name_)
				var sb = b.get(name_)
				if (sa == null) != (sb == null):
					return false
				if sa != null and sa.resource_path != sb.resource_path:
					return false
				continue
			if not _stored_equal(a.get(name_),b.get(name_),seen,depth+1):
				return false
		return true
	if a is Array:
		if a.size() != b.size():
			return false
		for i in a.size():
			if not _stored_equal(a[i],b[i],seen,depth+1):
				return false
		return true
	if a is Dictionary:
		if a.size() != b.size():
			return false
		for k in a:
			if k is Object or not b.has(k) or not _stored_equal(a[k],b[k],seen,depth+1):
				return false
		return true
	return a == b

func _mesh_equal(a: ArrayMesh, b: ArrayMesh, seen := {}, depth := 0) -> bool:
	if a.get_surface_count() != b.get_surface_count() or a.get_aabb() != b.get_aabb() or a.custom_aabb != b.custom_aabb or a.lightmap_size_hint != b.lightmap_size_hint:
		return false
	# ArrayMesh's actual persisted surface dictionaries include packed vertex/index
	# bytes and LOD index maps, even when the public API has no surface_get_lods().
	if a.resource_name != b.resource_name or a.resource_local_to_scene != b.resource_local_to_scene or a.get_meta_list() != b.get_meta_list() or not _stored_equal(a.get("_surfaces"),b.get("_surfaces"),seen,depth+1):
		return false
	for key in a.get_meta_list():
		if not _stored_equal(a.get_meta(key),b.get_meta(key),seen,depth+1):
			return false
	if a.get_blend_shape_count() != b.get_blend_shape_count() or a.blend_shape_mode != b.blend_shape_mode:
		return false
	for i in a.get_blend_shape_count():
		if a.get_blend_shape_name(i) != b.get_blend_shape_name(i):
			return false
	for s in a.get_surface_count():
		if a.surface_get_primitive_type(s) != b.surface_get_primitive_type(s) or a.surface_get_format(s) != b.surface_get_format(s) or a.surface_get_name(s) != b.surface_get_name(s) or a.surface_get_array_len(s) != b.surface_get_array_len(s) or a.surface_get_array_index_len(s) != b.surface_get_array_index_len(s):
			return false
		if not _stored_equal(a.surface_get_arrays(s),b.surface_get_arrays(s),seen,depth+1):
			return false
		if not _stored_equal(a.surface_get_blend_shape_arrays(s),b.surface_get_blend_shape_arrays(s),seen,depth+1):
			return false
		if a.has_method("surface_get_lods") and not _stored_equal(a.call("surface_get_lods",s),b.call("surface_get_lods",s),seen,depth+1):
			return false
		if not _stored_equal(a.surface_get_material(s),b.surface_get_material(s),seen,depth+1):
			return false
	# Collision in Skin.show() is generated directly from the near mesh's
	# triangulated faces, not from a lower-quality approximation.
	if a.get_faces() != b.get_faces():
		return false
	return _stored_equal(a.shadow_mesh,b.shadow_mesh,seen,depth+1)

func exact_mesh(a: ArrayMesh,b: ArrayMesh) -> bool:
	return _mesh_equal(a,b,{},0)

# Native deep duplication of every resource, including external material
# graphs, ensures independency before ResourceSaver bundles anything. Never
# alter the resource_path of a loaded source subresource. Keep shared top-level
# refs consistent while cloning nested header structures.
func _clone_variant(v: Variant, seen := {}) -> Variant:
	if v is Resource:
		if seen.has(v):
			return seen[v]
		var cloned: Resource = (v as Resource).duplicate_deep(Resource.DEEP_DUPLICATE_ALL)
		seen[v] = cloned
		return cloned
	if v is Array:
		var result: Array = v.duplicate()
		for i in result.size():
			result[i] = _clone_variant(result[i],seen)
		return result
	if v is Dictionary:
		var result: Dictionary = v.duplicate()
		for k in result:
			result[k] = _clone_variant(result[k],seen)
		return result
	return v

func _standalone(path: String) -> bool:
	# The manifest, header and each cell are independent files: opening them
	# must not load the original full source through an external dependency.
	return ResourceLoader.get_dependencies(path).is_empty()

func _save_bundle(resource: Resource,path: String) -> bool:
	return ResourceSaver.save(resource,path,FLAGS) == OK and _standalone(path)

# A disk-identical .res may reference an externally edited material. Fingerprint
# direct dependencies and transitive data-resource dependencies, so a stale
# bundle cannot be opened merely because the monolith itself did not change.
# Scripts are fingerprinted directly, but not recursively parsed as data.
func _dependency_hashes(source: String) -> Dictionary:
	var todo: Array = Array(ResourceLoader.get_dependencies(source))
	var hashes := {}
	while not todo.is_empty():
		var raw := String(todo.pop_back())
		var path := raw.get_slice("::",raw.get_slice_count("::")-1)
		if path.begins_with("uid://"):
			path = ResourceUID.get_id_path(ResourceUID.text_to_id(path))
		if path == source or hashes.has(path):
			continue
		if not (path.begins_with("res://") or path.begins_with("user://")) or ".." in path or not FileAccess.file_exists(path) or hashes.size() >= 2048:
			return {"ok":false}
		var sha := FileAccess.get_sha256(path)
		if not _sha_valid(sha):
			return {"ok":false}
		hashes[path] = sha
		if path.get_extension().to_lower() in ["res","tres","material","mesh","shader","gdshader","tscn","scn"]:
			todo.append_array(Array(ResourceLoader.get_dependencies(path)))
	return {"ok":true,"hashes":hashes}

func _deps_match(hashes: Variant) -> bool:
	if not hashes is Dictionary:
		return false
	for path in hashes:
		if not path is String or not (path.begins_with("res://") or path.begins_with("user://")) or ".." in path or not FileAccess.file_exists(path) or not _sha_valid(String(hashes[path])) or FileAccess.get_sha256(path) != hashes[path]:
			return false
	return true

func _key(i: int, bounds: AABB) -> String:
	return "compact_%d@%.3f,%.3f,%.3f,%.3f" % [i,bounds.position.x,bounds.position.z,bounds.end.x,bounds.end.z]

## Build a new candidate pack directory. Expected hash is mandatory, even for
## developer fixtures. Source is read once offline; no pre-existing target
## directory is replaced. Publish only after every independent pack reopens.
func pack(source: String,expected_sha: String,out: String) -> Dictionary:
	if not _sha_valid(expected_sha) or not source.get_extension().to_lower() == "res" or not FileAccess.file_exists(source) or not _safe_output(out):
		return _failure("invalid source/hash/output")
	if FileAccess.get_sha256(source) != expected_sha:
		return _failure("source SHA-256 mismatch")
	var stage := out + ".staging"
	if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(out)) or DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(stage)) or FileAccess.file_exists(out):
		return _failure("output/staging already exists; refusing to overwrite")
	var dependency_result := _dependency_hashes(source)
	if not dependency_result.ok:
		return _failure("source dependency fingerprint failed")
	var dependency_sha: Dictionary = dependency_result.hashes
	var source_res := ResourceLoader.load(source,"",ResourceLoader.CACHE_MODE_IGNORE)
	if source_res == null:
		return _failure("source resource cannot load")
	var properties := {}
	for p in source_res.get_property_list():
		properties[p.name] = true
	var fields := {}
	for field in HEADER_FIELDS:
		if not properties.has(field):
			return _failure("missing BakedLand header field: " + field)
		fields[field] = source_res.get(field)
	if not properties.has("cells") or not source_res.get("cells") is Array:
		return _failure("missing BakedLand cells")
	if not fields.w is int or not fields.d is int or fields.w < 2 or fields.d < 2 or not fields.step is float or fields.step <= 0.0 or not fields.from is Vector2 or not fields.h is PackedFloat32Array or fields.h.size() != fields.w * fields.d:
		return _failure("invalid height grid")
	for field in ["lies","maps","order","notes","strewn"]:
		if not fields[field] is Dictionary:
			return _failure("invalid header dictionary: " + field)
	var cells: Array = source_res.get("cells")
	if cells.is_empty():
		return _failure("source has no cells")
	for q in cells:
		if not q is Array or q.size()!=2 or not q[0] is ArrayMesh or not q[1] is ArrayMesh or q[0].get_surface_count()==0 or q[1].get_surface_count()==0:
			return _failure("invalid near/plain array")
		var bounds: AABB = q[0].get_aabb().merge(q[1].get_aabb())
		if not bounds.position.is_finite() or not bounds.size.is_finite() or bounds.size.x <= 0.0 or bounds.size.z <= 0.0:
			return _failure("invalid cell bounds")
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(stage)) != OK:
		return _failure("cannot create staging directory")
	var header := Resource.new()
	header.set_meta("schema",SCHEMA)
	header.set_meta("source_sha",expected_sha)
	header.set_meta("header",_clone_variant(fields))
	var header_path := stage.path_join(HEADER)
	if not _save_bundle(header,header_path):
		return _failure("header could not be saved standalone",stage)
	var check_header := ResourceLoader.load(header_path,"",ResourceLoader.CACHE_MODE_IGNORE)
	if check_header == null or not _stored_equal(fields,check_header.get_meta("header",{})):
		return _failure("header roundtrip mismatch",stage)
	var generation := source.get_file().get_basename() + ":" + expected_sha
	var keys := PackedStringArray()
	var rows: Array = []
	for i in cells.size():
		var q: Array = cells[i]
		var near: ArrayMesh = q[0]
		var plain: ArrayMesh = q[1]
		var bounds := near.get_aabb().merge(plain.get_aabb())
		var key := _key(i,bounds)
		keys.append(key)
		var filename := "cell_%05d.res" % i
		var path := stage.path_join(filename)
		var cell := Resource.new()
		cell.set_meta("schema",SCHEMA)
		cell.set_meta("source_sha",expected_sha)
		cell.set_meta("key",key)
		cell.set_meta("shape_index",i)
		var near_copy := near.duplicate_deep(Resource.DEEP_DUPLICATE_ALL) as ArrayMesh
		var plain_copy := near_copy if near == plain else plain.duplicate_deep(Resource.DEEP_DUPLICATE_ALL) as ArrayMesh
		if near_copy == null or plain_copy == null:
			return _failure("cell duplicate failed",stage)
		cell.set_meta("near",near_copy)
		cell.set_meta("plain",plain_copy)
		if not _save_bundle(cell,path):
			return _failure("cell could not be saved standalone: " + key,stage)
		var restored := ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE)
		if restored == null or not restored.get_meta("near",null) is ArrayMesh or not restored.get_meta("plain",null) is ArrayMesh or not exact_mesh(near,restored.get_meta("near")) or not exact_mesh(plain,restored.get_meta("plain")):
			return _failure("cell native roundtrip mismatch: " + key,stage)
		rows.append({"key":key,"shape_index":i,"bounds":bounds,"path":filename,"sha256":FileAccess.get_sha256(path),"size_bytes":_file_size(path),"near_surfaces":near.get_surface_count(),"plain_surfaces":plain.get_surface_count()})
	var plan := {"schema":SCHEMA,"source_sha":expected_sha,"source_path":source,"source_size_bytes":_file_size(source),"dependency_sha256":dependency_sha,"generation":generation,"grid_keys":keys,"rows":rows,"header_path":HEADER,"header_sha256":FileAccess.get_sha256(header_path),"header_size_bytes":_file_size(header_path),"native_route_certificate":false,"admission_owner_verified":false}
	# Index contains path/checksum metadata only, never embedded mesh resources.
	var index := Resource.new()
	index.set_meta("pack_index",plan)
	var index_path := stage.path_join(INDEX)
	if not _save_bundle(index,index_path):
		return _failure("index save failed",stage)
	var restored_index := ResourceLoader.load(index_path,"",ResourceLoader.CACHE_MODE_IGNORE)
	if restored_index == null or not _stored_equal(plan,restored_index.get_meta("pack_index",{})):
		return _failure("index roundtrip mismatch",stage)
	if FileAccess.get_sha256(source) != expected_sha or not _deps_match(dependency_sha):
		return _failure("source or dependency changed during packaging",stage)
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(stage),ProjectSettings.globalize_path(out)) != OK:
		return _failure("atomic publish failed",stage)
	return {"ok":true,"cells":rows.size(),"out":out,"generation":generation,"source_sha":expected_sha}

## Lazy reader. Only index is decoded here; source hash verifies bytes
## without ResourceLoader decoding the source monolith.
func open_index(source: String,out: String) -> bool:
	_manifest = {}
	directory = ""
	read_cells = 0
	read_header = 0
	if not FileAccess.file_exists(source) or not _safe_output(out):
		return false
	var path := out.path_join(INDEX)
	if not FileAccess.file_exists(path) or not _standalone(path):
		return false
	var index := ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE)
	if index == null:
		return false
	var plan = index.get_meta("pack_index",{})
	if not plan is Dictionary or plan.get("schema",-1) != SCHEMA or plan.get("native_route_certificate",true) or plan.get("admission_owner_verified",true):
		return false
	var sha := String(plan.get("source_sha",""))
	if not _sha_valid(sha) or FileAccess.get_sha256(source) != sha or plan.get("source_path","") != source or plan.get("source_size_bytes",-1) != _file_size(source) or plan.get("generation","") != source.get_file().get_basename()+":"+sha:
		return false
	var current_deps := _dependency_hashes(source)
	if not current_deps.ok or not _stored_equal(current_deps.hashes,plan.get("dependency_sha256")):
		return false
	var keys = plan.get("grid_keys")
	var rows = plan.get("rows")
	if not keys is PackedStringArray or not rows is Array or keys.is_empty() or keys.size()!=rows.size() or plan.get("header_path","") != HEADER or not _sha_valid(String(plan.get("header_sha256",""))) or int(plan.get("header_size_bytes",-1)) <= 0:
		return false
	var seen := {}
	for i in rows.size():
		var row = rows[i]
		if not row is Dictionary or row.get("shape_index",-1)!=i or row.get("key","")!=keys[i] or seen.has(keys[i]) or not row.get("bounds",null) is AABB or row.key != _key(i,row.bounds) or row.get("path","") != "cell_%05d.res" % i or not _sha_valid(String(row.get("sha256",""))) or int(row.get("size_bytes",-1))<=0 or int(row.get("near_surfaces",0))<=0 or int(row.get("plain_surfaces",0))<=0:
			return false
		if not row.bounds.position.is_finite() or not row.bounds.size.is_finite() or row.bounds.size.x <= 0.0 or row.bounds.size.z <= 0.0:
			return false
		seen[keys[i]] = true
	_manifest = plan
	directory = out
	return true

## Independent header may be requested once (height data, maps, metadata and
## legacy scatter arrays only). No cell resources are referenced in it.
func load_header() -> Dictionary:
	if _manifest.is_empty():
		return {}
	var path := directory.path_join(String(_manifest.header_path))
	if not FileAccess.file_exists(path) or _file_size(path)!=int(_manifest.header_size_bytes) or FileAccess.get_sha256(path)!=_manifest.header_sha256 or not _standalone(path):
		return {}
	var res := ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE)
	if res == null or res.get_meta("schema",-1)!=SCHEMA or res.get_meta("source_sha","")!=_manifest.source_sha:
		return {}
	var data = res.get_meta("header",{})
	if not data is Dictionary:
		return {}
	for field in HEADER_FIELDS:
		if not data.has(field):
			return {}
	read_header += 1
	return data

## One requested pair only. No implicit neighbor reads, no cached source load.
func load_cell(i: int) -> Array:
	if _manifest.is_empty() or i < 0 or i >= _manifest.rows.size():
		return []
	var row: Dictionary = _manifest.rows[i]
	var path := directory.path_join(String(row.path))
	if not FileAccess.file_exists(path) or _file_size(path)!=int(row.size_bytes) or FileAccess.get_sha256(path)!=row.sha256 or not _standalone(path):
		return []
	var res := ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE)
	if res == null or res.get_meta("schema",-1)!=SCHEMA or res.get_meta("source_sha","")!=_manifest.source_sha or res.get_meta("key","")!=row.key or res.get_meta("shape_index",-1)!=i:
		return []
	var near = res.get_meta("near",null)
	var plain = res.get_meta("plain",null)
	if not near is ArrayMesh or not plain is ArrayMesh or near.get_surface_count()!=row.near_surfaces or plain.get_surface_count()!=row.plain_surfaces or near.get_aabb().merge(plain.get_aabb())!=row.bounds:
		return []
	read_cells += 1
	return [near,plain]
