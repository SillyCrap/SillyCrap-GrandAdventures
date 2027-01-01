extends SceneTree
## Actual original FULL desktop native source observation. Never a package
## certificate, never authority: captures authentic constructors and public
## checkpoint registration/physical pads in an isolated MountainLevel.
var FIXED
var MANAGER
var LAKE
var SHAPES
var SITES
var BAKE
var level
var high
var game
var checked:=0
var failed:=0
var artifacts:Dictionary={}
var out:=""
var mobile:=false
func native_profile()->Dictionary:return {"lite":mobile,"plain":mobile,"handheld":1 if mobile else 0}
func _initialize():call_deferred("_run")
func check(ok:bool,label:String):
 checked+=1;failed+=int(not ok);print("FULL_OWNER ",("PASS " if ok else "FAIL "),label)
func artifact(path:String)->Dictionary:
 var f:=FileAccess.open(path,FileAccess.READ)
 return {"sha256":FileAccess.get_sha256(path),"bytes":f.get_length()} if f!=null else {}
func save_resource(r:Resource,path:String)->bool:
 if FileAccess.file_exists(path):return false
 if ResourceSaver.save(r,path,ResourceSaver.FLAG_COMPRESS)!=OK:return false
 artifacts[path.get_file()]=artifact(path)
 return true
func clone_visual(n:Node3D,at:Transform3D,dst:Node3D)->void:
 var replica:Node3D=ClassDB.instantiate(n.get_class())
 if not is_instance_valid(replica):return
 for p in n.get_property_list():
  if p.usage & PROPERTY_USAGE_STORAGE and p.name not in ["script","owner","name","transform","position","rotation","scale","quaternion","rotation_degrees","global_transform","global_position","global_rotation","global_rotation_degrees","global_basis","basis"] and not p.name.begins_with("metadata/"):
   replica.set(p.name,n.get(p.name))
 replica.name="OriginalVisual%05d"%dst.get_child_count();replica.transform=at
 if replica is GeometryInstance3D and replica.material_override is ShaderMaterial:
  var mat:ShaderMaterial=replica.material_override
  if mat.shader!=null and "tread_pages" in mat.shader.code and "tread_where" in mat.shader.code:
   var copy:ShaderMaterial=mat.duplicate(false);copy.set_shader_parameter("tread_pages",null);copy.set_shader_parameter("tread_where",null);copy.set_shader_parameter("trodden",false);replica.material_override=copy;replica.set_meta("source_qa_rebind_native_tread",true)
 for k in n.get_meta_list():
  if BAKE.pure(n.get_meta(k)):replica.set_meta(k,n.get_meta(k))
 dst.add_child(replica);replica.owner=dst
func visit(parent:Node3D,at:Transform3D,dst:Node3D,skip:Dictionary,far_only:bool=false,lights:=true):
 for n in parent.get_children():
  if not n is Node3D or skip.has(n) or n is CharacterBody3D or n is RigidBody3D:continue
  var tr:Transform3D=at*n.transform
  if n is GeometryInstance3D or n is OccluderInstance3D or (lights and n is Light3D):
   if not far_only or not n is GeometryInstance3D or n.visibility_range_end==0.0 or n.visibility_range_end>=145.0:
    clone_visual(n,tr,dst)
  visit(n,tr,dst,skip,far_only,lights)
