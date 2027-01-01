extends RefCounted
## The native original features omitted from the base cell payload: Bowl
## appended scatter, water, wayside and the exact original four Dragon treads.
## No raw debug parameters, no owner activation flag, no certificate author.
const DRESS=preload("res://scripts/land/dress.gd")
const PREP=preload("res://scripts/land/high_prepared_generation.gd")
const LOWER=preload("res://scripts/world/lower_slopes.gd")
const HIGH=preload("res://scripts/world/high_stream_candidate.gd")
const BOWL=preload("res://scripts/world/bee_bowl.gd")
const FINE=preload("res://scripts/visual/how_fine.gd")
const SNOW=preload("res://scripts/world/snow_stream_support_pins.gd")

static func initial(data,owner:String,plan:Dictionary,active:Dictionary,permit:RefCounted)->Dictionary:
 if not SNOW.supports_live_requests():return {}
 var selected:=active.duplicate(true)
 var appended:Dictionary={};var cold_bowl:Dictionary={};var named:Dictionary={}
 if owner=="high":
  named=load("res://scripts/world/bound_named_checkpoint_qa.gd").choose_certified(permit)
  if not named.is_empty():selected=load("res://scripts/world/bound_named_checkpoint_qa.gd").without_cold_pins(selected,named)
  var header:Resource=data.header_bake()
  if not header.strewn.is_empty():return {}
  BOWL.trees(header)
  var delta:=PREP.appended({},header.strewn);header.strewn={}
  if not delta.ok or delta.digest!=HIGH.expected_bowl_digest(FINE.lite):return {}
  appended=delta.rows
  var bowl=load("res://scripts/world/bound_bowl_append_cold_qa.gd")
  var actual:Dictionary=bowl.inspect(data,plan,appended,permit)
  if actual.is_empty():return {}
  var attested:=actual.duplicate(true);attested.schema=1
  if not permit.valid_bound_region_record("bowl",attested):return {}
  var sel:Dictionary=permit.bound_region_selection()
  if sel.durable_complete and not sel.pending_bear:
   var visual_interest:=selected.duplicate(true)
   visual_interest.cameras.append_array(sel.durable_points)
   if not bowl.initial_near(visual_interest,actual):cold_bowl=actual
  if not cold_bowl.is_empty():return {"active":selected,"appended":appended,"cold_bowl":cold_bowl,"named":named}
  var kinds:Dictionary={};var land=data.land()
  for k in DRESS.chosen(land):kinds[k.name]=k
  var desc:Array=data.mesh_descriptors();var pinned:Dictionary={}
  for kind in appended:
   if not kinds.has(kind) or kinds[kind].get("near",false):return {}
   var k:Dictionary=kinds[kind]
   for q in appended[kind]:
    var mesh:Mesh=DRESS.meshes(land,k,false)[q[0]]
    var bounds:=mesh.get_aabb()
    if k.has("plain"):bounds=bounds.merge(DRESS.meshes(land,k,true)[q[0]].get_aabb())
    if k.has("speck"):bounds=bounds.merge(DRESS.meshes(land,k,true,"speck")[q[0]].get_aabb())
    for item in q[2]:
     var box:AABB=item[0]*bounds
     for i in desc.size():
      if HIGH._overlap_xz(box,desc[i].bounds):pinned[i]=true
  for i in pinned:
   var key:String=plan.grid_keys[i]
   var rays:Array=plan.probes.get(key,[])
   if rays.is_empty():return {}
   selected.pins.append({"reason":"original Bowl overlap "+key,"at":(rays[0][0]+rays[0][1])*.5,"requires_here":true,"registration_only":true})
 return {"active":selected,"appended":appended,"cold_bowl":cold_bowl,"named":named}

static func attach(data,owner:String,root:Node3D,rt:Node3D,scatter:Node3D,assembled:Dictionary,permit:RefCounted)->bool:
 var land=data.land()
 if data.header_bake().notes.has("works"):
  load("res://scripts/land/features/water.gd").surface(land,root)
  load("res://scripts/land/wayside.gd").build(land,root)
 var things:Node3D=root.get_node_or_null("Things")
 if things==null:return false
 if owner=="high" and not assembled.named.is_empty():root.set_meta("certified_named_cold",assembled.named)
 if owner=="high" and not assembled.cold_bowl.is_empty():
  var bowl=load("res://scripts/world/bound_bowl_append_cold_qa.gd").new();bowl.name="OriginalBowlColdSourceQA"
  if not bowl.configure(data,rt,things,assembled.cold_bowl,assembled.appended,permit):bowl.free();return false
  root.add_child(bowl);bowl.prepare_initial_visuals(rt.initial_focus)
  if scatter._treads.size()!=4:return false
  root.set_meta("dragon_highlake_tread_exact",true)
 elif owner=="high":
  var holder:=Node3D.new();holder.name="OriginalBowlScatterResident";root.add_child(holder)
  var kinds:Dictionary={}
  for k in DRESS.chosen(land):kinds[k.name]=k
  var count:=0
  for kind in assembled.appended:
   for q in assembled.appended[kind]:
    DRESS.put_batch(land,holder,things,kinds[kind],q,DRESS.material(land,kinds[kind]))
    count+=q[2].size()
  if count!=(327 if FINE.lite else 818) or scatter._treads.size()!=4:return false
  root.set_meta("full_resident_bowl_appended",count)
  root.set_meta("dragon_highlake_tread_exact",true)
 rt.set_meta("lazy_snow_support",true)
 return true

static func prepare(permit:RefCounted,config:Dictionary)->Dictionary:
 if not OS.has_feature("template") or not permit.claims_bound_split():return {}
 var runtime=load("res://scripts/land/bound_baked_runtime.gd")
 var low:Node3D=runtime.create_certified(permit,"lower")
 if low==null:return {}
 var high:Node3D=runtime.create_certified(permit,"high")
 if high==null:low.free();return {}
 if not LOWER.set_certified_header(permit,low.get_meta("certified_header")):low.free();high.free();return {}
 low.name="LowerSlopes";high.name="Land"
 var budget=load("res://scripts/land/stream_publication_budget.gd").new()
 budget.bind([low.get_meta("cell_stream"),high.get_meta("cell_stream")])
 var named:Dictionary=high.get_meta("certified_named_cold",{})
 var fixed:Dictionary=load("res://scripts/world/bound_fixed_land_qa.gd").choose_certified(permit)
 var lake:Dictionary=load("res://scripts/world/bound_highlake_owner_qa.gd").choose_certified(permit,named)
 var bog:Dictionary=load("res://scripts/world/bound_bog_owner_qa.gd").choose_certified(permit)
 var jade:Dictionary=load("res://scripts/world/bound_jade_owner_qa.gd").choose_certified(permit)
 var mine:Dictionary=load("res://scripts/world/bound_mine_owner_qa.gd").choose_certified(permit)
 return {"low":low,"high":{"root":high,"prepared":high.get_meta("certified_header"),"compiled_world_permit":permit,"certified_fixed_choices":fixed,"certified_highlake_choice":lake},"compiled_world_permit":permit,"cold_bog_qa":bog,"cold_jade_qa":jade,"certified_mine_choice":mine,"building_options":config.get("building_options",{}),"cave_artifact":config.get("cave_artifact"),"cave_host_verified":config.get("cave_host_verified",false)}
