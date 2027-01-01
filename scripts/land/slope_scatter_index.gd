extends RefCounted
## Data-only index of exact native ScatterBatchStream.configure footprints.
## No scatter payload is read for a spatial query. The independent expected
## footprint SHA and matching split source, engine quality and original
## row identities are required. This index is not a route/host certificate.
const SPLIT=preload("res://scripts/land/slope_split_reader.gd")
const FINE=preload("res://scripts/visual/how_fine.gd")
var _rows:Dictionary={}
var _reader
var _header:Dictionary={}
var _generation:=""
var _source:=""
static func _native_files(path:String,out:Dictionary)->bool:
	var dir:=DirAccess.open(path)
	if dir==null:return false
	for filename in dir.get_files():
		if filename.ends_with(".gd"):
			var child:=path.path_join(filename)
			var sha:=FileAccess.get_sha256(child)
			if not SPLIT.hash_ok(sha):return false
			out[child]=sha
	for child in dir.get_directories():
		if not child.begins_with(".") and not _native_files(path.path_join(child),out):return false
	return true
static func native_identity()->Dictionary:
	var hashes:Dictionary={}
	if not _native_files("res://scripts/land",hashes):return {}
	for path in ["res://scripts/mats.gd","res://scripts/visual/how_fine.gd"]:
		var sha:=FileAccess.get_sha256(path)
		if not SPLIT.hash_ok(sha):return {}
		hashes[path]=sha
	var version:=Engine.get_version_info()
	return {"engine_hash":version.hash,"engine_string":version.string,"handheld":FINE.handheld,"source_sha":hashes}

func open(reader,split_sha:String,path:String,expected_sha:String)->bool:
	return _open_checked(reader,split_sha,path,expected_sha,null,"")

func open_certified(reader,permit:RefCounted,owner:String)->bool:
	_rows={};_header={};_reader=null
	if not OS.has_feature("template") or permit==null or permit.get_script()==null or permit.get_script().resource_path!="res://scripts/world/verified_world_stream_package.gd":return false
	var binding:Dictionary=permit.bound_split_owner_binding(owner)
	if binding.is_empty():return false
	return _open_checked(reader,binding.record.split_index_sha,"res://assets/prebaked_cache/"+binding.footprint.path,binding.footprint.sha256,permit,owner)

