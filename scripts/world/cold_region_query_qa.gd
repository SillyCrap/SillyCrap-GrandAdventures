extends RefCounted
## Source-only exact immutable procedural region query header. This is
## height interpolation metadata, never a physical floor or route permit.
## The live owner still builds its original plan and must prove equality.
const ID=preload("res://scripts/land/cache/region_cache_identity.gd")
const GROUND=preload("res://scripts/land/ground.gd")
const LOWER=preload("res://scripts/world/lower_slopes.gd")
const AUTHORITY=preload("res://scripts/world/bound_region_authority.gd")
const FLAG="--qa-cold-lowland-query"
const DIREC="user://cold-region-query-qa/"
static var _headers:Dictionary={}
static var _permits:Dictionary={}

static func allowed()->bool:
 return OS.is_debug_build() and not OS.has_feature("template") and FLAG in OS.get_cmdline_user_args()

static func current_identity(region:String)->Dictionary:
 if not ID.REGIONS.has(region) or not LOWER.there():return {}
 var dep:Dictionary=ID.dependencies(region)
 var cells:Dictionary=ID.region_cells(LOWER.query_bake(),region)
 var version:=Engine.get_version_info()
 if dep.is_empty() or cells.is_empty():return {}
 return {"schema":1,"region":region,"engine_hash":version.hash,"engine":version.string,"dependencies_sha":dep.sha,"dependency_count":dep.count,"lower_cells_sha":cells.sha,"lower_cell_count":cells.count,"raw_lower_sha":FileAccess.get_sha256(LOWER.FILE)}

static func install(region:String)->bool:
 if not allowed() or not ID.REGIONS.has(region):return false
 if _headers.has(region):return true
 var source:=current_identity(region)
 if source.is_empty():return false
 var path:=DIREC+region+".res"
 if not ResourceLoader.exists(path):return false
 var r:Resource=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
 if r==null or r.get_script()!=null or r.get_meta("authority",true)!=false or r.get_meta("source",{})!=source:return false
 var data:Dictionary=r.get_meta("height_grid",{})
 if data.size()!=5 or not data.has_all(["w","d","step","from","h"]):return false
 if not data.w is int or not data.d is int or data.w<2 or data.d<2 or data.w>8192 or data.d>8192 or data.w*data.d>2000000 or not data.step is float or not is_finite(data.step) or data.step<=0.0 or not data.from is Vector2 or not data.from.is_finite() or not data.h is PackedFloat32Array or data.h.size()!=data.w*data.d:return false
 if r.get_meta("grid_sha","")!=ID.sha(var_to_bytes(data)):return false
 for h in data.h:
  if not is_finite(h):return false
 return _install_grid(region,data)

static func _install_grid(region:String,data:Dictionary)->bool:
 var ground=GROUND.new(data.from,Vector2(data.w-1,data.d-1)*data.step,data.step)
 if ground.w!=data.w or ground.d!=data.d:return false
 ground.h=data.h
 _headers[region]=ground
 return true

static func install_certified(region:String,grid:Dictionary,permit:RefCounted)->bool:
 return AUTHORITY.compiled(permit) and _install_context(region,grid,permit)

static func install_review(region:String,grid:Dictionary,context:RefCounted)->bool:
 return AUTHORITY.review(context) and _install_context(region,grid,context)

static func _install_context(region:String,grid:Dictionary,permit:RefCounted)->bool:
 if region not in ["bog","jade"] or not AUTHORITY.accepts(permit):return false
 var binding:Dictionary=permit.bound_region_binding(region)
 if binding.is_empty() or binding.record.get("height_grid",{})!=grid:return false
 if grid.size()!=5 or not grid.has_all(["w","d","step","from","h"]):return false
 if not grid.w is int or not grid.d is int or grid.w<2 or grid.d<2 or grid.w>8192 or grid.d>8192 or grid.w*grid.d>2000000 or not grid.step is float or not is_finite(grid.step) or grid.step<=0. or not grid.from is Vector2 or not grid.from.is_finite() or not grid.h is PackedFloat32Array or grid.h.size()!=grid.w*grid.d:return false
 for h in grid.h:
  if not is_finite(h):return false
 if _headers.has(region):
  return _permits.has(region) and _permits[region].permit==permit and _permits[region].record==binding.record and runtime_allowed(region)
 if not _install_grid(region,grid):return false
 _permits[region]={"permit":permit,"record":binding.record}
 return true

static func runtime_allowed(region:String)->bool:
 if not _permits.has(region):return allowed()
 var row:Dictionary=_permits[region]
 return row.permit.valid_bound_region_runtime(region)

static func height(region:String,x:float,z:float)->float:
 if not runtime_allowed(region):return NAN
 var g=_headers.get(region)
 return g.height(x,z) if g!=null else NAN

static func exact(region:String,land)->bool:
 var ground=_headers.get(region)
 return runtime_allowed(region) and ground!=null and land!=null and land.g.from==ground.from and land.g.step==ground.step and land.g.w==ground.w and land.g.d==ground.d and land.g.h==ground.h

static func remove_review(region:String,ctx:RefCounted)->void:
 if AUTHORITY.review(ctx):_remove_context(region,ctx)
static func remove_certified(region:String,permit:RefCounted)->void:
 if AUTHORITY.compiled(permit):_remove_context(region,permit)
static func _remove_context(region:String,permit:RefCounted)->void:
 if _permits.has(region) and _permits[region].permit==permit:
  _headers.erase(region);_permits.erase(region)

static func reset()->void:_headers.clear();_permits.clear()
