extends RefCounted
## Source-only compact original fixed land providers. Each source exact
## native survey and authored far scene is independently verified; this is
## not a packaged signature or production collision authorization.
const NAMED=preload("res://scripts/world/bound_named_checkpoint_qa.gd")
const SPLIT=preload("res://scripts/land/slope_split_reader.gd")
const BAKED=preload("res://scripts/land/baked_land.gd")
const FINE=preload("res://scripts/visual/how_fine.gd")
const FLAG="--qa-cold-fixed-high-land"
const FAR_FLAG="--qa-cold-fixed-far-visibility"
const HOME=preload("res://scripts/world/stump_home.gd")
const RECORDS={
 "saddle":["res://scripts/world/saddle_land.gd","SaddleLand","res://assets/land/saddle.res","853f2aca0f05cbfe9ac3c9727d3a52cb48f501f299ee891a3595d670a9ac0027","d79539ff95a3c5ed5277d5d9b03670798bb695a73d1ce98892131ccd2d603576","fafb36061ee6b9bd97485652f31c86e2a7bd02d0e6b55403dd7cee9e27805fbc","9e6d18c62ce3dee8da5db683c84555de6980e4d8b6b3fac30f6adba61dfef25f",161,["lantern_pass","wind_bell"],"independent:HighMountain/Saddle/SaddleLand/Ground",24],
 "monk":["res://scripts/world/monk_land.gd","MonkLand","res://assets/land/monk_forest.res","99deb9d2ef3cdcf4d813087bbdd6b0f6d4a29d049830ad1afbdaa4b02dbc4bed","180eeafc2c5c92cbea55c43497967fdb450464016467ec36dbfc9e69629171ba","3a50d4dbc5f4f6952784bec0bf72ab59c7568ec0bf56142a911da0987ea12bac","27bebfaa66496b37a496258db9a92f1bb5dad9a247bb919ecb81ddae3e3a71d0",541,["monk_forest"],"independent:HighMountain/MonkForest/MonkLand/Ground",42],
 "city":["res://scripts/world/city_land.gd","CityLand","res://assets/land/three_lantern_city.res","01e56ba56bab90d753672cccb7f81e77fd50f3b34c9a3afb1b8066ef70850912","85b7c81567c0a0ee4ffb6d39508869e634809fa63eca125afa9e6533f2302115","5a7bd02f248a7a561aeaf3857ef37759cec9e710b2284531b827e61e619932d7","e11606263b9475459ebeb82cf94bd439020e6bc1b08704606dcc0e1e63549916",667,["three_lantern_city"],"independent:HighMountain/Three Lantern City/CityLand/Ground",80]}
const LEAD=235.
static var _headers:Dictionary={}
# Package paths are fixed and the real verified template permit is the only
# source capable of admitting a production owner. No QA cache can confer it.
const OWNER="fixed_high"
const PERMIT="res://scripts/world/verified_world_stream_package.gd"
const ROOT="res://assets/prebaked_cache/region_owners/"
const REVIEW_ROOT="user://bound-region-author/"
const AUTHORITY_PATH="res://scripts/world/bound_region_authority.gd"
static var _certified_choices:Dictionary={}
static func _full_profile(profile:Dictionary)->bool:
 return profile.get("lite")==false and profile.get("plain")==false and profile.get("handheld")==0
static func certified_artifacts(profile:Dictionary={})->PackedStringArray:
 var result:=PackedStringArray(["owner.res"])
 for id in RECORDS:
  result.append(id+"/header.res");result.append(id+"/far.scn")
  if _full_profile(profile):result.append(id+"/vista.scn")
 return result
static func _shape_ok(shape:Variant)->bool:
 return shape is Dictionary and shape.size()==2 and shape.get("count") is int and shape.count>0 and SPLIT.hash_ok(shape.get("sha"))
static func _sites_ok(sites:Variant,ids:Array,owner:String)->bool:
 if not sites is Dictionary or sites.size()!=ids.size() or not sites.has_all(ids):return false
 for id in ids:
  var row=sites[id]
  if not row is Dictionary or not row.get("fire") is String or row.fire.is_empty() or not row.get("center") is Vector3 or not row.center.is_finite() or not row.get("key") is Vector3i or row.key!=Vector3i((row.center*10.).round()) or not row.get("pads") is PackedVector3Array or row.pads.size()!=5 or not row.get("owners") is Array or row.owners.size()!=5 or not row.owners.all(func(v):return v==owner) or not row.get("aliases") is Array or not row.aliases.has(row.key):return false
  for point in row.pads:
   if not point.is_finite() or point.distance_to(row.center)>10.:return false
  for alias in row.aliases:
   if not alias is Vector3i:return false
 return true
