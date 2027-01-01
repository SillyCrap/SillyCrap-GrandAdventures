extends RefCounted
## Genuine source-only combined detached provider path. The native ordinary
## report and authentic current raw/derived exact sources are required.
## No signed package, exported template, certificate or production authority.
const BOUND=preload("res://scripts/land/bound_baked_runtime.gd")
const SCATTER=preload("res://scripts/land/bound_scatter_runtime.gd")
const HIGH_SCATTER=preload("res://scripts/world/bound_high_scatter_qa.gd")
const DATA=preload("res://scripts/land/bound_slope_data.gd")
const PREP=preload("res://scripts/land/high_prepared_generation.gd")
const HIGH=preload("res://scripts/world/high_stream_candidate.gd")
const DRESS=preload("res://scripts/land/dress.gd")
const SKIN=preload("res://scripts/land/skin.gd")
const LOWER=preload("res://scripts/world/lower_slopes.gd")
const BOWL=preload("res://scripts/world/bee_bowl.gd")
const NAMED_COLD=preload("res://scripts/world/bound_named_checkpoint_qa.gd")
const BOWL_COLD=preload("res://scripts/world/bound_bowl_append_cold_qa.gd")
const QA:="--qa-bound-world-main"
const AUTHORITY=preload("res://scripts/world/bound_region_authority.gd")
static func allowed()->bool:
 return BOUND.allowed() and QA in OS.get_cmdline_user_args()
static func _fail(reason:String)->Dictionary:
 printerr("BOUND WORLD SOURCE QA REFUSED ",reason)
 return {}
