extends RefCounted
## Persistent exact legacy height/probe cache for a fully covered lower
## render field. No authored objects, geometry or gameplay save data here.
## Fail closed on any unavailable source fingerprint, schema/key mismatch,
## malformed payload or size. Rebuilding remains the fallback.
const PATH := "user://startup-cache/legacy-terrain-v1.bin"
const MAGIC := 0x47534131
const SCHEMA := "legacy-terrain-arrays-v1"
const MAX_BYTES := 4*1024*1024

static func _files_under(path: String, result: Array[String], extensions: Array[String]) -> bool:
	var da:=DirAccess.open(path)
	if da==null:return false
	for name_ in da.get_files():
		if name_.get_extension() in extensions:result.append(path.path_join(name_))
	for name_ in da.get_directories():
		if name_.begins_with("."):continue
		if not _files_under(path.path_join(name_),result,extensions):return false
	return true

static func _digest(data: PackedByteArray) -> PackedByteArray:
	var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(data);return h.finish()

## Hash actual packaged script/dependency bytes, not a guess based on a
## release label or modification time. If an exporter hides the source paths,
## caching is disabled on that build rather than using stale terrain.
static func signature(floors: Array, river: PackedFloat32Array) -> String:
	var paths: Array[String]=[]
	if not _files_under("res://scripts",paths,["gd","gdc","remap","gdshader","gdshaderinc"]):return ""
	var script_count:=paths.size()
	if script_count<50:return "" # incomplete resource directory in an unsupported export
	if not _files_under("res://assets/land",paths,["res","tres","remap"]):return ""
	if not FileAccess.file_exists("res://assets/land/lower_slopes.res"):return ""
	paths.sort()
	var digest:=HashingContext.new();digest.start(HashingContext.HASH_SHA256)
	digest.update((SCHEMA+"|"+str(Engine.get_version_info())+"|"+OS.get_name()+"|"+str(ProjectSettings.get_setting("application/config/version",""))+"\n").to_utf8_buffer())
	digest.update(var_to_bytes(floors));digest.update(var_to_bytes(river))
	for path in paths:
		var sum:=FileAccess.get_sha256(path)
		if sum.length()!=64:return ""
		digest.update((path+":"+sum+"\n").to_utf8_buffer())
	return digest.finish().hex_encode()

static func _valid(row: Variant, key: String, w: int, d: int, probe_count: int) -> bool:
	if not row is Dictionary or row.get("key","")!=key or row.get("width",0)!=w or row.get("depth",0)!=d:return false
	var before:Variant=row.get("legacy_basis")
	var heights:Variant=row.get("collision_heights")
	var probes:Variant=row.get("visual_probes")
	if not before is PackedFloat32Array or not heights is PackedFloat32Array or not probes is PackedVector3Array:return false
	if before.size()!=w*d or heights.size()!=w*d or probes.size()!=probe_count:return false
	for value in before:
		if not is_finite(value):return false
	for value in heights:
		if not is_finite(value):return false
	for point in probes:
		if not point.is_finite():return false
	return true

static func read(key: String, w: int, d: int, probe_count: int, path:=PATH) -> Dictionary:
	if key.is_empty() or not FileAccess.file_exists(path):return {}
	var f:=FileAccess.open(path,FileAccess.READ)
	if f==null or f.get_length()<40 or f.get_length()>MAX_BYTES:return {}
	if f.get_32()!=MAGIC:return {}
	var size:=f.get_32()
	if size<=0 or size!=f.get_length()-40:return {}
	var expected:=f.get_buffer(32);var payload:=f.get_buffer(size);f.close()
	if expected!=_digest(payload):return {}
	var row:Variant=bytes_to_var(payload)
	return row if _valid(row,key,w,d,probe_count) else {}

static func write(key: String, w: int, d: int, before: PackedFloat32Array, heights: PackedFloat32Array, probes: PackedVector3Array, path:=PATH) -> bool:
	if key.is_empty():return false
	var row:Dictionary={"key":key,"width":w,"depth":d,"legacy_basis":before,"collision_heights":heights,"visual_probes":probes}
	if not _valid(row,key,w,d,probes.size()):return false
	var payload:=var_to_bytes(row)
	if payload.size()+40>MAX_BYTES:return false
	var destination:=ProjectSettings.globalize_path(path)
	var folder:=destination.get_base_dir()
	if DirAccess.make_dir_recursive_absolute(folder)!=OK and not DirAccess.dir_exists_absolute(folder):return false
	var temporary:=destination+".part"
	var f:=FileAccess.open(temporary,FileAccess.WRITE)
	if f==null:return false
	f.store_32(MAGIC);f.store_32(payload.size());f.store_buffer(_digest(payload));f.store_buffer(payload);f.flush();f.close()
	# Atomic rename; if unsupported or busy, retain the existing cache and
	# rebuild next session. Do not remove a previous valid file first.
	return DirAccess.rename_absolute(temporary,destination)==OK