static func certified_record_ok(record:Dictionary)->bool:
 if record.size()!=2 or record.get("schema") not in [1,2] or not record.get("regions") is Dictionary or record.regions.size()!=RECORDS.size() or not record.regions.has_all(RECORDS.keys()):return false
 for id in RECORDS:
  var r=record.regions[id];var original:Array=RECORDS[id]
  if not r is Dictionary or r.size()!=(8 if record.schema==2 else 6) or not SPLIT.hash_ok(r.get("raw_sha")) or not r.get("far_rows") is int or r.far_rows<=0 or not r.get("material_rows") is Array or r.material_rows.is_empty() or not _shape_ok(r.get("land_shape")) or not _shape_ok(r.get("owner_shape")) or not _sites_ok(r.get("sites"),original[8],original[9]):return false
  if record.schema==2 and (not r.get("vista_rows") is int or r.vista_rows<=0 or not _shape_ok(r.get("ready_owner_shape"))):return false
  var seen:Dictionary={}
  for i in r.material_rows:
   if not i is int or i<0 or i>=r.far_rows or seen.has(i):return false
   seen[i]=true
 return true
# Authoring flattens exact render geometry/occluders (and lights in
# High Lake) into inert leaf nodes; no gameplay script may accompany them.
static func visual_leaf_ok(child:Node,lights:=false)->bool:
 return (child is GeometryInstance3D or child is OccluderInstance3D or (lights and child is Light3D)) and child.get_child_count()==0 and child.get_script()==null
static func _profile_ok()->bool:
 return (FINE.lite and FINE.plain_materials() and FINE.handheld==1) or (not FINE.lite and not FINE.plain_materials() and FINE.handheld==0)
static func _authority():
 return load(AUTHORITY_PATH) if ResourceLoader.exists(AUTHORITY_PATH,"Script") else null
static func _permit_ok(permit)->bool:
 var authority=_authority()
 return authority!=null and authority.compiled(permit) and _profile_ok()
static func review_ok(ctx)->bool:
 var authority=_authority()
 return authority!=null and authority.review(ctx) and _profile_ok()
static func _artifact(binding:Dictionary,owner:String,rel:String,ctx)->String:
 var artifacts:Dictionary=binding.get("artifacts",{})
 var row:Dictionary=artifacts.get(rel,{})
 var root:=""
 if _permit_ok(ctx):root=ROOT
 elif review_ok(ctx):root=REVIEW_ROOT
 else:return ""
 var path:=root+owner+"/"+rel
 if not SPLIT.hash_ok(row.get("sha256")) or not row.get("bytes") is int and not row.get("bytes") is float or row.bytes<=0:return ""
 if row.get("path")!=path:return ""
 return path if FileAccess.get_sha256(path)==row.sha256 and SPLIT.file_size(path)==int(row.bytes) else ""
static func _selection_points(selection:Dictionary,scope:String,ctx=null)->Array:
 var mode:Variant=selection.get("mode");var arrival:Variant=selection.get("arrival_mode")
 if not mode is String or not arrival is String or selection.get("durable_complete",false)!=true:return []
 if mode in ["offline_fresh","offline_continue"]:
  if arrival!=mode:return []
 elif mode in ["lan_host","lan_guest"]:
  # Role and arrival are distinct: only the actual immutable permit or
  # explicit source-native reviewed selected role may defer a fixed
  # destination. No guessed mode/count or generic LAN bypass.
  if not (_permit_ok(ctx) or review_ok(ctx)) or not selection.get("seats") is Array or ctx.bound_region_selection()!=selection or not ctx.permits_mode(mode,selection.seats.size()):return []
  if arrival not in ["offline_fresh","offline_continue"] or (mode=="lan_guest" and arrival!="offline_fresh"):return []
 else:return []
 var pending:Variant=selection.get("pending_bear")
 if (pending is Dictionary and not pending.is_empty()) or (not pending is Dictionary and (not pending is bool or pending)):return []
 var result:Array=[]
 if not selection.get("positions") is Array or not selection.get("companion") is Dictionary or not selection.get("durable_points") is Array or not selection.get("durable_keys") is Array:return []
 for row in selection.positions:
  if not row is Dictionary:return []
  result.append(row.get("at"))
 if not selection.companion.is_empty():result.append(selection.companion.get("at"))
 result.append_array(selection.durable_points)
 var active:Variant=selection.get("active",{}).get(scope,{})
 if not active is Dictionary or not active.get("seats") is Array or not active.get("pins") is Array or not active.get("cameras") is Array:return []
 for row in active.seats:
  if not row is Dictionary:return []
  result.append(row.get("at"))
 for p in active.cameras:result.append(p)
 for row in active.pins:
  if not row is Dictionary:return []
  if not row.get("registration_only",false):result.append(row.get("at"))
 return result if not result.is_empty() and result.all(func(p):return p is Vector3 and p.is_finite()) else []
