extends RefCounted
## Optional authored-source building assembly bake. It caches only immutable
## near/far/door ArrayMeshes and the original value-only body descriptors.
## Never caches scene nodes, placement, quest/door state, lights or live shader
## materials. BuildingMaker reconstructs all nodes through its original _node.
const PACKAGE := preload("res://scripts/land/cache/package_cache.gd")
const FINE := preload("res://scripts/visual/how_fine.gd")
const VERSION := 3
const ROOT := "user://building_assembly_bakes_v3"
const MAX_PACK := 128 * 1024 * 1024
const REQUIRED := ["near", "far", "solids", "springs", "ramps", "lamps", "hulls", "levels", "ties", "route", "loose", "doors", "sockets", "triangles", "far_triangles"]
const SCANS := ["res://scripts/buildings", "res://assets/building_parts", "res://assets/models/kit"]
const FILES := ["res://project.godot", "res://scripts/visual/how_fine.gd", "res://shaders/building.gdshader", "res://shaders/building_glass.gdshader", "res://shaders/contact_shade.gdshader", "res://shaders/glassware.gdshader", "res://assets/textures/weather/weather.png", "res://assets/textures/weather/weather.png.import"]
static var _source := ""
static var _source_checked := false
static var _registry_revision := -1
static var _registry := ""
static var _external := {}
static var _statistics := {"hits":0,"misses":0,"writes":0,"skips":0,"source_ms":0.0}

static func reading() -> bool: return PACKAGE.requested() or not OS.has_feature("template") and "--building-bake-read" in OS.get_cmdline_user_args()
static func writing() -> bool: return not PACKAGE.requested() and not OS.has_feature("template") and "--building-bake-write" in OS.get_cmdline_user_args()
static func active() -> bool: return reading() or writing()
static func stats() -> Dictionary: return _statistics.duplicate(true)

static func pure(v:Variant) -> bool:
	match typeof(v):
		TYPE_OBJECT, TYPE_RID, TYPE_CALLABLE, TYPE_SIGNAL: return false
		TYPE_ARRAY:
			for x in v:
				if not pure(x): return false
		TYPE_DICTIONARY:
			for k in v:
				if not pure(k) or not pure(v[k]): return false
	return true

static func _digest(data:Variant) -> String:
	var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(var_to_bytes(data));return h.finish().hex_encode()

static func _paths(folder:String,out:Array[String]) -> bool:
	var dir:=DirAccess.open(folder)
	if dir==null:return false
	for n in dir.get_directories():
		if n.begins_with("."): continue
		if not _paths(folder.path_join(n),out):return false
	for f in dir.get_files():out.append(folder.path_join(f))
	return true

# Source-only proof: do not trust path/name timestamps or promise portable
# shipped prebakes before a package manifest is independently certified.
static func source_context() -> String:
	# Compiled exports never scan source paths or rely on user-cache files.
	if PACKAGE.requested():
		var gate=PACKAGE.shared(FINE.lite,FINE.plain_materials(),FINE.handheld)
		return gate.building_source() if gate!=null else ""
	if OS.has_feature("template"):return ""
	if _source_checked:return _source
	_source_checked=true
	var start:=Time.get_ticks_usec()
	var paths:Array[String]=[]
	for p:String in FILES:paths.append(p)
	for d:String in SCANS:
		if not _paths(d,paths):return ""
	# The actual imported mesh/texture payloads are part of the dependency
	# fingerprint, not just the original .glb and import setting names.
	var imported:Array[String]=[]
	for path in paths:
		if path.ends_with(".import"):
			var cfg:=ConfigFile.new()
			if cfg.load(path)!=OK:return ""
			for dest in cfg.get_value("deps","dest_files",[]):
				if dest is String and not imported.has(dest):imported.append(dest)
	paths.append_array(imported)
	paths.sort()
	var rows:Array=[]
	for p in paths:
		var checksum:=FileAccess.get_sha256(p)
		if checksum.is_empty():return ""
		rows.append([p,checksum])
	_source=_digest([VERSION,Engine.get_version_info(),rows])
	_statistics.source_ms=float(Time.get_ticks_usec()-start)/1000.0
	return _source