func _open_checked(reader,split_sha:String,path:String,expected_sha:String,permit:RefCounted,owner:String)->bool:
	_rows={};_header={};_reader=null
	var binding:Dictionary={}
	if permit!=null:
		if not OS.has_feature("template") or permit.get_script()==null or permit.get_script().resource_path!="res://scripts/world/verified_world_stream_package.gd":return false
		binding=permit.bound_split_owner_binding(owner)
		if binding.is_empty() or split_sha!=binding.record.split_index_sha or path!="res://assets/prebaked_cache/"+binding.footprint.path or expected_sha!=binding.footprint.sha256:return false
	if reader==null or not SPLIT.hash_ok(split_sha) or not SPLIT.hash_ok(expected_sha) or not (path.begins_with("user://") or path.begins_with("res://assets/prebaked_cache/terrain_split/")) or path.contains("..") or not path.ends_with(".res") or FileAccess.get_sha256(path)!=expected_sha:return false
	var source:Dictionary=reader.manifest()
	if source.is_empty():return false
	var res:=SPLIT._resource(path)
	if res==null:return false
	var data=res.get_meta("slope_scatter_footprints",{})
	var identity:Dictionary=binding.footprint.native_identity if permit!=null else native_identity()
	if identity.is_empty() or not data is Dictionary or data.get("native_identity",{})!=identity:return false
	if permit!=null and (not data.get("rows") is Dictionary or data.rows.size()!=binding.footprint.row_count):return false
	if not data is Dictionary or data.get("schema")!=1 or data.get("source_sha")!=source.source_sha or data.get("generation")!=source.generation or data.get("split_index_sha")!=split_sha or data.get("lite")!=FINE.lite or data.get("plain")!=FINE.plain_materials() or data.get("native_route_certificate")!=false or data.get("admission_owner_verified")!=false or not data.get("rows") is Dictionary or data.rows.is_empty():return false
	var keys:Dictionary={}
	for mesh in source.mesh_rows:keys[source.generation+":"+String(mesh.key)]=true
	var original:Dictionary={}
	for id in data.rows:
		var row=data.rows[id]
		if not id is String or not row is Dictionary or not row.has_all(["kind","variant","instances","original","location","bounds","physical_bounds","deps","far"]) or not row.kind is String or not id.begins_with(row.kind+":") or not row.variant is int or row.variant<0 or not row.instances is int or row.instances<=0 or not row.original is int or row.original<0 or not row.location is Array or row.location.size()!=2 or not row.location[0] is int or not row.location[1] is int:return false
		var bucket:int=row.location[0];var at:int=row.location[1]
		if bucket<0 or bucket>=source.scatter_rows.size() or at<0 or at>=source.scatter_rows[bucket].rows.size():return false
		var native:Array=source.scatter_rows[bucket].rows[at]
		var raw_id:=[native[0],native[1]]
		if native[0]!=row.kind or native[1]!=row.original or native[2]<row.instances or original.has(raw_id):return false
		original[raw_id]=true
		if not SPLIT.bounds_ok(row.bounds) or not SPLIT.bounds_ok(row.physical_bounds) or not row.physical_bounds.grow(.001).encloses(row.bounds) or not row.deps is PackedStringArray or row.deps.is_empty() or not row.far is float or not is_finite(row.far) or row.far<=0.0:return false
		for k in row.deps:
			if not keys.has(k):return false
	_header=reader.load_header()
	if _header.is_empty():return false
	_rows=data.rows;_reader=reader;_generation=source.generation;_source=source.source_path
	return true

func row_ids()->PackedStringArray:
	var ids:=PackedStringArray(_rows.keys());ids.sort();return ids
func descriptor(id:String)->Dictionary:return _rows.get(id,{}).duplicate(true)
func generation()->String:return _generation
func is_lower()->bool:return _source=="res://assets/land/lower_slopes.res"
## Native visual/physical original bounds, not raw origin-only heuristic.
func nearby(points:Array,radius:float,physical:=true)->PackedStringArray:
	var result:=PackedStringArray()
	if not is_finite(radius) or radius<0.0:return result
	for id in _rows:
		var row:Dictionary=_rows[id]
		var b:AABB=row.physical_bounds if physical else row.bounds
		for at in points:
			if not at is Vector3 or not at.is_finite():continue
			var px:=clampf(at.x,b.position.x,b.end.x);var pz:=clampf(at.z,b.position.z,b.end.z)
			var py:=clampf(at.y,b.position.y,b.end.y)
			if Vector3(at.x-px,at.y-py,at.z-pz).length_squared()<=radius*radius:
				result.append(id);break
	result.sort();return result

## Read one exact original row, applying the actual legacy BakedLand.ours
## filter on just that row if the split source was not already filtered.
## Retained row order/variant/instance counts are bound by the author index.
func row_payload(id:String)->Array:
	if not _rows.has(id) or _reader==null:return []
	var row:Dictionary=_rows[id]
	if row.location[0]<0:return []
	var records:Array=_reader.load_scatter(row.location[0])
	if records.is_empty() or row.location[1]>=records.size():return []
	var record:Array=records[row.location[1]]
	if record[0]!=row.kind or record[1]!=row.original:return []
	var one:Resource=load("res://scripts/land/baked_land.gd").new()
	one.w=_header.w;one.d=_header.d;one.from=_header.from;one.step=_header.step;one.notes=_header.notes
	if _header.source_meta.has("ours"):one.set_meta("ours",_header.source_meta.ours)
	one.strewn={row.kind:[record[2]]};one.ours()
	var kept:Array=one.strewn[row.kind]
	if kept.size()!=1 or kept[0][0]!=row.variant or kept[0][2].size()!=row.instances:return []
	return kept[0]