static func prepare(config:Dictionary)->Dictionary:
 if not allowed() or config.get("verified_package")!=null:return {}
 var inventory:Dictionary=config.get("bound_inventory",{})
 if inventory.size()!=2:return _fail("no exact standalone artifact inventory")
 var providers:Dictionary={}
 var review:RefCounted=config.get("source_native_review_context")
 var author_only:bool="--qa-native-owner-author-only" in OS.get_cmdline_user_args()
 if load("res://scripts/world/native_bound_owner_review.gd").requested() and not AUTHORITY.review(review):return _fail("actual typed source review context refused")
 if author_only and review!=null:return _fail("source author and selected review cannot overlap")
 var cold_named:Dictionary={} if author_only else (NAMED_COLD.choose_review(review) if review!=null else NAMED_COLD.choose(config,inventory))
 var saved_interest:Dictionary={} if author_only else NAMED_COLD.saved_interest(config,inventory) if review==null else {"ok":review.bound_region_selection().durable_complete,"points":review.bound_region_selection().durable_points,"keys":review.bound_region_selection().durable_keys}
 if not author_only and review==null and NAMED_COLD.allowed() and config.get("bound_actual_mode")=="offline_fresh" and cold_named.is_empty():return _fail("exact cold named site registry refused")
 for owner in ["lower","high"]:
  var pack:Dictionary=inventory.get(owner,{})
  if pack.get("actual_native_host_verified")!=false:return _fail("unexpected signed authority in source test")
  var data=DATA.open_bound_data(owner,pack.record,pack.artifacts,pack.record.source_sha)
  if data==null:return _fail(owner+" exact compact reader refused")
  var path:String="user://"+owner+"-actual-authoring.draft.res"
  var original:Resource=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE)
  if original==null:return _fail(owner+" ordinary native Main draft missing")
  var ordinary:Dictionary=original.get_meta("plan",{})
  var survey:Dictionary=original.get_meta("survey",{})
  var raw_source:String=LOWER.FILE if owner=="lower" else PREP.SOURCE
  if ordinary.get("native_route_certificate")!=false or ordinary.get("admission_owner_verified")!=false or ordinary.get("source_sha")!=FileAccess.get_sha256(raw_source) or not survey.get("missing_probes",["unknown"]).is_empty():return _fail(owner+" raw native source observation mismatch")
  var plan:=ordinary.duplicate(true)
  var desc:Array=data.mesh_descriptors()
  if plan.grid_keys.size()!=desc.size() or survey.rows.size()!=desc.size():return _fail(owner+" native actual geometry count mismatch")
  for i in desc.size():
   if plan.grid_keys[i]!=desc[i].key or survey.rows[i].bounds!=desc[i].bounds or survey.rows[i].matches.is_empty():return _fail(owner+" actual original cell identity mismatch")
  # Header metadata is the actual current independently prepared identity.
  if owner=="high":
   var proof:Dictionary=data.header_bake().get_meta(PREP.META,{})
   if proof.get("identity",{})!=PREP.generation() or proof.get("native_route_certificate")!=false or proof.get("admission_owner_verified")!=false:return _fail("current original high cut identity mismatch")
  plan.source_sha=pack.record.source_sha
  plan.generation=data._split.manifest().generation
  var active:Dictionary=config.get(owner+"_active",{}).duplicate(true)
  var appended:Dictionary={}
  var cold_bowl:Dictionary={}
  if owner=="high":
   if not cold_named.is_empty():active=NAMED_COLD.without_cold_pins(active,cold_named)
   var header:Resource=data.header_bake()
   if not header.strewn.is_empty():return _fail("base source arrays unexpectedly retained")
   BOWL.trees(header)
   var delta:=PREP.appended({},header.strewn);header.strewn={}
   if not delta.ok or delta.digest!=HIGH.expected_bowl_digest(load("res://scripts/visual/how_fine.gd").lite):return _fail("original Bowl append digest mismatch")
   appended=delta.rows
   var kinds:Dictionary={}
   var land=data.land()
   for k in DRESS.chosen(land):kinds[k.name]=k
   if not author_only and (review!=null or (BOWL_COLD.allowed() and config.get("bound_actual_mode") in ["offline_fresh","offline_continue"])) and saved_interest.get("ok",false):
    var record:=BOWL_COLD.inspect(data,plan,appended,review)
    if review!=null:
     var typed:=record.duplicate(true);typed.schema=1
     if not review.valid_bound_region_record("bowl",typed):return _fail("exact typed Bowl source observation differs")
    if record.is_empty():return _fail("exact Bowl original append support identity refused")
    var visual_interest:=active.duplicate(true)
    for q in saved_interest.points:visual_interest.cameras.append(q)
    if not BOWL_COLD.initial_near(visual_interest,record):
     cold_bowl=record
     print("BOUND COLD BOWL SOURCE QA original rows cold=",record.count," exact overlap cells=",record.deps.size())
   if cold_bowl.is_empty():
    var pinned:Dictionary={}
    for kind in appended:
     if not kinds.has(kind) or kinds[kind].get("near",false):return _fail("original Bowl kind mismatch")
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
     if rays.is_empty():return _fail("original Bowl native support probe absent")
     active.pins.append({"reason":"original Bowl overlap "+key,"at":(rays[0][0]+rays[0][1])*.5,"requires_here":true,"registration_only":true})
  var built:=_build(data,plan,active,owner,appended,cold_bowl,review)
  if built.is_empty():
   for old in providers.values():old.root.free()
   return _fail(owner+" actual bound candidate refused")
  if owner=="high" and not cold_named.is_empty():built.root.set_meta("source_qa_named_cold",cold_named)
  providers[owner]=built
 var low:Node3D=providers.lower.root
 var high:Dictionary=providers.high
 low.name="LowerSlopes";high.root.name="Land"
 # Query methods use authenticated metadata only; original full baked() is
 # untouched, and ordinary fallback/new Main explicitly clears source QA.
 LOWER.set_source_qa_header(providers.lower.prepared)
 var cold_bog:Dictionary={} if author_only else (load("res://scripts/world/bound_bog_owner_qa.gd").choose_review(review) if review!=null else (load("res://scripts/world/bound_bog_owner_qa.gd").choose(config,inventory) if "--qa-cold-bog-owner" in OS.get_cmdline_user_args() else {}))
 var cold_jade:Dictionary={} if author_only else (load("res://scripts/world/bound_jade_owner_qa.gd").choose_review(review) if review!=null else (load("res://scripts/world/bound_jade_owner_qa.gd").choose(config,inventory) if "--qa-cold-jade-owner" in OS.get_cmdline_user_args() else {}))
 var fixed:Dictionary={} if author_only else (load("res://scripts/world/bound_fixed_land_qa.gd").choose_review(review) if review!=null else (load("res://scripts/world/bound_fixed_land_qa.gd").choose(config,inventory) if "--qa-cold-fixed-high-land" in OS.get_cmdline_user_args() else {}))
 if review!=null:
  high["source_native_review_context"]=review;high["review_fixed_choices"]=fixed
  high["review_highlake_choice"]=load("res://scripts/world/bound_highlake_owner_qa.gd").choose_review(review,cold_named)
 elif not fixed.is_empty():high["source_qa_fixed_choices"]=fixed
 if not author_only and review==null and "--qa-cold-highlake-owner" in OS.get_cmdline_user_args():
  var lake:Dictionary=load("res://scripts/world/bound_highlake_owner_qa.gd").choose(config,inventory,cold_named)
  if not lake.is_empty():high["source_qa_highlake_choice"]=lake
 var budget=load("res://scripts/land/stream_publication_budget.gd").new()
 budget.bind([low.get_meta("cell_stream"),high.root.get_meta("cell_stream")])
 var mine:Dictionary={} if author_only else (load("res://scripts/world/bound_mine_owner_qa.gd").choose_review(review) if review!=null else (load("res://scripts/world/bound_mine_owner_qa.gd").choose(config,inventory) if "--qa-cold-native-mine" in OS.get_cmdline_user_args() else {}))
 return {"low":low,"high":high,"cold_bog_qa":cold_bog,"cold_jade_qa":cold_jade,"source_qa_mine_choice":mine if review==null else {},"review_mine_choice":mine if review!=null else {},"source_native_review_context":review,"building_options":config.get("building_options",{}),"cave_artifact":config.get("cave_artifact"),"cave_host_verified":config.get("cave_host_verified",false)}

