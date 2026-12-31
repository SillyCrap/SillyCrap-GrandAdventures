extends RefCounted
## Author-only inventory of a split tree already staged in its future
## immutable package paths. Does not write a signature, alter certificate,
## certify any owner or activate gameplay. The complete combined native
## author must bind this exact typed record into its new tested scope.
const DATA=preload("res://scripts/land/bound_slope_data.gd")
const SPLIT=preload("res://scripts/land/slope_split_reader.gd")
const PLAIN=preload("res://scripts/land/slope_plain_reader.gd")
static func collect(owner:String)->Dictionary:
	if not OS.is_debug_build() or OS.has_feature("template") or not owner in ["lower","high"]:return {}
	var root:=DATA.ROOT;var source:=DATA.LOWER if owner=="lower" else DATA.HIGH
	var dir:="terrain_split/"+owner+"/split/";var plain:="terrain_split/"+owner+"/plain/"
	var source_sha:=FileAccess.get_sha256(source)
	var digest:=FileAccess.get_sha256(root+dir+"index.res")
	var plain_digest:=FileAccess.get_sha256(root+plain+"index.res")
	var reader:=SPLIT.new();var sky:=PLAIN.new()
	if not reader.open_index(source,root+dir.trim_suffix("/"),digest,0) or not sky.open(reader,digest,root+plain.trim_suffix("/"),plain_digest):return {}
	var plan:=reader.manifest()
	var names:Array=[dir+"index.res",plain+"index.res",dir+plan.header.path]
	for row in plan.mesh_rows+plan.scatter_rows:names.append(dir+row.path)
	for row in sky.manifest().rows:names.append(plain+row.path)
	if owner=="high":names.append("terrain_stream/high_prepared.res")
	var inventory:Dictionary={}
	for name in names:
		var size:=SPLIT.file_size(root+name)
		var sha:=FileAccess.get_sha256(root+name)
		if inventory.has(name) or size<=0 or not SPLIT.hash_ok(sha):return {}
		inventory[name]={"sha256":sha,"bytes":size}
	var record:Dictionary={"source_sha":source_sha,"split_index_sha":digest,"plain_index_sha":plain_digest,"mesh_cells":plan.mesh_rows.size(),"scatter_cells":plan.scatter_rows.size()}
	if DATA.open_bound_data(owner,record,inventory,source_sha)==null:return {}
	return {"record":record,"artifacts":inventory,"actual_native_host_verified":false}
