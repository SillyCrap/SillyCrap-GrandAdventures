extends RefCounted
## Exact split data adapter. No native owner/route permit; existing combined
## package verification must succeed before its production-facing factory
## supplies a typed certificate binding and immutable artifact allowlist.
## Opening reads the compact header/index only, not the original source's
## mesh/scatter arrays. Original source bytes are still hashed.
const SPLIT=preload("res://scripts/land/slope_split_reader.gd")
const PLAIN=preload("res://scripts/land/slope_plain_reader.gd")
const ROOT="res://assets/prebaked_cache/"
const LOWER="res://assets/land/lower_slopes.res"
const HIGH=ROOT+"terrain_stream/high_prepared.res"
const FIELDS=["source_sha","split_index_sha","plain_index_sha","mesh_cells","scatter_cells"]
var _split
var _plain
var _header:Resource
var _owner:=""
var _record:Dictionary={}

static func _size_matches(value:Variant, expected:int)->bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value)==float(expected)

static func _matches(allow:Dictionary, rel:String, digest:String, size:int)->bool:
	var row=allow.get(rel)
	return size>0 and SPLIT.hash_ok(digest) and row is Dictionary and row.get("sha256")==digest and _size_matches(row.get("bytes"),size)

## This data check is deliberately independently testable. It accepts no
## caller-supplied paths, does not modify a package or certificate, and does
## not claim that a passed allowlist is signed or native-route certified.
static func open_bound_data(owner:String, record:Dictionary, allow:Dictionary, expected_source_sha:String):
	return _open_bound_data(owner,record,allow,expected_source_sha,null)

static func open_certified(owner:String,permit:RefCounted):
	if not OS.has_feature("template") or permit==null or permit.get_script()==null or permit.get_script().resource_path!="res://scripts/world/verified_world_stream_package.gd":return null
	var binding:Dictionary=permit.bound_split_owner_binding(owner)
	if binding.is_empty():return null
	return _open_bound_data(owner,binding.record,binding.artifacts,binding.dependency.source_sha,permit)

static func _open_bound_data(owner:String, record:Dictionary, allow:Dictionary, expected_source_sha:String, permit:RefCounted):
	if not owner in ["lower","high"] or record.size()!=FIELDS.size() or not record.has_all(FIELDS):return null
	if not SPLIT.hash_ok(expected_source_sha) or record.source_sha!=expected_source_sha or not SPLIT.hash_ok(record.split_index_sha) or not SPLIT.hash_ok(record.plain_index_sha):return null
	if not record.mesh_cells is int or record.mesh_cells<1 or not record.scatter_cells is int or record.scatter_cells<0:return null
	var source:=LOWER if owner=="lower" else HIGH
	var split_dir:="terrain_split/"+owner+"/split/"
	var plain_dir:="terrain_split/"+owner+"/plain/"
	if owner=="high" and not _matches(allow,"terrain_stream/high_prepared.res",expected_source_sha,SPLIT.file_size(HIGH)):return null
	var split_size:=SPLIT.file_size(ROOT+split_dir+"index.res")
	var plain_size:=SPLIT.file_size(ROOT+plain_dir+"index.res")
	if not _matches(allow,split_dir+"index.res",record.split_index_sha,split_size) or not _matches(allow,plain_dir+"index.res",record.plain_index_sha,plain_size):return null
	var reader:=SPLIT.new()
	if permit==null:
		if not reader.open_index(source,ROOT+split_dir.trim_suffix("/"),record.split_index_sha,0):return null
	else:
		if not reader.open_certified(permit,owner,0):return null
	var plains:=PLAIN.new()
	if not plains.open(reader,record.split_index_sha,ROOT+plain_dir.trim_suffix("/"),record.plain_index_sha):return null
	var plan:=reader.manifest();var sky:=plains.manifest()
	if plan.source_sha!=expected_source_sha or plan.mesh_rows.size()!=record.mesh_cells or plan.scatter_rows.size()!=record.scatter_cells:return null
	# Exact closed inventory: no omitted, duplicate, wildcard, or unrelated
	# row under this owner's split/plain folders can masquerade as a cell.
	var seen:Dictionary={split_dir+"index.res":true,plain_dir+"index.res":true}
	for row in [plan.header]+plan.mesh_rows+plan.scatter_rows:
		var rel:String=split_dir+row.path
		if seen.has(rel) or not _matches(allow,rel,row.sha256,row.bytes):return null
		seen[rel]=true
	for row in sky.rows:
		var rel:String=plain_dir+row.path
		if seen.has(rel) or not _matches(allow,rel,row.sha256,row.bytes):return null
		seen[rel]=true
	for rel in allow:
		if rel is String and (rel.begins_with(split_dir) or rel.begins_with(plain_dir)) and not seen.has(rel):return null
	var header:=reader.load_header()
	if header.is_empty():return null
	var baked:Resource=load("res://scripts/land/baked_land.gd").new()
	for key in SPLIT.HEADER_FIELDS:
		if key!="source_meta":baked.set(key,header[key])
	for key in header.source_meta:baked.set_meta(key,header.source_meta[key])
	var result=load("res://scripts/land/bound_slope_data.gd").new()
	result._split=reader;result._plain=plains;result._header=baked
	result._owner=owner;result._record=record.duplicate(true)
	return result

func header_bake()->Resource:
	# Mutable data for native land queries, with no mesh/scatter rows.
	# Original runtime terrain generation must not call build() on this.
	return _header
func land(): return _header.land() if _header!=null else null
func cell_count()->int:return int(_record.get("mesh_cells",0))
func scatter_count()->int:return int(_record.get("scatter_cells",0))
func mesh_descriptors()->Array:return _split.manifest().mesh_rows if _split!=null else []
func scatter_descriptors()->Array:return _split.manifest().scatter_rows if _split!=null else []
func near_pair(i:int)->Array:return _split.load_mesh(i) if _split!=null else []
func plain_mesh(i:int)->ArrayMesh:return _plain.mesh(i) if _plain!=null else null
func raw_scatter(i:int)->Array:return _split.load_scatter(i) if _split!=null else []
func metrics()->Dictionary:
	return {"split":_split.stats(),"plain_files":_plain.read_files} if _split!=null else {}
