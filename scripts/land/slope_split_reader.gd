extends RefCounted
## Independent candidate decoder for a slope's exact native cell files.
## This is data access, not a movement/route permit. Production callers must
## supply an independently verified signed package's exact index digest.
## No existing world-stream certificate is altered or accepted here.
const SCHEMA:=1
const HEADER_FIELDS:=["w","d","step","from","h","lies","maps","order","notes","source_meta"]
const SCATTER_CELL:=48.0
const MAX_ENTRIES:=16
var _plan:Dictionary={}
var _directory:=""
var _limit:=3
var _cache:Dictionary={}
var _recent:Array[String]=[]
var _metrics:Dictionary={}
func _reset()->void:
	_plan={};_directory="";release_all();_metrics={"index_files":0,"header_files":0,"mesh_files":0,"scatter_files":0,"bytes_read":0,"cache_hits":0}
static func hash_ok(value:Variant)->bool:
	if not value is String or value.length()!=64:return false
	for c in value:
		if not c in "0123456789abcdef":return false
	return true
static func file_size(path:String)->int:
	var file:=FileAccess.open(path,FileAccess.READ)
	return file.get_length() if file!=null else -1
static func safe_directory(path:String)->bool:
	return (path.begins_with("user://land_cell_packs/") or path.begins_with("res://assets/land/cell_packs/") or path.begins_with("res://assets/prebaked_cache/terrain_split/")) and not path.contains("..") and not path.contains("\\") and not path.ends_with("/")
static func safe_source(path:String)->bool:
	return (path.begins_with("res://assets/land/") or path.begins_with("user://") or path=="res://assets/prebaked_cache/terrain_stream/high_prepared.res") and path.ends_with(".res") and not path.contains("..") and not path.contains("\\")
static func row_key(i:int,box:AABB)->String:
	return "compact_%d@%.3f,%.3f,%.3f,%.3f"%[i,box.position.x,box.position.z,box.end.x,box.end.z]
static func bounds_ok(b:Variant,area:=false)->bool:
	return b is AABB and b.position.is_finite() and b.end.is_finite() and b.size.x>=0.0 and b.size.y>=0.0 and b.size.z>=0.0 and (not area or (b.size.x>0.0 and b.size.z>0.0))
static func scatter_bounds(q:Variant)->Dictionary:
	if not q is Array or q.size()!=3 or not q[0] is int or q[0]<0 or not q[1] is PackedFloat32Array or not q[2] is Array or q[2].is_empty() or q[1].size()!=20*q[2].size():return {}
	var box:=AABB()
	for i in q[2].size():
		var at=q[2][i]
		if not at is Array or at.size()!=2 or not at[0] is Transform3D or not at[0].is_finite() or not at[1] is float or not is_finite(at[1]):return {}
		# Authored transforms and packed render buffers remain indivisible.
		# Origin bounds are discovery metadata, NOT physical footprint proof.
		for j in range(i*20,i*20+20):
			if not is_finite(q[1][j]):return {}
		var origin:Vector3=at[0].origin
		var render_origin:=Vector3(q[1][i*20+3],q[1][i*20+7],q[1][i*20+11])
		if i==0:box=AABB(origin,Vector3.ZERO)
		else:box=box.expand(origin)
		box=box.expand(render_origin)
	return {"bounds":box,"instances":q[2].size()}
static func _artifact_ok(row:Variant,filename:String)->bool:
	return row is Dictionary and row.get("path") == filename and hash_ok(row.get("sha256")) and row.get("bytes") is int and row.bytes>0