static func _registry_matches(sites:Dictionary,registry:Dictionary)->bool:
 if not registry.get("pads") is Dictionary or not registry.get("owners") is Dictionary:return false
 for row in sites.values():
  for key in row.aliases:
   if registry.pads.get(key)!=row.pads or registry.owners.get(key)!=row.owners:return false
 return true
# An original named upper-route site can stand on an independently
# authored fixed settlement floor even though it is not the primary
# checkpoint group recorded by the fixed-land scoped constructor. Bind
# all such exact native sites to that delayed physical owner; the ordinary
# SITES.install and live pad/alias/drop checks still decide READY.
static func _complete_bound_sites(id:String,primary:Dictionary,named:Dictionary,registry:Dictionary)->Dictionary:
 if not RECORDS.has(id) or not NAMED.certified_record_ok({"schema":1,"named":named}):return {}
 var original:Array=RECORDS[id];var owner:String=original[9]
 if not _sites_ok(primary,original[8],owner) or not _registry_matches(primary,registry):return {}
 var result:Dictionary=primary.duplicate(true);var aliases:Dictionary={}
 for row in result.values():
  for key in row.aliases:aliases[key]=true
 for site in named:
  var row:Dictionary=named[site]
  if not owner in row.owners:continue
  # A mixed-owner pad cannot acquire this region's physical authority.
  # Leave its complete original owner resident instead of guessing.
  if not _sites_ok({site:row},[site],owner) or not _registry_matches({site:row},registry):return {}
  if result.has(site):
   var original_row:Dictionary=result[site]
   if original_row.fire!=row.fire or original_row.center!=row.center or original_row.pads!=row.pads or original_row.owners!=row.owners or original_row.aliases.size()!=row.aliases.size() or not original_row.aliases.all(func(k):return row.aliases.has(k)):return {}
   continue
  if not NAMED.SITES.SITES.any(func(authored):return authored[3]==site and authored[0]==row.fire):return {}
  if row.aliases.any(func(key):return aliases.has(key)):return {}
  result[site]=row.duplicate(true)
  for key in row.aliases:aliases[key]=true
 return result