# Same authored near/far pairs as existing High Lake source archive. Keep
# every other original render node. A far counterpart replaces the absent
# paired near variant until the exact physical owner is ready, and never
# vanishes just because the loading camera reaches its usual LOD boundary.
func visit_lake_lod(parent:Node3D,at:Transform3D,dst:Node3D,external_skip:Dictionary):
 var omit:Dictionary={};var lower:Dictionary={};var children:=parent.get_children()
 for i in range(children.size()-1):
  var a=children[i];var b=children[i+1]
  if a is MeshInstance3D and b is MeshInstance3D and a.mesh!=null and b.mesh!=null and a.transform==b.transform and a.visibility_range_begin==0. and a.visibility_range_end>0. and a.visibility_range_end==b.visibility_range_begin and a.custom_aabb==b.custom_aabb and ((a.name=="Near" and b.name=="Far") or (a.material_override!=null and a.material_override==b.material_override and b.visibility_range_end==0.)):
   omit[a]=true;lower[b]=true
  elif a is MultiMeshInstance3D and b is MultiMeshInstance3D and a.multimesh!=null and b.multimesh!=null and a.get_meta("kind","")!="" and a.get_meta("kind")==b.get_meta("kind") and a.visibility_range_begin==0. and b.visibility_range_begin>0. and a.multimesh.instance_count==b.multimesh.instance_count and a.multimesh.buffer==b.multimesh.buffer:
   omit[a]=true;lower[b]=true
 for n in children:
  if not n is Node3D or external_skip.has(n) or n is CharacterBody3D or n is RigidBody3D:continue
  var tr:Transform3D=at*n.transform
  if (n is GeometryInstance3D or n is OccluderInstance3D or n is Light3D) and not omit.has(n):
   var index:=dst.get_child_count();clone_visual(n,tr,dst)
   if dst.get_child_count()==index+1 and lower.has(n):
    var replica=dst.get_child(index)
    replica.visibility_range_begin=0.
  visit_lake_lod(n,tr,dst,external_skip)
func mesh_exact(a:Mesh,b:Mesh)->bool:
 if a==null or b==null:return a==b
 if a.get_class()!=b.get_class() or a.get_aabb()!=b.get_aabb() or a.get_surface_count()!=b.get_surface_count():return false
 for i in a.get_surface_count():
  if a.surface_get_arrays(i)!=b.surface_get_arrays(i):return false
 return true