# Preserve insertion order of slots/pieces; it changes the seeded weighted
# selection. Unknown runtime callbacks, closures or bound objects fail closed.
static func _registry_context(pieces) -> String:
	pieces._gather()
	var revision:int=pieces._bake_revision
	if revision==_registry_revision:return _registry
	_registry_revision=revision;_registry=""
	var rows:Array=[]
	for slot in pieces._all:
		for piece in pieces._all[slot]:
			var p:Dictionary=pieces._all[slot][piece]
			var cb:Callable=p.get("make",Callable())
			var target=cb.get_object()
			if not cb.is_valid() or not target is Script or not target.resource_path.begins_with("res://scripts/buildings/") or str(cb.get_method()).begins_with("<"):return ""
			var params:=p.duplicate(true);params.erase("make")
			var bound:=cb.get_bound_arguments()
			if not pure(params) or not pure(bound):return ""
			# Only imported source meshes inside the fingerprinted art roots can
			# participate. Arbitrary authored scenes or external paths fall back.
			if str(cb.get_method())=="_model" and (bound.is_empty() or not bound[0] is String or not _source_model_path(bound[0])):return ""
			rows.append([slot,piece,target.resource_path,str(cb.get_method()),bound,params])
	_registry=_digest(rows)
	return _registry

static func key(plan:Dictionary,pieces,lite:bool,plain:bool) -> String:
	if not active() or not pure(plan) or not plan.get("finishes",{}).is_empty():return ""
	var source:=source_context();var registry:=_registry_context(pieces)
	if source.is_empty() or registry.is_empty():
		_statistics.skips+=1;return ""
	return _digest([VERSION,source,registry,lite,plain,plan])

static func path_for(key_:String) -> String: return ROOT.path_join(key_+".res")

static func _source_model_path(source:String) -> bool:
	return (source.begins_with("res://assets/building_parts/") or source.begins_with("res://assets/models/kit/")) and source.get_extension().to_lower() in ["glb","gltf","obj"]

static func _external_path(path:String) -> bool:
	return "::" in path and _source_model_path(path.get_slice("::",0))

static func _material_descriptor(mat:Material,current:Dictionary) -> Dictionary:
	if mat==null:return {"kind":"null"}
	for label in current:
		if current[label]==mat:return {"kind":label}
	# Imported submaterials have stable source paths, but cannot generally be
	# loaded directly until the original packed scene's resources exist.
	if _external_path(mat.resource_path):return {"kind":"external","path":mat.resource_path,"name":mat.resource_name,"class":mat.get_class()}
	return {}

static func _resolve_external(desc:Dictionary) -> Material:
	var path:=str(desc.get("path",""))
	if not _external_path(path):return null
	if _external.has(path):return _external[path]
	var source:=path.get_slice("::",0)
	if not ResourceLoader.exists(source):return null
	var resource:=load(source)
	var found:Material
	if resource is PackedScene:
		var node:Node=resource.instantiate()
		if node==null:return null
		for m:MeshInstance3D in ([node] if node is MeshInstance3D else []) + node.find_children("*","MeshInstance3D",true,false):
			if m.mesh==null:continue
			for j in m.mesh.get_surface_count():
				var actual:=m.get_active_material(j)
				if actual and actual.resource_path==path and actual.resource_name==desc.get("name","") and actual.get_class()==desc.get("class",""):
					found=actual;break
			if found:break
		node.free()
	elif resource is Mesh:
		for j in resource.get_surface_count():
			var actual:Material=resource.surface_get_material(j)
			if actual and actual.resource_path==path and actual.resource_name==desc.get("name","") and actual.get_class()==desc.get("class",""):found=actual;break
	if found:_external[path]=found
	return found