static func _standalone(path:String)->bool:return ResourceLoader.get_dependencies(path).is_empty()
static func _resource(path:String)->Resource:
	if not _standalone(path):return null
	var res=ResourceLoader.load(path,"Resource",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
	return res if res is Resource and res.get_script()==null else null

## The source file is hashed as bytes but never ResourceLoader-decoded.
## Local author tests also pin exact source dependencies; a future export
## integration must retain its independent signed manifest and native permit.
func open_index(source:String,directory:String,expected_index_sha:String,limit:=3)->bool:
	return _open_index_checked(source,directory,expected_index_sha,limit,null,"")

func open_certified(permit:RefCounted,owner:String,limit:=3)->bool:
	_reset()
	if not OS.has_feature("template") or permit==null or permit.get_script()==null or permit.get_script().resource_path!="res://scripts/world/verified_world_stream_package.gd":return false
	var binding:Dictionary=permit.bound_split_owner_binding(owner)
	if binding.is_empty():return false
	return _open_index_checked(binding.dependency.source_path,"res://assets/prebaked_cache/terrain_split/"+owner+"/split",binding.record.split_index_sha,limit,permit,owner)

func _open_index_checked(source:String,directory:String,expected_index_sha:String,limit:int,permit:RefCounted,owner:String)->bool:
	_reset()
	var certified:Dictionary={}
	if permit!=null:
		if not OS.has_feature("template") or permit.get_script()==null or permit.get_script().resource_path!="res://scripts/world/verified_world_stream_package.gd":return false
		certified=permit.bound_split_owner_binding(owner)
		if certified.is_empty() or source!=certified.dependency.source_path or directory!="res://assets/prebaked_cache/terrain_split/"+owner+"/split" or expected_index_sha!=certified.record.split_index_sha:return false
	if not safe_source(source) or not safe_directory(directory) or not hash_ok(expected_index_sha) or limit<0 or limit>MAX_ENTRIES:return false
	var path:=directory.path_join("index.res")
	if FileAccess.get_sha256(path)!=expected_index_sha:return false
	var res:=_resource(path)
	if res==null:return false
	var p=res.get_meta("slope_split",{})
	if not p is Dictionary or p.get("schema")!=SCHEMA or p.get("source_path")!=source or not hash_ok(p.get("source_sha")) or FileAccess.get_sha256(source)!=p.source_sha or p.get("source_bytes")!=file_size(source):return false
	if p.get("native_route_certificate")!=false or p.get("admission_owner_verified")!=false or p.get("support_bounds_verified")!=false:return false
	if not p.get("dependency_sha256") is Dictionary:return false
	if permit!=null:
		# The approved immutable scope binds exact author source dependency
		# bytes. Compiled exports must never scan raw .gd or user:// files.
		var dep:Dictionary=certified.dependency
		if p.source_sha!=dep.source_sha or p.source_bytes!=dep.source_bytes or p.generation!=dep.generation or p.dependency_sha256!=dep.dependency_sha256:return false
	else:
		for dep in p.dependency_sha256:
			if not dep is String or not (dep.begins_with("res://") or dep.begins_with("user://")) or dep.contains("..") or not hash_ok(p.dependency_sha256[dep]) or FileAccess.get_sha256(dep)!=p.dependency_sha256[dep]:return false
	if not _artifact_ok(p.get("header"),"header.res") or not p.get("mesh_rows") is Array or p.mesh_rows.is_empty() or not p.get("scatter_rows") is Array or not p.get("scatter_kinds") is Array:return false
	if not p.get("generation") is String or p.generation!=source.get_file().get_basename()+":"+p.source_sha:return false
	var keys:Dictionary={}
	for i in p.mesh_rows.size():
		var row=p.mesh_rows[i]
		if not _artifact_ok(row,"mesh_%05d.res"%i) or row.get("ordinal")!=i or not bounds_ok(row.get("bounds"),true) or row.get("key")!=row_key(i,row.bounds) or keys.has(row.key) or not row.get("near_surfaces") is int or row.near_surfaces<1 or not row.get("plain_surfaces") is int or row.plain_surfaces<1:return false
		keys[row.key]=true
	var kinds:Dictionary={}
	for entry in p.scatter_kinds:
		if not entry is Array or entry.size()!=2 or not entry[0] is String or entry[0].is_empty() or kinds.has(entry[0]) or not entry[1] is int or entry[1]<0:return false
		kinds[entry[0]]=entry[1]
	var found:Dictionary={};var buckets:Dictionary={}
	for i in p.scatter_rows.size():
		var row=p.scatter_rows[i]
		if not _artifact_ok(row,"scatter_%05d.res"%i) or row.get("ordinal")!=i or not row.get("bucket") is Vector2i or buckets.has(row.bucket) or not bounds_ok(row.get("origin_bounds")) or not row.get("rows") is Array or row.rows.is_empty():return false
		buckets[row.bucket]=true
		for record in row.rows:
			if not record is Array or record.size()!=3 or not record[0] is String or not kinds.has(record[0]) or not record[1] is int or record[1]<0 or record[1]>=kinds[record[0]] or not record[2] is int or record[2]<=0:return false
			var key:=[record[0],record[1]]
			if found.has(key):return false
			found[key]=true
	var total:=0
	for count in kinds.values():total+=count
	if found.size()!=total:return false
	_plan=p;_directory=directory;_limit=limit
	_metrics.index_files=1;_metrics.bytes_read=file_size(path)
	return true

func manifest()->Dictionary:return _plan.duplicate(true)
func release_all()->void:_cache.clear();_recent.clear()
func stats()->Dictionary:
	var report:=_metrics.duplicate(true)
	report["retained_meshes"]=0;report["retained_scatter"]=0;report["retained_scatter_instances"]=0
	for key in _cache:
		if key.begins_with("mesh:"):report.retained_meshes+=1
		else:
			report.retained_scatter+=1
			for row in _cache[key]:report.retained_scatter_instances+=row[2][2].size()
	return report
func _remember(key:String,value:Array)->void:
	if _limit==0:return
	_cache[key]=value;_recent.erase(key);_recent.append(key)
	while _recent.size()>_limit:_cache.erase(_recent.pop_front())
func _cached(key:String)->Array:
	if not _cache.has(key):return []
	_recent.erase(key);_recent.append(key);_metrics.cache_hits+=1
	return _cache[key]
func _load(row:Dictionary,kind:String,metric:String)->Resource:
	var path:=_directory.path_join(row.path)
	if file_size(path)!=row.bytes or FileAccess.get_sha256(path)!=row.sha256:return null
	var res:=_resource(path)
	if res==null or res.get_meta("schema")!=SCHEMA or res.get_meta("source_sha")!=_plan.source_sha or res.get_meta("kind")!=kind:return null
	_metrics[metric]+=1;_metrics.bytes_read+=row.bytes
	return res

func load_header()->Dictionary:
	if _plan.is_empty():return {}
	var res:=_load(_plan.header,"header","header_files")
	if res==null:return {}
	var h=res.get_meta("data",{})
	if not h is Dictionary or h.size()!=HEADER_FIELDS.size() or not h.has_all(HEADER_FIELDS) or not h.w is int or h.w<2 or not h.d is int or h.d<2 or not h.step is float or h.step<=0.0 or not is_finite(h.step) or not h.from is Vector2 or not h.from.is_finite() or not h.h is PackedFloat32Array or h.h.size()!=h.w*h.d:return {}
	for field in ["lies","maps","order","notes","source_meta"]:
		if not h[field] is Dictionary:return {}
	return h

func load_mesh(i:int)->Array:
	if _plan.is_empty() or i<0 or i>=_plan.mesh_rows.size():return []
	var key:="mesh:%d"%i
	var hit:=_cached(key)
	if not hit.is_empty():return hit.duplicate()
	var row:Dictionary=_plan.mesh_rows[i]
	var res:=_load(row,"mesh","mesh_files")
	if res==null or res.get_meta("ordinal")!=i or res.get_meta("key")!=row.key:return []
	var near=res.get_meta("near");var plain=res.get_meta("plain")
	if not near is ArrayMesh or not plain is ArrayMesh or near.get_surface_count()!=row.near_surfaces or plain.get_surface_count()!=row.plain_surfaces or near.get_aabb().merge(plain.get_aabb())!=row.bounds:return []
	var pair:=[near,plain];_remember(key,pair)
	# ArrayMesh objects are immutable source references to the caller.
	# The returned pair container is not the internal LRU entry.
	return pair.duplicate()

# Hand the caller its own row arrays/packed instance buffers, so
# reassembly or scoped scatter edits cannot mutate the retained decoder.
static func _copy_scatter(records:Array)->Array:
	var out:Array=[]
	for row in records:out.append([row[0],row[1],[row[2][0],row[2][1].duplicate(),row[2][2].duplicate(true)]])
	return out

func load_scatter(i:int)->Array:
	if _plan.is_empty() or i<0 or i>=_plan.scatter_rows.size():return []
	var key:="scatter:%d"%i
	var hit:=_cached(key)
	if not hit.is_empty():return _copy_scatter(hit)
	var row:Dictionary=_plan.scatter_rows[i]
	var res:=_load(row,"scatter","scatter_files")
	if res==null or res.get_meta("ordinal")!=i or res.get_meta("bucket")!=row.bucket:return []
	var records=res.get_meta("rows")
	if not records is Array or records.size()!=row.rows.size():return []
	var box:=AABB()
	for n in records.size():
		var record=records[n]
		if not record is Array or record.size()!=3:return []
		var b:=scatter_bounds(record[2])
		if b.is_empty() or [record[0],record[1],b.instances]!=row.rows[n]:return []
		box=b.bounds if n==0 else box.merge(b.bounds)
	if box!=row.origin_bounds:return []
	_remember(key,records)
	return _copy_scatter(records)

## Index-only visual/origin interest. Never use scatter origins as standing
## or transport support; actual mesh-variant footprint certificates stay separate.
func nearby(at:Vector3,radius:float,scatter:=false)->PackedInt32Array:
	var result:=PackedInt32Array()
	if not at.is_finite() or not is_finite(radius) or radius<0.0 or _plan.is_empty():return result
	var rows:Array=_plan.scatter_rows if scatter else _plan.mesh_rows
	for i in rows.size():
		var b:AABB=rows[i].origin_bounds if scatter else rows[i].bounds
		var px:=clampf(at.x,b.position.x,b.end.x);var pz:=clampf(at.z,b.position.z,b.end.z)
		if Vector2(at.x-px,at.z-pz).length_squared()<=radius*radius:result.append(i)
	return result
