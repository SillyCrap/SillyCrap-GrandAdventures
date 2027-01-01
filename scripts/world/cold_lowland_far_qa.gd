extends RefCounted
## Exact source-only native visual shells from actual original mounted
## owner snapshots. No bodies, checkpoint authority or actor state.
const QUERY=preload("res://scripts/world/cold_region_query_qa.gd")
const HOME=preload("res://scripts/world/home_lowland_interest.gd")
const NAMED=preload("res://scripts/world/bound_named_checkpoint_qa.gd")
const BAKE=preload("res://scripts/buildings/assembly_bake.gd")
const FLAG="--qa-cold-lowland-far"
const RECORDS={"jade":["d246c0706d88b8f541cb2fde0e47f0d016e0abdf023ecf6cd4c8a0131f612ba7",661],"bog":["bd59711db0fe78ec0261058461e9728e2bef5da6a1e3d67a331c66072852122a",748]}
static var _shells:Dictionary={}
static func allowed()->bool:return QUERY.allowed() and FLAG in OS.get_cmdline_user_args() and OS.is_debug_build() and not OS.has_feature("template")
static func clear():
 for n in _shells.values():
  if is_instance_valid(n):n.free()
 _shells.clear()
static func take(who:String)->Node3D:
 var n:Node3D=_shells.get(who)
 _shells.erase(who);return n
static func select(who:String,native_owner:String,config:Dictionary,inventory:Dictionary,actual_box:AABB)->bool:
 var mode:String=config.get("bound_actual_mode","")
 var selected:Array=config.get("lower_active",{}).get("seats",[])
 if selected.is_empty() or not selected.all(func(row):return row is Dictionary and row.get("at") is Vector3 and row.at.is_finite()):return false
 var points:Array=selected.map(func(row):return row.at)
 var saved:=NAMED.saved_interest(config,inventory)
 if not saved.get("ok",false):return false
 points.append_array(saved.points)
 for row in config.get("lower_active",{}).get("pins",[]):
  if not row.get("registration_only",false):points.append(row.at)
 if points.all(func(p):return p is Vector3 and HOME.inside(p)):return true
 if not allowed() or mode!="offline_continue" or not exact_saved_key_scope(saved):return false
 var observed:=NAMED._registry(inventory)
 if observed.is_empty():return false
 # Actual read-only surveyed physical owner for all five durable seats,
 # including inactive seats, wins over map rectangles or guesses.
 for key in saved.keys:
  var owners=observed.registry.owners.get(key)
  if not owners is Array or owners.size()!=5 or native_owner in owners:return false
 # Verify any actual selected companion/start without an independently
 # surveyed owner conservatively; no arbitrary unknown physical overlap.
 for p in points:
  if not p is Vector3 or not p.is_finite():return false
  if actual_box.grow(.55).has_point(p):
   var other_proved:=false
   for key in saved.keys:
    var pads:PackedVector3Array=observed.registry.pads.get(key,PackedVector3Array())
    if pads.has(p):other_proved=true;break
   if not other_proved:return false
 return _prepare(who)
# Five durable actual saved seat rows are mandatory. A separately
# authenticated unresolved native Mine proposal can append its genuine
# surveyed checkpoint aliases; arbitrary extra keys remain refused.
# The caller still checks every key's registered five physical owners.
static func exact_saved_key_scope(saved:Dictionary)->bool:
 var points:Variant=saved.get("points")
 var keys:Variant=saved.get("keys")
 var pending:Variant=saved.get("pending_native_mine",{})
 if not points is Array or points.size()!=5 or not keys is Array or keys.size()<5 or not keys.all(func(k):return k is Vector3i) or not pending is Dictionary:return false
 var durable:Array=keys.slice(0,5)
 if pending.is_empty():return keys==durable
 var aliases:Variant=pending.get("aliases")
 if not aliases is Array or aliases.is_empty() or not aliases.all(func(k):return k is Vector3i):return false
 var required:Array=durable.duplicate()
 for alias in aliases:
  if not required.has(alias):required.append(alias)
 return keys==required
static func _prepare(who:String)->bool:
 if not allowed() or not RECORDS.has(who):return false
 if _shells.has(who):return true
 var r:Array=RECORDS[who];var path="user://"+who+"-original-far-lowland.draft.scn"
 if FileAccess.get_sha256(path)!=r[0] or not ResourceLoader.exists(path,"PackedScene"):return false
 var scene:PackedScene=ResourceLoader.load(path,"PackedScene",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
 if scene==null:return false
 var node:Node3D=scene.instantiate()
 if node==null or node.get_script()!=null or node.get_child_count()!=r[1] or node.get_meta("source_only",false)!=true or node.get_meta("physical_authority",true)!=false or node.get_meta("native_region","")!=who or node.get_meta("source_context",{})!=QUERY.current_identity(who) or node.get_meta("building_context","")!=BAKE.source_context() or not node.find_children("*","CollisionObject3D",true,false).is_empty():
  if is_instance_valid(node):node.free()
  return false
 var exact:Variant=node.get_meta("owner_source_files",{})
 if not exact is Dictionary or exact.is_empty():node.free();return false
 for source in exact:
  if not source is String or not source.begins_with("res://scripts/") or source.contains("..") or FileAccess.get_sha256(source)!=exact[source]:node.free();return false
 for v in node.get_children():
  if v.has_meta("source_qa_rebind_native_tread") and v is GeometryInstance3D and v.material_override is ShaderMaterial:load("res://scripts/land/tread.gd").tell(v.material_override)
 node.name="Original"+who.capitalize()+"FarVisualsSourceQA"
 _shells[who]=node
 return true