static func _save_mesh(mesh:ArrayMesh,current:Dictionary) -> Dictionary:
	if mesh==null:return {}
	var clone:=mesh.duplicate() as ArrayMesh
	if clone==null or clone.get_surface_count()!=mesh.get_surface_count():return {}
	var descriptors:Array=[]
	for i in mesh.get_surface_count():
		var mat:=mesh.surface_get_material(i)
		var desc:=_material_descriptor(mat,current)
		if desc.is_empty():return {}
		desc["surface_name"]=mesh.surface_get_name(i)
		descriptors.append(desc)
		clone.surface_set_material(i,null)
		# Instance IDs are process-local debug labels, not geometry identities.
		if str(desc.surface_name).begins_with("own:"):clone.surface_set_name(i,"own:source_material")
	return {"mesh":clone,"materials":descriptors}

static func _read_mesh(row:Dictionary,current:Dictionary,material_names:Dictionary) -> ArrayMesh:
	var mesh:=row.get("mesh") as ArrayMesh
	var descriptors:Variant=row.get("materials")
	if mesh==null or not descriptors is Array or descriptors.size()!=mesh.get_surface_count():return null
	for i in descriptors.size():
		var d:Variant=descriptors[i]
		if not d is Dictionary:return null
		var label:=str(d.get("kind",""));var mat:Material
		if label=="external":mat=_resolve_external(d)
		elif label!="null":mat=current.get(label) as Material
		if label!="null" and mat==null:return null
		mesh.surface_set_material(i,mat)
		var surface_name:=str(d.get("surface_name",""))
		if surface_name.begins_with("own:"):
			var original:=surface_name
			surface_name="own:%d" % (mat.get_instance_id() if mat else 0)
			if material_names.has(original) and material_names[original]!=surface_name:return null
			material_names[original]=surface_name
		mesh.surface_set_name(i,surface_name)
	return mesh

static func _pack(built:Dictionary,final_order:Dictionary,current:Dictionary) -> Dictionary:
	if not pure(final_order):return {}
	for k in REQUIRED:
		if not built.has(k):return {}
	var meta:=built.duplicate(false)
	meta.erase("near");meta.erase("far");meta.erase("doors")
	if not pure(meta):return {}
	# Binary Variant bytes retain ordered dictionaries and typed arrays exactly;
	# ResourceSaver's nested metadata dictionary serialization can normalize
	# container types/order, which changes actual bridge and socket contracts.
	var out:={"meta":var_to_bytes(meta),"order_after":var_to_bytes(final_order),"near":_save_mesh(built.near,current),"far":_save_mesh(built.far,current),"doors":[]}
	if out.near.is_empty() or out.far.is_empty():return {}
	for door:Dictionary in built.doors:
		var value:=door.duplicate(false);value.erase("mesh")
		if not pure(value):return {}
		var leaf:=_save_mesh(door.mesh,current)
		if leaf.is_empty():return {}
		out.doors.append({"meta":var_to_bytes(value),"mesh":leaf})
	return out

static func _unpack(payload:Dictionary,materials:Callable) -> Dictionary:
	if not payload.has_all(["meta","order_after","near","far","doors"]) or not payload.meta is PackedByteArray or not payload.order_after is PackedByteArray or not payload.near is Dictionary or not payload.far is Dictionary or not payload.doors is Array:return {}
	var out:Variant=bytes_to_var(payload.meta)
	var final_order:Variant=bytes_to_var(payload.order_after)
	if not out is Dictionary or not pure(out) or not final_order is Dictionary or not pure(final_order):return {}
	# _one() annotates the live plan during construction (slopes_from). The
	# cached initial placement must expose precisely the same final metadata.
	var current:Dictionary=materials.call(final_order)
	for k in REQUIRED:
		if not k in ["near","far","doors"] and not out.has(k): return {}
	var material_names:={}
	out["near"]=_read_mesh(payload.near,current,material_names);out["far"]=_read_mesh(payload.far,current,material_names)
	if out.near==null or out.far==null:return {}
	out["doors"]=[]
	for d in payload.doors:
		if not d is Dictionary or not d.get("mesh") is Dictionary or not d.get("meta") is PackedByteArray:return {}
		var value:Variant=bytes_to_var(d.meta)
		if not value is Dictionary or not pure(value) or not value.has_all(["at","size","rest"]):return {}
		value["mesh"]=_read_mesh(d.mesh,current,material_names)
		if value.mesh==null:return {}
		out.doors.append(value)
	# Shape's loose-piece metadata may use own:<runtime material id> for an
	# imported plant. Rebind exactly like a fresh procedural build in this
	# process rather than handing stale IDs from the bake process to the body.
	if not out.loose is Array:return {}
	for item in out.loose:
		if not item is Dictionary:return {}
		var finish:=str(item.get("finish",""))
		if finish.begins_with("own:"):
			if not material_names.has(finish):return {}
			item.finish=material_names[finish]
	return {"built":out,"order":final_order}