func save_scene(node:Node3D,path:String)->bool:
 var pack:=PackedScene.new()
 if pack.pack(node)!=OK or not save_resource(pack,path):return false
 var scene:PackedScene=ResourceLoader.load(path,"PackedScene",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
 var mounted:Node3D=scene.instantiate() if scene!=null else null
 if mounted==null:return false
 var exact:bool=mounted.get_child_count()==node.get_child_count() and mounted.find_children("*","CollisionObject3D",true,false).is_empty() and mounted.get_children().all(func(n):return FIXED.visual_leaf_ok(n,true))
 if exact:
  for i in node.get_child_count():
   var a=node.get_child(i);var b=mounted.get_child(i)
   if a.get_class()!=b.get_class() or a.transform!=b.transform or a.get_meta_list()!=b.get_meta_list():exact=false;break
   if a is GeometryInstance3D:
    if a.cast_shadow!=b.cast_shadow or a.visibility_range_begin!=b.visibility_range_begin or a.visibility_range_end!=b.visibility_range_end:exact=false;break
   if a is MeshInstance3D and not mesh_exact(a.mesh,b.mesh):exact=false;break
   if a is MultiMeshInstance3D and (a.multimesh==null or b.multimesh==null or a.multimesh.instance_count!=b.multimesh.instance_count or a.multimesh.buffer!=b.multimesh.buffer or not mesh_exact(a.multimesh.mesh,b.multimesh.mesh)):exact=false;break
 mounted.free()
 return exact
func prepare_high(with_physical:bool)->bool:
 var prep=load("res://scripts/land/high_prepared_generation.gd");var data=load("res://scripts/land/bound_slope_data.gd")
 high=load("res://scripts/high_mountain.gd").new();high.name="HighMountain";level.high=high
 high.rock=ResourceLoader.load(data.HIGH,"Resource",ResourceLoader.CACHE_MODE_IGNORE)
 if high.rock==null:return false
 var it:Resource=high.rock
 high.w=int((high.X1-high.X0)/high.STEP)+1;high.d=int((high.Z1-high.Z0)/high.STEP)+1;high.fine=it.h;high.fine_x=roundi((high.X0-it.from.x)/it.step);high.fine_z=roundi((high.Z0-it.from.y)/it.step);high.heights.resize(high.w*high.d)
 for j in high.d:
  for i in high.w:high.heights[j*high.w+i]=high.fine[(high.fine_z+j*2)*it.w+high.fine_x+i*2]
 level.add_child(high)
 if with_physical:
  var native:Node3D=it.build();native.name="Land";high.add_child(native)
  check(native.find_children("*","CollisionObject3D",true,false).size()>0,"actual original high base physical terrain present")
 return true
func native_sites(ids:Array,expected:String)->Dictionary:
 await SITES.install(level,ids)
 await physics_frame;await physics_frame
 var pads:Dictionary=game.get("_checkpoint_site_pads");var rows:Dictionary={}
 var space=level.get_world_3d().direct_space_state
 var host=load("res://scripts/world/world_stream_host_candidate.gd").new();var exclusions:Array[RID]=[]
 for id in ids:
  var source:Array=SITES.SITES.filter(func(q):return q[3]==id)[0]
  var fire=level.get_node_or_null(source[0])
  if not is_instance_valid(fire):check(false,"actual original fire registered "+id);continue
  var center:Vector3=fire.checkpoint_position();var key:=Vector3i((center*10.).round())
  var actual:PackedVector3Array=fire.seat_pads;var owners:Array=[]
  var faces_ok:=actual.size()==5
  for p in actual:
   var hit:Dictionary=host._native_floor_at(space,p-Vector3.UP,1.,exclusions)
   if hit.is_empty():faces_ok=false;continue
   var path:=String(level.get_path_to(hit.collider));var owner:="high" if path.begins_with("HighMountain/Land/") else "independent:"+path
   owners.append(owner)
   if owner!=expected or hit.normal.y<.81 or absf(p.y-hit.position.y-1.)>.035 or not host._native_standing_clear(space,hit.position,exclusions) or not host._native_full_body_lands(space,p,exclusions):faces_ok=false
  check(faces_ok,"actual five full-profile body landings + exact native floor "+id+" owners="+str(owners))
  var aliases:Array=[]
  for alias in pads:
   if pads[alias]==actual:aliases.append(alias)
  check(aliases.has(key) and not aliases.is_empty(),"actual authoritative current/legacy checkpoint registration "+id)
  var bounds:=AABB(center,Vector3.ZERO)
  for p in actual:bounds=bounds.expand(p)
  rows[id]={"fire":source[0],"center":center,"key":key,"pads":actual,"owners":owners,"aliases":aliases,"bounds":bounds.grow(5.)}
 host.free()
 return rows
func fixed_author(id:String)->Dictionary:
 var original:Array=FIXED.RECORDS[id];var original_land=load(original[0])
 var raw:Resource=ResourceLoader.load(original[2],"Resource",ResourceLoader.CACHE_MODE_REUSE)
 if raw==null:return {}
 # Independently decode native original raw fields before DRESS mutates land.
 var header:Dictionary={}
 for k in FIXED.SPLIT.HEADER_FIELDS:
  if k!="source_meta":header[k]=raw.get(k)
  else:
   var meta:Dictionary={}
   for m in raw.get_meta_list():meta[m]=raw.get_meta(m)
   header[k]=meta
 var h:=Resource.new();h.set_meta("data",header)
 check(save_resource(h,out+"/header.res"),"actual original typed compact Full header "+id)
 var owner=load("res://scripts/world/"+id+"_place.gd").new()
 if id=="city":owner.prepare(high,{})
 else:owner.prepare(level,high,{})
 high.add_child(owner)
 var land:Node3D=owner.land
 var native_shape:Dictionary=MANAGER.capture_certified_shapes(land)
 check(not native_shape.is_empty(),"actual original immutable Full land collision rows "+id+" "+str(native_shape))
 var shell:=Node3D.new();shell.name="OriginalFixedFarVisuals"
 var skip:Dictionary={}
 for i in raw.cells.size():
  var near=land.get_child(1+i*2);var far=land.get_child(2+i*2)
  if not near is MeshInstance3D or not far is MeshInstance3D or near.mesh!=raw.cells[i][0] or far.mesh!=raw.cells[i][1]:check(false,"actual native terrain pair order");shell.free();return {}
  skip[near]=true
 for i in range(1+raw.cells.size()*2,land.get_child_count()-1):
  var a=land.get_child(i);var b=land.get_child(i+1)
  if a is MultiMeshInstance3D and b is MultiMeshInstance3D and a.get_meta("kind","")==b.get_meta("kind","") and a.visibility_range_begin==0. and b.visibility_range_begin>0. and a.multimesh.buffer==b.multimesh.buffer:skip[a]=true
 visit(land,Transform3D.IDENTITY,shell,skip,false,not mobile)
 var material_rows:Array=[]
 for i in raw.cells.size():
  var far:MeshInstance3D=shell.get_child(i)
  if far.mesh!=raw.cells[i][1]:check(false,"actual full native far mesh identity");shell.free();return {}
  far.visibility_range_begin=0.;material_rows.append(i)
 shell.set_meta("source_only",true);shell.set_meta("physical_authority",false);shell.set_meta("original_raw_sha",FileAccess.get_sha256(original[2]))
 var far_rows:=shell.get_child_count()
 check(save_scene(shell,out+"/far.scn"),"exact native Full detached terrain far archive "+id+" rows="+str(far_rows));shell.free()
 load("res://scripts/world_budget.gd").tidy(owner,mobile)
 await physics_frame;await physics_frame
 var owner_shape:Dictionary=MANAGER.capture_certified_shapes(owner)
 check(not owner_shape.is_empty(),"actual original Full owner physical rows "+id+" "+str(owner_shape))
 var retained:Dictionary={owner.land:true}
 if id=="saddle":
  for key in ["Crag","Ferry","TeaHouse","TeaPlank","MovedUp"]:
   if is_instance_valid(owner.made.get(key)):retained[owner.made[key]]=true
 elif id=="monk":
  for tree in owner.made.trees:retained[tree]=true
  if is_instance_valid(owner.meditation_guru):retained[owner.meditation_guru]=true
 else:
  for key in ["Fall_rock","Fall_ice"]:
   if is_instance_valid(owner.made.get(key)):retained[owner.made[key]]=true
  retained[owner.get_node("Arrival")]=true
 var vista:=Node3D.new();vista.name="OriginalFullDesktopRegionVista"
 visit(owner,Transform3D.IDENTITY,vista,retained,true)
 vista.set_meta("source_only",true);vista.set_meta("physical_authority",false);vista.set_meta("native_region",id);vista.set_meta("native_profile",native_profile())
 var vista_rows:=vista.get_child_count()
 check(vista_rows>0 and save_scene(vista,out+"/vista.scn"),"genuine original Full authored skyline archive "+id+" rows="+str(vista_rows));vista.free()
 var sites:=await native_sites(original[8],original[9])
 return {"raw_sha":FileAccess.get_sha256(original[2]),"far_rows":far_rows,"material_rows":material_rows,"sites":sites,"land_shape":native_shape,"owner_shape":owner_shape,"vista_rows":vista_rows}
func lake_author()->Dictionary:
 var owner:Node3D=load("res://scripts/high_lake_adventure.gd").new().build(high)
 owner.process_mode=Node.PROCESS_MODE_DISABLED;high.add_child(owner)
 var original_shape:Dictionary=SHAPES.capture(owner)
 check(not original_shape.is_empty(),"actual original Full Lake initial physical shape "+str(original_shape))
 var context:Dictionary={}
 for key in LAKE.CONTEXT.owner_source:
  context[key]=FileAccess.get_sha256(key)
 var source={"owner_source":context,"original_raw_high":FileAccess.get_sha256(load("res://scripts/land/high_prepared_generation.gd").SOURCE),"original_prepared_high":FileAccess.get_sha256(load("res://scripts/land/bound_slope_data.gd").HIGH),"native_engine":Engine.get_version_info().hash,"building_context":BAKE.source_context()}
 var skip:Dictionary={}
 for name_ in ["HighLakePhotographicMassif","HighLakeDistantSnowrange"]:
  var child=owner.find_child(name_,true,false)
  if is_instance_valid(child):skip[child]=true
 var far:=Node3D.new();far.name="OriginalHighLakeFullDesktopFarVisuals"
 visit_lake_lod(owner,Transform3D.IDENTITY,far,skip)
 far.set_meta("source_only",true);far.set_meta("physical_authority",false);far.set_meta("native_profile",native_profile());far.set_meta("native_region","highlake");far.set_meta("source_context",source);far.set_meta("original_physical_observation",original_shape)
 var far_rows:=far.get_child_count()
 check(far_rows>0 and save_scene(far,out+"/far.scn"),"genuine Full Lake original authored far visual rows="+str(far_rows));far.free()
 await process_frame;await physics_frame;await physics_frame
 var settled:Dictionary=SHAPES.capture(owner)
 check(not settled.is_empty(),"actual settled Full Lake original physical shape "+str(settled))
 # Whole Main constructs this exact native camera-only barrier after the
 # original terrain/components, before applying the world budget.
 var camera_done:int=load("res://scripts/camera_walls.gd").install(owner)
 check(camera_done==1,"actual original Full Lake named camera-only barrier")
 load("res://scripts/world_budget.gd").tidy(owner,mobile)
 var ready_shape:Dictionary=SHAPES.capture(owner)
 check(ready_shape.get("count",0)==settled.count+camera_done,"actual complete Full Lake ready shape "+str(ready_shape))
 check(owner.has_node("LakeInletBridge/ContinuousStoneDeck") and owner.has_node("HighLakeSnowJungleShops") and owner.has_node("RockyLakeshoreDescent"),"actual original bridge shops descent present")
 var sites:=await native_sites(LAKE.IDS,"high")
 var record={"schema":1 if mobile else 2,"far_rows":far_rows,"source_context":source,"shape":original_shape,"settled_shape":settled,"sites":sites}
 if not mobile:record.ready_shape=ready_shape
 return record
func _run():
 var args=OS.get_cmdline_user_args()
 if not OS.is_debug_build() or OS.has_feature("template") or args.size() not in [2,3] or args[0] not in ["saddle","monk","city","highlake"] or not args[1].is_absolute_path() or args[1].contains(".."):quit(2);return
 var id:String=args[0];out=args[1];DirAccess.make_dir_recursive_absolute(out)
 if args.size()==3:
  if args[2]!="mobile":quit(2);return
  mobile=true
 var fine=load("res://scripts/visual/how_fine.gd");fine.lite=mobile;fine.handheld=1 if mobile else 0;load("res://scripts/mats.gd").set_handheld_materials(mobile)
 check(fine.lite==mobile and fine.plain_materials()==mobile and fine.handheld==(1 if mobile else 0),"genuine independent native render/geometry profile "+str(native_profile()))
 FIXED=load("res://scripts/world/bound_fixed_land_qa.gd");MANAGER=load("res://scripts/world/bound_fixed_high_owner_qa.gd");LAKE=load("res://scripts/world/bound_highlake_owner_qa.gd");SHAPES=load("res://scripts/world/highlake_native_shape_qa.gd");SITES=load("res://scripts/upper_route_checkpoints.gd");BAKE=load("res://scripts/buildings/assembly_bake.gd")
 game=root.get_node("Game");game.get("_checkpoint_site_pads").clear()
 level=load("res://scripts/level.gd").new();level.name="MountainLevel";root.add_child(level)
 if not prepare_high(id=="highlake"):check(false,"actual native high query");quit(2);return
 var record:Dictionary=await lake_author() if id=="highlake" else await fixed_author(id)
 check(not record.is_empty() and record.get("sites") is Dictionary and record.sites.size()==(LAKE.IDS.size() if id=="highlake" else FIXED.RECORDS[id][8].size()),"complete actual observed record "+id)
 var draft:=Resource.new();draft.set_meta("native_owner_record",record);draft.set_meta("actual_native_host_verified",false);draft.set_meta("source_only",true);draft.set_meta("native_profile",native_profile());draft.set_meta("native_engine",Engine.get_version_info().hash);draft.set_meta("scope","scoped native original constructors, no package or Main authority");draft.set_meta("checks",[checked-failed,checked]);draft.set_meta("artifacts",artifacts)
 if not record.is_empty() and failed==0:check(save_resource(draft,out+"/owner-observation.draft.res"),"unsigned source-only native observation persisted "+id)
 print("FULL_OWNER RESULT ",id," ",checked-failed,"/",checked," artifacts=",artifacts)
 level.free();quit(1 if failed else 0)
