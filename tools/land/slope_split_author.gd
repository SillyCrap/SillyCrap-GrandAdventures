extends RefCounted
## Author-only exact source partition. Does not modify the source .res,
## existing region pack format, baked land or live certification.
const READER=preload("res://scripts/land/slope_split_reader.gd")
const LEGACY=preload("res://tools/land/baked_cell_pack.gd")
var _native=LEGACY.new()

func _save(path:String,kind:String,sha:String,data:Dictionary)->Dictionary:
	var item:=Resource.new()
	item.set_meta("schema",READER.SCHEMA);item.set_meta("source_sha",sha);item.set_meta("kind",kind)
	for key in data:item.set_meta(key,_native._clone_variant(data[key]))
	if not _native._save_bundle(item,path):return {}
	var restored:=READER._resource(path)
	if restored==null or restored.get_meta("schema")!=READER.SCHEMA or restored.get_meta("source_sha")!=sha or restored.get_meta("kind")!=kind:return {}
	for key in data:
		if not _native._stored_equal(data[key],restored.get_meta(key)):return {}
	return {"path":path.get_file(),"bytes":READER.file_size(path),"sha256":FileAccess.get_sha256(path)}

func pack(source:String,expected_sha:String,out:String)->Dictionary:
	if not READER.safe_source(source) or not READER.hash_ok(expected_sha) or FileAccess.get_sha256(source)!=expected_sha or not _native._safe_output(out):return _native._failure("invalid source/hash/output")
	var stage:=out+".staging"
	if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(out)) or DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(stage)) or FileAccess.file_exists(out):return _native._failure("refusing to overwrite output")
	var dep_result:=_native._dependency_hashes(source)
	if not dep_result.ok:return _native._failure("source dependencies unavailable")
	var it:=ResourceLoader.load(source,"",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
	if not is_instance_valid(it) or not it.get("cells") is Array or it.cells.is_empty() or not it.strewn is Dictionary:return _native._failure("invalid original bake")
	var header:Dictionary={}
	for field in READER.HEADER_FIELDS:
		if field=="source_meta":
			header[field]={}
			for key in it.get_meta_list():header[field][key]=it.get_meta(key)
		else:header[field]=it.get(field)
	if not header.h is PackedFloat32Array or header.h.size()!=header.w*header.d:return _native._failure("invalid original grid")
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(stage))!=OK:return _native._failure("cannot create stage")
	var header_info:=_save(stage.path_join("header.res"),"header",expected_sha,{"data":header})
	if header_info.is_empty():return _native._failure("independent header native mismatch",stage)
	var mesh_rows:Array=[]
	var triangles:=0
	for i in it.cells.size():
		var q=it.cells[i]
		if not q is Array or q.size()!=2 or not q[0] is ArrayMesh or not q[1] is ArrayMesh:return _native._failure("invalid original mesh pair",stage)
		var near:ArrayMesh=q[0];var plain:ArrayMesh=q[1]
		var box:=near.get_aabb().merge(plain.get_aabb())
		if not READER.bounds_ok(box,true):return _native._failure("invalid mesh bounds",stage)
		var key:=READER.row_key(i,box)
		var result:=_save(stage.path_join("mesh_%05d.res"%i),"mesh",expected_sha,{"ordinal":i,"key":key,"near":near,"plain":plain})
		if result.is_empty():return _native._failure("native mesh mismatch "+key,stage)
		triangles+=near.get_faces().size()/3
		result.merge({"ordinal":i,"key":key,"bounds":box,"near_surfaces":near.get_surface_count(),"plain_surfaces":plain.get_surface_count()})
		mesh_rows.append(result)
	# A scatter row remains whole, even when its source origins cross
	# buckets or extend beyond the terrain. The index tracks exact origin
	# bounds and original (kind,ordinal) order for full reassembly.
	var groups:Dictionary={};var kinds:Array=[];var instances:=0
	for kind in it.strewn:
		var rows=it.strewn[kind]
		if not kind is String or not rows is Array:return _native._failure("invalid scatter kind",stage)
		kinds.append([kind,rows.size()])
		for j in rows.size():
			var q=rows[j];var b:=READER.scatter_bounds(q)
			if b.is_empty():return _native._failure("invalid scatter batch "+kind,stage)
			var at:Vector3=q[2][0][0].origin
			var bucket:=Vector2i(floori((at.x-it.from.x)/READER.SCATTER_CELL),floori((at.z-it.from.y)/READER.SCATTER_CELL))
			if not groups.has(bucket):groups[bucket]={"rows":[],"descriptors":[],"bounds":b.bounds}
			var g:Dictionary=groups[bucket]
			g.rows.append([kind,j,q]);g.descriptors.append([kind,j,b.instances])
			g.bounds=g.bounds.merge(b.bounds);instances+=b.instances
	var sorted:Array=groups.keys()
	sorted.sort_custom(func(a,b):return a.y<b.y or (a.y==b.y and a.x<b.x))
	var scatter_rows:Array=[]
	for i in sorted.size():
		var key:Vector2i=sorted[i];var group:Dictionary=groups[key]
		var result:=_save(stage.path_join("scatter_%05d.res"%i),"scatter",expected_sha,{"ordinal":i,"bucket":key,"rows":group.rows})
		if result.is_empty():return _native._failure("native scatter mismatch "+str(key),stage)
		result.merge({"ordinal":i,"bucket":key,"origin_bounds":group.bounds,"rows":group.descriptors})
		scatter_rows.append(result)
	var plan:Dictionary={"schema":READER.SCHEMA,"source_path":source,"source_sha":expected_sha,"source_bytes":READER.file_size(source),"dependency_sha256":dep_result.hashes,"generation":source.get_file().get_basename()+":"+expected_sha,"header":header_info,"mesh_rows":mesh_rows,"scatter_rows":scatter_rows,"scatter_kinds":kinds,"native_route_certificate":false,"admission_owner_verified":false,"support_bounds_verified":false}
	var index:=Resource.new();index.set_meta("slope_split",plan)
	var index_path:=stage.path_join("index.res")
	if not _native._save_bundle(index,index_path):return _native._failure("standalone index write failed",stage)
	var restored:=READER._resource(index_path)
	if restored==null or not _native._stored_equal(restored.get_meta("slope_split",{}),plan):return _native._failure("native index mismatch",stage)
	if FileAccess.get_sha256(source)!=expected_sha or not _native._deps_match(dep_result.hashes):return _native._failure("source changed while packing",stage)
	var index_sha:=FileAccess.get_sha256(index_path)
	var reader:=READER.new()
	if not reader.open_index(source,stage,index_sha,0) or reader.load_header().is_empty():return _native._failure("independent reader header validation failed",stage)
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(stage),ProjectSettings.globalize_path(out))!=OK:return _native._failure("atomic publish failed",stage)
	return {"ok":true,"out":out,"source_sha":expected_sha,"index_sha":index_sha,"mesh_cells":mesh_rows.size(),"scatter_cells":scatter_rows.size(),"scatter_instances":instances,"near_triangles":triangles,"header_bytes":header_info.bytes,"source_bytes":plan.source_bytes}

func prepare_high(path:String)->Dictionary:
	var prep=load("res://scripts/land/high_prepared_generation.gd")
	if FileAccess.file_exists(path):return {"ok":false,"error":"refusing to replace prepared source"}
	var data:Dictionary=prep.prepare()
	if not data.get("ok",false) or prep.save_draft(data,path)!=OK:return {"ok":false,"error":"native prepared high source unavailable"}
	return {"ok":true,"source_sha":FileAccess.get_sha256(path)}
