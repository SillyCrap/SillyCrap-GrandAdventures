extends RefCounted
## Offline/audit only: exact prepared high terrain from the original
## runtime Bee-lantis cut. Does not change MountainRock.put_up(), default
## build, per-quality bowl trees, or grant stream/route admission.
const SOURCE := "res://assets/land/high_mountain.res"
const PREFLIGHT_FILES := [
 "res://scripts/land/baked_land.gd",
 "res://scripts/world/mountain_rock.gd",
 "res://scripts/bee_latis_path.gd",
]
const SCHEMA := 1
const UNDER := 1.7
const STEEP := 2.6
const META := "prepared_high_audit"

static func _hash(value:Variant)->String:
 var context:=HashingContext.new()
 context.start(HashingContext.HASH_SHA256)
 if not _feed(context,value):return ""
 return context.finish().hex_encode()

# Canonical typed data, not resource-object serialization/instance IDs.
# Exact original mesh channels, formats, LOD arrays, bounds and scatter
# transform/snow/buffer data. Unexpected inline material/object fails closed.
static func _feed(context:HashingContext,value:Variant)->bool:
 if value==null:
  context.update(var_to_bytes(null));return true
 if value is Dictionary:
  var keys:Array=value.keys()
  keys.sort_custom(func(a,b):return str(a)<str(b))
  context.update(var_to_bytes(["D",keys.size()]))
  for key in keys:
   if not _feed(context,key) or not _feed(context,value[key]):return false
  return true
 if value is Array:
  context.update(var_to_bytes(["A",value.size()]))
  for item in value:
   if not _feed(context,item):return false
  return true
 if value is ArrayMesh:
  var mesh:ArrayMesh=value
  context.update(var_to_bytes(["M",mesh.get_surface_count(),mesh.get_aabb(),mesh.custom_aabb,mesh.lightmap_size_hint,mesh.get_blend_shape_count(),mesh.blend_shape_mode,mesh.resource_name,mesh.resource_local_to_scene]))
  # Godot 4.8 has no public surface_get_lods(). The actual stored surface
  # dictionaries contain original compressed arrays and LOD index data.
  if not _feed(context,mesh.get("_surfaces")):return false
  var meta:={}
  for key in mesh.get_meta_list():meta[key]=mesh.get_meta(key)
  if not _feed(context,meta) or not _feed(context,mesh.shadow_mesh):return false
  for i in mesh.get_blend_shape_count():
   if not _feed(context,mesh.get_blend_shape_name(i)):return false
  for i in mesh.get_surface_count():
   if mesh.surface_get_material(i)!=null:return false # original SKIN overrides paint
   if not _feed(context,[mesh.surface_get_name(i),mesh.surface_get_primitive_type(i),mesh.surface_get_format(i),mesh.surface_get_arrays(i),mesh.surface_get_blend_shape_arrays(i),mesh.surface_get_array_len(i),mesh.surface_get_array_index_len(i)]):return false
  return true
 if typeof(value)==TYPE_OBJECT or typeof(value)==TYPE_CALLABLE or typeof(value)==TYPE_SIGNAL or typeof(value)==TYPE_RID:return false
 context.update(var_to_bytes(value))
 return true

static func components(it:Resource)->Dictionary:
 if not is_instance_valid(it):return {}
 var result:={}
 result.grid=_hash([it.w,it.d,it.step,it.from,it.h,it.lies,it.maps,it.order])
 result.cells=_hash(it.cells)
 result.scatter=_hash(it.strewn)
 result.notes=_hash(it.notes)
 for key in result:
  if String(result[key]).is_empty():return {}
 result.combined=_hash(result)
 return result

static func generation()->Dictionary:
 var source_sha:=FileAccess.get_sha256(SOURCE)
 if source_sha.is_empty():return {}
 var scripts:={}
 for path in PREFLIGHT_FILES:
  var digest:=FileAccess.get_sha256(path)
  if digest.is_empty():return {}
  scripts[path]=digest
 var rock=load("res://scripts/world/mountain_rock.gd")
 var cuts:Array=rock.bee_lantis()
 if cuts.is_empty():return {}
 var version:=Engine.get_version_info()
 var identity:={"schema":SCHEMA,"source":SOURCE,"source_sha":source_sha,"scripts":scripts,
  "engine":{"major":version.major,"minor":version.minor,"patch":version.patch,"hash":version.hash},
  "cut_segments":cuts,"under":UNDER,"steep":STEEP}
 identity.fingerprint=_hash(identity)
 return identity

static func prepare()->Dictionary:
 var identity:=generation()
 if identity.is_empty():return {"ok":false,"reason":"missing_source_identity"}
 var it:Resource=ResourceLoader.load(SOURCE,"",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
 if not is_instance_valid(it) or it.has_meta(META):return {"ok":false,"reason":"invalid_original"}
 var before:=components(it)
 if before.is_empty():return {"ok":false,"reason":"unsupported_source_data"}
 # Exactly the original MountainRock order; no BeeBowl.trees here.
 it.ours()
 it.press(identity.cut_segments,UNDER,STEEP)
 var after:=components(it)
 if after.is_empty() or before==after:return {"ok":false,"reason":"unexpected_no_cut"}
 it.set_meta(META,{"identity":identity,"components":after,"native_route_certificate":false,
  "admission_owner_verified":false,"bowl_trees_included":false})
 return {"ok":true,"resource":it,"identity":identity,"raw":before,"prepared":after}

static func save_draft(result:Dictionary,path:String)->Error:
 if not result.get("ok",false) or not path.begins_with("user://") or not path.ends_with(".prepared-draft.res") or ".." in path:
  return ERR_INVALID_PARAMETER
 var it:Resource=result.get("resource")
 if not is_instance_valid(it) or not it.has_meta(META):return ERR_INVALID_PARAMETER
 # Never smuggle approval or per-quality appended trees into draft.
 if not verify_draft(it):return ERR_INVALID_DATA
 return ResourceSaver.save(it,path,ResourceSaver.FLAG_COMPRESS)

static func verify_draft(it:Resource)->bool:
 if not is_instance_valid(it) or not it.has_meta(META):return false
 var meta:Variant=it.get_meta(META)
 if not meta is Dictionary or meta.get("native_route_certificate",true) or meta.get("admission_owner_verified",true) or meta.get("bowl_trees_included",true):return false
 var expected:=generation()
 if expected.is_empty() or meta.get("identity",{})!=expected:return false
 var actual:=components(it)
 return not actual.is_empty() and actual==meta.get("components",{})

# Exact per-kind prefix retained; native BeeBowl.trees appends new batches.
# Merely a comparison helper: no separate runtime publisher here.
static func appended(before:Dictionary,after:Dictionary)->Dictionary:
 var extra:={}
 for kind in before:
  if not after.has(kind) or after[kind].size()<before[kind].size():return {"ok":false}
  for i in before[kind].size():
   if _hash(before[kind][i])!=_hash(after[kind][i]):return {"ok":false}
 for kind in after:
  var count:int=before.get(kind,[]).size()
  if after[kind].size()>count:extra[kind]=after[kind].slice(count)
 return {"ok":true,"rows":extra,"digest":_hash(extra)}