static func read(key_:String,materials:Callable) -> Dictionary:
	if not reading() or key_.is_empty():return {}
	if PACKAGE.requested():
		var gate=PACKAGE.shared(FINE.lite,FINE.plain_materials(),FINE.handheld)
		var payload:Dictionary=gate.building_payload(key_,VERSION,source_context()) if gate!=null else {}
		var restored:Dictionary=_unpack(payload,materials) if not payload.is_empty() else {}
		if restored.is_empty():_statistics.misses+=1
		else:_statistics.hits+=1
		return restored
	var path:=path_for(key_);var result:Dictionary={}
	if FileAccess.file_exists(path) and FileAccess.file_exists(path+".sha256"):
		var f:=FileAccess.open(path,FileAccess.READ)
		if f!=null:
			var size:=f.get_length();f.close()
			var side:=FileAccess.open(path+".sha256",FileAccess.READ)
			var digest:=""
			if side!=null:
				if side.get_length()<=128:digest=side.get_as_text().strip_edges()
				side.close()
			if size>0 and size<=MAX_PACK and digest.length()==64 and digest==FileAccess.get_sha256(path):
				var pack:=ResourceLoader.load(path,"Resource",ResourceLoader.CACHE_MODE_IGNORE)
				if pack!=null and pack.get_meta("version",0)==VERSION and pack.get_meta("key","")==key_ and pack.get_meta("source","")==source_context():
					var payload=pack.get_meta("payload",{})
					if payload is Dictionary:result=_unpack(payload,materials)
	if result.is_empty():_statistics.misses+=1
	else:_statistics.hits+=1
	return result

static func store(key_:String,built:Dictionary,final_order:Dictionary,current:Dictionary) -> bool:
	if not writing() or key_.is_empty():return false
	var payload:=_pack(built,final_order,current)
	if payload.is_empty():_statistics.skips+=1;return false
	if DirAccess.make_dir_recursive_absolute(ROOT)!=OK:return false
	var path:=path_for(key_);var suffix:=".%d.%d.tmp" % [OS.get_process_id(),Time.get_ticks_usec()];var temp:=path+suffix+".res"
	var pack:=Resource.new();pack.set_meta("version",VERSION);pack.set_meta("key",key_);pack.set_meta("source",source_context());pack.set_meta("payload",payload)
	if ResourceSaver.save(pack,temp,ResourceSaver.FLAG_COMPRESS)!=OK:return false
	var sha:=FileAccess.get_sha256(temp)
	var hash_temp:=path+suffix+".sha256";var side:=FileAccess.open(hash_temp,FileAccess.WRITE)
	if sha.is_empty() or side==null:DirAccess.remove_absolute(temp);return false
	side.store_string(sha);side.close()
	if DirAccess.rename_absolute(temp,path)!=OK:DirAccess.remove_absolute(temp);DirAccess.remove_absolute(hash_temp);return false
	if DirAccess.rename_absolute(hash_temp,path+".sha256")!=OK:DirAccess.remove_absolute(hash_temp);return false
	_statistics.writes+=1
	return true
