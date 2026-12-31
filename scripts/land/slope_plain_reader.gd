extends RefCounted
## Data-only original plain mesh index. Distant skyline publication can
## retain each original plain mesh without decoding its high-detail pair.
## An expected split-index SHA and expected plain-index SHA are mandatory;
## no route/host/physical admission is granted.
const SPLIT=preload("res://scripts/land/slope_split_reader.gd")
const SCHEMA:=1
var _plan:Dictionary={}
var _directory:=""
var read_files:=0
var read_bytes:=0
func open(split,split_sha:String,directory:String,expected_sha:String)->bool:
	_plan={};_directory="";read_files=0;read_bytes=0
	if split==null or not SPLIT.safe_directory(directory) or not SPLIT.hash_ok(split_sha) or not SPLIT.hash_ok(expected_sha):return false
	var original:Dictionary=split.manifest()
	if original.is_empty() or original.get("native_route_certificate")!=false:return false
	var path:=directory.path_join("index.res")
	if FileAccess.get_sha256(path)!=expected_sha:return false
	var res:=SPLIT._resource(path)
	if res==null:return false
	var p=res.get_meta("slope_plain",{})
	if not p is Dictionary or p.get("schema")!=SCHEMA or p.get("split_index_sha")!=split_sha or p.get("source_sha")!=original.source_sha or p.get("generation")!=original.generation or p.get("native_route_certificate")!=false or p.get("admission_owner_verified")!=false or not p.get("rows") is Array or p.rows.size()!=original.mesh_rows.size():return false
	for i in p.rows.size():
		var row=p.rows[i];var native:Dictionary=original.mesh_rows[i]
		if not SPLIT._artifact_ok(row,"plain_%05d.res"%i) or row.get("ordinal")!=i or row.get("key")!=native.key or not SPLIT.bounds_ok(row.get("bounds"),true) or row.get("surfaces")!=native.plain_surfaces:return false
		if not native.bounds.encloses(row.bounds):return false
	_plan=p;_directory=directory;read_bytes=SPLIT.file_size(path)
	return true
func manifest()->Dictionary:return _plan.duplicate(true)
func mesh(i:int)->ArrayMesh:
	if _plan.is_empty() or i<0 or i>=_plan.rows.size():return null
	var row:Dictionary=_plan.rows[i];var path:=_directory.path_join(row.path)
	if SPLIT.file_size(path)!=row.bytes or FileAccess.get_sha256(path)!=row.sha256:return null
	var res:=SPLIT._resource(path)
	if res==null or res.get_meta("schema",-1)!=SCHEMA or res.get_meta("split_index_sha","")!=_plan.split_index_sha or res.get_meta("source_sha","")!=_plan.source_sha or res.get_meta("ordinal",-1)!=i or res.get_meta("key","")!=row.key:return null
	var plain=res.get_meta("mesh",null)
	if not plain is ArrayMesh or plain.get_aabb()!=row.bounds or plain.get_surface_count()!=row.surfaces:return null
	read_files+=1;read_bytes+=row.bytes
	return plain