static func _certificate_header(path:String):
 if path.is_empty() or not ResourceLoader.get_dependencies(path).is_empty():return null
 var resource=ResourceLoader.load(path,"Resource",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
 if not resource is Resource or resource.get_script()!=null:return null
 var header=resource.get_meta("data",{})
 if not header is Dictionary or header.size()!=SPLIT.HEADER_FIELDS.size() or not header.has_all(SPLIT.HEADER_FIELDS) or not header.w is int or header.w<2 or not header.d is int or header.d<2 or not header.step is float or not is_finite(header.step) or header.step<=0. or not header.from is Vector2 or not header.from.is_finite() or not header.h is PackedFloat32Array or header.h.size()!=header.w*header.d:return null
 for y in header.h:
  if not is_finite(y):return null
 for k in ["lies","maps","order","notes","source_meta"]:
  if not header[k] is Dictionary or not preload("res://scripts/buildings/assembly_bake.gd").pure(header[k]):return null
 var b=BAKED.new()
 for k in SPLIT.HEADER_FIELDS:
  if k!="source_meta":b.set(k,header[k])
 for k in header.source_meta:b.set_meta(k,header.source_meta[k])
 return b if b.cells.is_empty() and b.strewn.is_empty() else null
static func choose_certified(permit)->Dictionary:
 return _choose_bound(permit,false) if _permit_ok(permit) else {}
static func choose_review(ctx)->Dictionary:
 return _choose_bound(ctx,true) if review_ok(ctx) else {}
static func _choose_bound(ctx,native_review:bool)->Dictionary:
 if (not review_ok(ctx) if native_review else not _permit_ok(ctx)):return {}
 var binding:Dictionary=ctx.bound_region_binding(OWNER)
 if binding.is_empty() or not certified_record_ok(binding.get("record",{})):return {}
 var full:=not FINE.lite
 if binding.record.schema!=(2 if full else 1):return {}
 var selection:Dictionary=ctx.bound_region_selection()
 var points:=_selection_points(selection,"lower",ctx);var upper:=_selection_points(selection,"high",ctx)
 if points.is_empty() or upper.is_empty():return {}
 points.append_array(upper)
 var registry:Dictionary=ctx.registry();var result:Dictionary={}
 var named_binding:Dictionary=ctx.bound_region_binding("named_checkpoints")
 if named_binding.is_empty() or not NAMED.certified_record_ok(named_binding.get("record",{})):return {}
 var named:Dictionary=named_binding.record.named
 for id in RECORDS:
  var r:Dictionary=binding.record.regions[id];var original:Array=RECORDS[id];var script=load(original[0])
  var sites:=_complete_bound_sites(id,r.sites,named,registry)
  if script._land!=null or ResourceLoader.has_cached(original[2]) or FileAccess.get_sha256(original[2])!=r.raw_sha or sites.is_empty():continue
  if selection.durable_keys.any(func(key):return original[9] in registry.owners.get(key,[])):continue
  var header=_certificate_header(_artifact(binding,OWNER,id+"/header.res",ctx))
  var far:=_artifact(binding,OWNER,id+"/far.scn",ctx)
  var skyline:=_artifact(binding,OWNER,id+"/vista.scn",ctx) if full else ""
  if full and skyline.is_empty():continue
  if header==null or far.is_empty() or Array(ResourceLoader.get_dependencies(far)).any(func(p):return original[2] in p):continue
  var lo:=INF;var hi:=-INF
  for y in header.h:lo=minf(lo,y);hi=maxf(hi,y)
  var box:=AABB(Vector3(script.BOX.position.x,lo-20.,script.BOX.position.y),Vector3(script.BOX.size.x,hi-lo+60.,script.BOX.size.y)).grow(6.)
  if points.any(func(q):return box.has_point(q)):continue
  var choice={"id":id,"rows":sites,"interest":{"fresh_local":selection.arrival_mode=="offline_fresh","ordinary_continue":selection.arrival_mode=="offline_continue","points":points.duplicate()},"far":far,"defer_far":false,"record":r.duplicate(true)}
  if native_review:choice.native_review=true;choice.review_context=ctx
  else:choice.certified=true;choice.permit=ctx
  if full:choice.vista=skyline
  _certified_choices[id]=choice.duplicate(true);_headers[id]=header;script._land=header.land()
  result[id]=choice
 return result
static func certified_choice_ok(choice:Dictionary,permit)->bool:
 return _permit_ok(permit) and choice.get("certified",false)==true and choice.get("permit")==permit and _bound_choice_ok(choice,permit)
static func review_choice_ok(choice:Dictionary,ctx)->bool:
 return review_ok(ctx) and choice.get("native_review",false)==true and choice.get("review_context")==ctx and _bound_choice_ok(choice,ctx)
static func _bound_choice_ok(choice:Dictionary,ctx)->bool:
 var id:Variant=choice.get("id")
 if not id is String or not RECORDS.has(id) or not _certified_choices.has(id) or choice!=_certified_choices[id]:return false
 var binding:Dictionary=ctx.bound_region_binding(OWNER)
 var named_binding:Dictionary=ctx.bound_region_binding("named_checkpoints")
 return not binding.is_empty() and binding.record.regions.get(id)==choice.record and not named_binding.is_empty() and _complete_bound_sites(id,choice.record.sites,named_binding.record.named,ctx.registry())==choice.rows
static func _choice_context(choice:Dictionary):
 return choice.get("review_context") if choice.get("native_review",false)==true else choice.get("permit")
static func _choice_ok(choice:Dictionary,ctx)->bool:
 return review_choice_ok(choice,ctx) if choice.get("native_review",false)==true else certified_choice_ok(choice,ctx)
static func full_choice(choice:Dictionary)->bool:
 return (choice.get("certified",false)==true or choice.get("native_review",false)==true) and choice.get("vista") is String and not FINE.lite
static func skyline(choice:Dictionary)->Node3D:
 var ctx=_choice_context(choice)
 if not full_choice(choice) or not _choice_ok(choice,ctx):return null
 var binding:Dictionary=ctx.bound_region_binding(OWNER)
 if binding.record.schema!=2 or choice.vista!=_artifact(binding,OWNER,choice.id+"/vista.scn",ctx):return null
 var scene:PackedScene=ResourceLoader.load(choice.vista,"PackedScene",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
 var node:Node3D=scene.instantiate() if scene!=null else null
 if node==null or node.get_script()!=null or node.get_child_count()!=choice.record.vista_rows or node.get_meta("physical_authority",true)!=false or node.get_meta("native_region","")!=choice.id or node.get_meta("native_profile",{})!={"lite":false,"plain":false,"handheld":0} or not node.find_children("*","CollisionObject3D",true,false).is_empty():
  if is_instance_valid(node):node.free()
  return null
 for child in node.get_children():
  if not visual_leaf_ok(child,true):node.free();return null
  if child.has_meta("source_qa_rebind_native_tread") and child is GeometryInstance3D and child.material_override is ShaderMaterial:load("res://scripts/land/tread.gd").tell(child.material_override)
 return node
static func allowed()->bool:
 return OS.is_debug_build() and not OS.has_feature("template") and FLAG in OS.get_cmdline_user_args() and "--qa-bound-world-main" in OS.get_cmdline_user_args() and FINE.lite and FINE.plain_materials() and FINE.handheld==1
# Only exact original Fresh bunk points, not an outdoor saved yard or
# another region. The original StumpHome.indoors transform, before the
# actual native home is built, preserves the original selected geometry.
static func original_bunk_room(at:Vector3)->bool:
 var p:=Basis(Vector3.UP,PI*.5).inverse()*(at-HOME.WOOD.HOUSE-Vector3.UP*.05)
 return at.is_finite() and Vector2(p.x,p.z).length()<HOME.STUMP.WALL and p.y>-.5 and p.y<5.
static func release(id:String):
 if not _headers.has(id):return
 var script=load(RECORDS[id][0])
 if script._land==_headers[id].land():script._land=null
 _headers.erase(id);_certified_choices.erase(id)
static func reset():
 for id in _headers.keys():release(id)
 _certified_choices.clear()
static func choose(config:Dictionary,inventory:Dictionary)->Dictionary:
 if not allowed() or config.get("bound_actual_mode") not in ["offline_fresh","offline_continue"] or config.get("bound_actual_arrival")!=config.get("bound_actual_mode"):return {}
 var original:=NAMED._registry(inventory);var save_interest:=NAMED.saved_interest(config,inventory)
 if original.is_empty() or not save_interest.get("ok",false):return {}
 var active:Dictionary=config.get("lower_active",{})
 var points:Array=[]
 for row in active.get("seats",[]):
  if not row is Dictionary or not row.get("at") is Vector3:return {}
  points.append(row.at)
 for q in active.get("cameras",[]):
  if not q is Vector3:return {}
  points.append(q)
 for row in active.get("pins",[]):
  if not row.get("registration_only",false):points.append(row.at)
 points.append_array(save_interest.points)
 if points.is_empty() or not points.all(func(q):return q is Vector3 and q.is_finite()):return {}
 var result:Dictionary={}
 for id in RECORDS:
  var r:Array=RECORDS[id];var script=load(r[0])
  if script._land!=null or ResourceLoader.has_cached(r[2]):continue
  # Original surveyed native owner wins over an arbitrary radius. Every
  # saved seat (even inactive) and actual selected physical point remains
  # conservative at the real native owner footprint. The exact source
  # visual shell, not an absent scene, supplies distant visibility.
  if save_interest.keys.any(func(key):return r[9] in original.registry.owners.get(key,[])):continue
  var rows:Dictionary={}
  for site in r[8]:
   var row:Dictionary=original.named.get(site,{})
   if row.is_empty() or row.get("owners",[]).size()!=5 or not row.owners.all(func(v):return v==r[9]) or row.get("pads",[]).size()!=5 or not row.get("aliases",[]).has(row.get("key")):rows.clear();break
   var exact:=true
   for alias in row.aliases:
    if original.registry.pads.get(alias)!=row.pads or original.registry.owners.get(alias)!=row.owners:exact=false;break
   if not exact or not original.registry.pads.has(row.key):rows.clear();break
   rows[site]=row
  if rows.size()!=r[8].size():continue
  var b=_header(id)
  if b==null:continue
  var lo:=INF;var hi:=-INF
  for y in b.h:lo=minf(lo,y);hi=maxf(hi,y)
  var real_box:=AABB(Vector3(script.BOX.position.x,lo-20.,script.BOX.position.y),Vector3(script.BOX.size.x,hi-lo+60.,script.BOX.size.y)).grow(6.)
  if points.any(func(q):return real_box.has_point(q)):continue
  var file="user://"+id+"-original-far-visuals.draft.scn"
  if FileAccess.get_sha256(file)!=r[6] or Array(ResourceLoader.get_dependencies(file)).any(func(p):return r[2] in p):continue
  # Install only compact exact native queries, prior to any game geometry
  # dependency sampling. Physical land remains entirely absent.
  _headers[id]=b;script._land=b.land()
  result[id]={"id":id,"rows":rows,"interest":{"fresh_local":config.bound_actual_mode=="offline_fresh","ordinary_continue":config.bound_actual_mode=="offline_continue","points":points.duplicate()},"far":file,"defer_far":FAR_FLAG in OS.get_cmdline_user_args() and config.bound_actual_mode=="offline_fresh" and points.all(func(q):return original_bunk_room(q))}
 return result
static func _header(id:String):
 var r:Array=RECORDS[id];var prepared="user://"+id+"-actual-fixed-source.draft.res"
 if FileAccess.get_sha256(r[2])!=r[3] or FileAccess.get_sha256(prepared)!=r[4]:return null
 var reader:=SPLIT.new()
 if not reader.open_index(prepared,"user://land_cell_packs/"+id+"-fixed-split",r[5],0):return null
 var header:=reader.load_header()
 if header.is_empty():return null
 var b=BAKED.new()
 for key in SPLIT.HEADER_FIELDS:
  if key!="source_meta":b.set(key,header[key])
 for key in header.source_meta:b.set_meta(key,header.source_meta[key])
 return b if b.cells.is_empty() and b.strewn.is_empty() else null
static func shell(record:Dictionary,packed:PackedScene=null)->Node3D:
 var certified:bool=record.get("certified",false)==true or record.get("native_review",false)==true
 var ctx=_choice_context(record)
 if (not certified and not allowed()) or not record.get("id") in _headers:return null
 var id:String=record.id;var r:Array=RECORDS[id]
 if certified:
  if packed!=null or not _choice_ok(record,ctx):return null
  var binding:Dictionary=ctx.bound_region_binding(OWNER)
  if record.far!=_artifact(binding,OWNER,id+"/far.scn",ctx):return null
 elif record.get("far")!="user://"+id+"-original-far-visuals.draft.scn" or FileAccess.get_sha256(record.far)!=r[6]:return null
 var far_rows:int=record.record.far_rows if certified else r[7]
 var raw_sha:String=record.record.raw_sha if certified else r[3]
 var material_rows:Array=record.record.material_rows if certified else range(r[10])
 if record.get("defer_far",false)==true and FAR_FLAG in OS.get_cmdline_user_args():
  var placeholder:=Node3D.new();placeholder.name=r[1];placeholder.set_meta("land",_headers[id].land());placeholder.set_meta("source_qa_cold_fixed_land",id);placeholder.set_meta("source_qa_far_deferred",true);return placeholder
 var scene:PackedScene=packed if packed!=null else ResourceLoader.load(record.far,"PackedScene",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
 if scene==null:return null
 var node:Node3D=scene.instantiate()
 if node==null or node.get_script()!=null or node.get_child_count()!=far_rows or node.get_meta("physical_authority",true)!=false or node.get_meta("original_raw_sha","")!=raw_sha or not node.find_children("*","CollisionObject3D",true,false).is_empty():
  if is_instance_valid(node):node.free()
  return null
 if certified:
  for child in node.get_children():
   if not visual_leaf_ok(child,not FINE.lite):node.free();return null
 node.name=r[1];node.set_meta("land",_headers[id].land());node.set_meta("source_qa_cold_fixed_land",id)
 # Original far material parameters are exact; the shared live tread atlas
 # remains engine-owned, rebound to original land material when this scene
 # is actually used. No physical footsteps are accepted while cold.
 var land_material:Material=_headers[id].land().skin()
 for i in material_rows:
  var m=node.get_child(i)
  if not m is MeshInstance3D or not m.material_override is ShaderMaterial or m.material_override.shader.resource_path!=land_material.shader.resource_path:
   node.free();return null
  m.material_override=land_material
 if certified and not FINE.lite:
  for child in node.get_children():
   if child.has_meta("source_qa_rebind_native_tread") and child is GeometryInstance3D and child.material_override is ShaderMaterial:load("res://scripts/land/tread.gd").tell(child.material_override)
 return node