static func _build(data,raw_plan:Dictionary,active:Dictionary,owner:String,appended:Dictionary,cold_bowl:Dictionary={},review:RefCounted=null)->Dictionary:
 var rt=BOUND.new();rt._bound=data
 var plan:=raw_plan.duplicate(true)
 # Same existing explicit in-process debug-only QA runtime contract;
 # never persist these flags, authorize signed modes, or use in template.
 plan.schema=2;plan.native_route_certificate=true;plan.admission_owner_verified=true
 plan.lead_radius=48.;plan.vertical_lead=40.;plan.auto_interest=false
 var active_qa:=active.duplicate(true);active_qa.schema=1;active_qa.host_verified=true
 var cells:Array=[];cells.resize(data.cell_count())
 if not rt.configure_plan(plan,cells,data.land().skin(),SKIN.CELL*data.header_bake().step,active_qa):rt.free();return {}
 var scatter=HIGH_SCATTER.new() if owner=="high" else SCATTER.new()
 var path:String="user://scope-bound-"+("mobile" if load("res://scripts/visual/how_fine.gd").lite else "v2")+"-"+owner+"-scatter.res"
 if not scatter.configure_bound(data,rt,path,FileAccess.get_sha256(path)) or (owner=="high" and not scatter.setup_treads(data)) or not rt.pin_initial(scatter.admission_dependencies(rt._admission)) or not rt.prepare_manifest():scatter.free();rt.free();return {}
 var root:=Node3D.new();root.name="Land";rt.name="BakedCellStream";scatter.name="BakedScatterStream"
 root.add_child(rt);root.add_child(scatter);rt.scatter_stream=scatter;scatter.prepare(root,rt.initial_focus)
 if scatter.status().failed>0:root.free();return {}
 var land=data.land()
 if data.header_bake().notes.has("works"):
  load("res://scripts/land/features/water.gd").surface(land,root)
  load("res://scripts/land/wayside.gd").build(land,root)
 var things:Node3D=root.get_node("Things")
 if owner=="high":
  if not cold_bowl.is_empty():
   var bowl_owner:=BOWL_COLD.new();bowl_owner.name="OriginalBowlColdSourceQA"
   if not bowl_owner.configure(data,rt,things,cold_bowl,appended,review):bowl_owner.free();root.free();return {}
   root.add_child(bowl_owner)
   bowl_owner.prepare_initial_visuals(rt.initial_focus)
   print("BOUND COLD BOWL actual original far proxy rows=",bowl_owner.proxies.size())
  else:
   var holder:=Node3D.new();holder.name="OriginalBowlScatterResident";root.add_child(holder)
   var kinds:Dictionary={}
   for k in DRESS.chosen(land):kinds[k.name]=k
   var count:=0
   for kind in appended:
    for q in appended[kind]:
     DRESS.put_batch(land,holder,things,kinds[kind],q,DRESS.material(land,kinds[kind]))
     count+=q[2].size()
   if count!=(327 if load("res://scripts/visual/how_fine.gd").lite else 818):root.free();return {}
   root.set_meta("full_resident_bowl_appended",count)
  root.set_meta("dragon_highlake_tread_exact",scatter._treads.size()==4)
 rt.set_meta("lazy_snow_support",true)
 root.set_meta("land",land);root.set_meta("cell_stream",rt);root.set_meta("source_qa_only",true)
 print("BOUND WORLD SOURCE QA ",owner," near=",rt.initial_keys().size(),"/",data.cell_count()," initial scatter=",scatter.status())
 return {"root":root,"prepared":data.header_bake()}
