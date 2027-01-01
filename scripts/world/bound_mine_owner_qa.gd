extends Node3D
## Actual independent source-only original Jade Mine + its native Golden
## Honey route. All original builders, rail routes, carts, shape sources,
## mutable state and original checkpoint installer remain authoritative.
## Only the chosen genuine initial owner locality may delay this group.
const FLAG="--qa-cold-native-mine"
const HOME=preload("res://scripts/world/home_lowland_interest.gd")
const WOOD=preload("res://scripts/world/stump_wood.gd")
const BOG=preload("res://scripts/world/bog_land.gd")
const NAMED=preload("res://scripts/world/bound_named_checkpoint_qa.gd")
const TARGET=preload("res://scripts/world/cold_lowland_target_interest_qa.gd")
const SITES=preload("res://scripts/upper_route_checkpoints.gd")
const SHAPES=preload("res://scripts/world/highlake_native_shape_qa.gd")
const BAKE=preload("res://scripts/buildings/assembly_bake.gd")
const PREP=preload("res://scripts/land/high_prepared_generation.gd")
const DATA=preload("res://scripts/land/bound_slope_data.gd")
const FINE=preload("res://scripts/visual/how_fine.gd")
const AUTHORITY=preload("res://scripts/world/bound_region_authority.gd")
const REVIEW_FAR="user://bound-region-author/mine/far.scn"
const FAR="user://jade-mine-original-far.draft.scn"
const OBS="user://jade-mine-original-author-record.draft.bin"
const GOLD="user://jade-mine-golden-connected-native.draft.bin"
const OBS_SHA="e0b117001d3ca35a679c39575801505435e94dedba75ffe182f7090a8c6ff9cf"
const GOLD_SHA="be0722b23a6401f5e243091befee06ea609fba479ee219bf96ccf2c768cec410"
const FAR_SHA="79d263936dcead5765a5174225cb06a98432b5f279ed10ecabd45aeed80c6199"
# Independently observed actual full native ordinary Main with no stream
# authority. Eager saved Mine has two normally settled HoneyPots and a
# distinct exact native shape digest from the disabled scoped builder.
const EAGER="user://ordinary-mine-physical-observation.draft.bin"
const EAGER_SHA="3bc20c2ff2772df885db2cf5f2a52b92f466bba26d1a25bfece0f4951995c5ae"
const EAGER_CONTEXT={"res://scripts/level.gd":"038122a009fc1669700244e8c6143fbd52dc19e281e15f8ebf3edff94713a4a3","res://scripts/world_budget.gd":"b51751a658f32c8c93a5cf552d6f8c58d18cde958b830a9c9895d6df9d783045","res://scripts/after_build.gd":"f782bd26e7cb7c857d51eb38528007b034a613ae0de66ec98d1643b7fa6a1447","res://scripts/props/honey.gd":"295c8d8d6a347ce3934602c865687bc1355bfd3b4baf7694cd9e03f89bf26903","res://scripts/props/campfire.gd":"ed960b32c644be2ef69504ad1564942c8797526bbe1755fed3785db721aff6a8","res://scripts/upper_route_checkpoints.gd":"d9cfb5724de70957e407b23e791d28e646f404a892288c22fc70ebed8344d857","res://scripts/high_mountain.gd":"c9e4532759dc61e7ab95fa5d888d05d061480a0d60e8910f1c5d077b00ee7c9c","res://scripts/visual/how_fine.gd":"5f4bd6766c3eb60c75b809638b757b401a2f57c3e7081e76cc37e2eb67d0cb4a"}
const CONNECTED_NAMES=["JadeLineCart0","JadeLineCart1","JadeLineCart2","JadeLineCart3","JadeLineCart4","JadeLineCart5","FallsArcadeMinecart","JadeLineCart7","JadeLineCart8"]
const SAVED_OWNER_PREFIX="independent:SourceQAMine/"
const IDS=["jade_mine","jade_exchange","honeyvein_lower","cliffworks","ash_adit","old_survey_walk","golden_chasm"]
const GRID=24.
const FAR_BOX=AABB(Vector3(-275.,80.,-950.),Vector3(260.,180.,260.))
const LEAD=180.
const FAR_LEAD=700.
enum State {COLD,REQUESTED,MOUNTING,PUBLISHED,READY,FAILED}
var state:=State.COLD
var level:Node3D
var mine:Node3D
var host:Node
var choice:Dictionary={}
var cells:Dictionary={}
var far_visuals:Node3D
var _far_pending:=false
var _far_started:=0
var _request_start:=0
var _memory:=0
var _poll:=0.
var max_stage:=0
var _certified_permit:RefCounted
var _review_context:RefCounted
var _far_path:=FAR
var _far_sha:=FAR_SHA
static func allowed()->bool:
 return OS.is_debug_build() and not OS.has_feature("template") and FLAG in OS.get_cmdline_user_args() and "--qa-bound-world-main" in OS.get_cmdline_user_args() and FINE.lite and FINE.plain_materials() and FINE.handheld==1
static func _read(path:String,expected:String)->Dictionary:
 if FileAccess.get_sha256(path)!=expected:return {}
 var f:=FileAccess.open(path,FileAccess.READ)
 if f==null:return {}
 var v:Variant=f.get_var(false)
 return v if v is Dictionary else {}
static func _distance(at:Vector3,box:AABB)->float:
 var q:=Vector3(clampf(at.x,box.position.x,box.end.x),clampf(at.y,box.position.y,box.end.y),clampf(at.z,box.position.z,box.end.z));return at.distance_to(q)
static func _cell(at:Vector3)->Vector3i:return Vector3i((at/GRID).floor())
static func _intersects(box:AABB,index:Dictionary)->bool:
 var lo:=_cell(box.position);var hi:=_cell(box.end)
 for x in range(lo.x,hi.x+1):
  for y in range(lo.y,hi.y+1):
   for z in range(lo.z,hi.z+1):
    if index.has(Vector3i(x,y,z)):return true
 return false
static func _proof()->Dictionary:
 if not allowed():return {}
 var m:=_read(OBS,OBS_SHA);var g:=_read(GOLD,GOLD_SHA)
 if m.is_empty() or g.is_empty() or m.get("far_sha")!=FAR_SHA or FileAccess.get_sha256(FAR)!=FAR_SHA or not ResourceLoader.exists(FAR,"PackedScene"):return {}
 var ctx:Dictionary=m.source_context
 if ctx.raw_high!=FileAccess.get_sha256(PREP.SOURCE) or ctx.prepared_high!=FileAccess.get_sha256(DATA.HIGH) or ctx.native_engine!=Engine.get_version_info().hash or ctx.building_context!=BAKE.source_context():return {}
 for p in ctx.source:
  if FileAccess.get_sha256(p)!=ctx.source[p]:return {}
 if m.shape.count!=141 or g.golden_shape.count!=22 or m.cells.size()!=438 or g.golden_cells.size()!=103 or m.native_rows!=483 or g.native_secret_lines!=2 or g.connected_mine_shape.count!=159 or g.connected_mine_cells.size()!=762 or g.connected_shuttles!=CONNECTED_NAMES:return {}
 return {"mine":m,"gold":g}
# Anonymous original collider names are not stable NodePaths. Only
# independently witnessed source structural ancestry plus the exact whole
# original physical shape digest can admit this debug-only saved owner.
static func supplement_registry(registry:Dictionary)->Dictionary:
 var proof:=_proof()
 if proof.is_empty() or not registry.get("pads") is Dictionary or not registry.get("owners") is Dictionary:return {}
 var out:=registry.duplicate(true)
 for id in ["jade_exchange","old_survey_walk","golden_chasm"]:
  var row:Dictionary=proof.gold.sites.get(id,{})
  if row.is_empty() or row.pads.size()!=5 or row.owners.size()!=5:return {}
  var tokens:Array=[]
  for witness in row.owners:tokens.append(SAVED_OWNER_PREFIX+str(witness).sha256_text())
  for key in row.aliases:
   if out.pads.has(key) and out.pads[key]!=row.pads:return {}
   if out.owners.has(key) and out.owners[key].size()==5 and out.owners[key].all(func(owner):return owner is String and not owner.is_empty()):continue
   out.pads[key]=row.pads;out.owners[key]=tokens
 return out
# A valid original unresolved challenge is allowed to keep only the
# exact coupled native Mine group resident. No pending/retry authority
# is granted here; original CheckpointBear.restore still owns it.
static func pending_native_selection(bear:Dictionary,preview:Dictionary,registry:Dictionary)->Dictionary:
 var proof:=_proof()
 if proof.is_empty():return {}
 var pending:Variant=bear.get("pending",[]);var proposed:Variant=bear.get("proposed_slots",[]);var retry:Variant=bear.get("retry_slot",0);var rewarded:Variant=bear.get("rewarded",[])
 if not pending is Array or pending.size()!=1 or not pending[0] is String or not proof.gold.sites.has(pending[0]) or not proposed is Array or proposed.is_empty() or not rewarded is Array or pending[0] in rewarded or not (retry is int or retry is float) or retry!=0:return {}
 var row:Dictionary=proof.gold.sites[pending[0]];var slots:Dictionary={}
 for key in row.aliases:
  if not registry.pads.has(key) or registry.pads[key]!=row.pads:return {}
 for slot in proposed:
  if not (slot is int or slot is float) or not is_finite(float(slot)) or float(slot)!=float(int(slot)) or int(slot)<1 or int(slot)>5 or slots.has(int(slot)):return {}
  slots[int(slot)]=true
  var saved:Dictionary={}
  for p in preview.rows:
   if p.seat==int(slot):saved=p;break
  if saved.is_empty():return {}
  var exact:=false
  for site in proof.gold.sites.values():
   if site.aliases.has(saved.center_key) and site.pads[int(slot)-1].is_equal_approx(saved.pad_candidate):exact=true;break
  if not exact:return {}
 return {"site":pending[0],"aliases":row.aliases.duplicate(),"proposed_slots":slots.keys()}
# Only use the separately authored full ordinary eager witness for the
# actual eager Mine of an explicit selected native Continue. The original
# delayed owner proof remains unchanged and cannot be substituted here.
static func eager_saved_proof(proof:Dictionary)->Dictionary:
 if not allowed() or proof.is_empty():return {}
 for p in EAGER_CONTEXT:
  if FileAccess.get_sha256(p)!=EAGER_CONTEXT[p]:return {}
 var eager:=_read(EAGER,EAGER_SHA)
 if eager.get("authority",true)!=false or eager.get("names")!=CONNECTED_NAMES or eager.get("golden_shape")!=proof.gold.golden_shape or eager.get("mine_shape",{}).get("count")!=159 or not eager.get("sites") is Dictionary:return {}
 for id in ["jade_exchange","honeyvein_lower","ash_adit","cliffworks","old_survey_walk","golden_chasm"]:
  var a:Dictionary=proof.gold.sites.get(id,{})
  var b:Dictionary=eager.sites.get(id,{})
  if a.is_empty() or b.is_empty() or a.fire!=b.fire or a.center!=b.center or a.pads!=b.pads or b.owners.size()!=5 or a.aliases.size()!=b.aliases.size() or not a.aliases.all(func(k):return k in b.aliases):return {}
  # The title supplemental anonymous witnesses are independently identical
  # for these three groups; keep that exact structural token assignment.
  if id in ["jade_exchange","old_survey_walk","golden_chasm"] and a.owners!=b.owners:return {}
 return eager
static func source_saved_owner_matches(main:Node,hit:Dictionary,expected:String)->bool:
 if not allowed() or not expected.begins_with(SAVED_OWNER_PREFIX) or not is_instance_valid(main) or main.get_script().resource_path!="res://scripts/main.gd" or main._world_stream_package!=null or not main.world_stream_selection.get("source_qa_only",false) or not main.world_stream_candidate.get("bound_source_qa",false) or not main.world_stream_decision.get("stream",false) or main.world_stream_decision.get("mode")!="offline_continue":return false
 var proof:=_proof();var eager:=eager_saved_proof(proof)
 if eager.is_empty() or not is_instance_valid(main.level) or not is_instance_valid(main.level.mine):return false
 var root_mine:Node3D=main.level.mine;var golden:Node3D=main.level.get_node_or_null("GoldenHoneyRoute")
 var body=hit.get("collider")
 if not is_instance_valid(golden) or not is_instance_valid(body) or not body.is_inside_tree():return false
 if root_mine.has_meta("source_qa_cold_mine") or root_mine.get_script().resource_path!="res://scripts/jade_mine.gd" or SHAPES.capture(root_mine)!=eager.mine_shape or SHAPES.capture(golden)!=eager.golden_shape:return false
 if root_mine.line_hub.shuttles.map(func(c):return String(c.name))!=CONNECTED_NAMES:return false
 var source:Node3D=root_mine if root_mine.is_ancestor_of(body) else golden if golden.is_ancestor_of(body) else null
 if source==null:return false
 var witness:=_native_owner(source,body)
 if SAVED_OWNER_PREFIX+str(witness).sha256_text()!=expected:return false
 for id in ["jade_exchange","old_survey_walk","golden_chasm"]:
  if eager.sites[id].owners.has(witness):return true
 return false
static func choose(config:Dictionary,inventory:Dictionary)->Dictionary:
 if not allowed() or not config.get("bound_actual_mode") in ["offline_fresh","offline_continue"] or config.get("bound_actual_arrival")!=config.get("bound_actual_mode") or config.get("verified_package")!=null:return {}
 var proof:=_proof()
 if proof.is_empty():return {}
 var m:Dictionary=proof.mine;var g:Dictionary=proof.gold
 var source:=NAMED._registry(inventory);var saved:=NAMED.saved_interest(config,inventory)
 if source.is_empty() or not saved.get("ok",false):return {}
 var original:Dictionary={};var scoped:Dictionary=g.sites
 for id in IDS:
  if source.named.has(id):original[id]=source.named[id]
  if not original.has(id) and not scoped.has(id):return {}
  for row in [original.get(id,{}),scoped.get(id,{})]:
   if row.is_empty():continue
   if row.pads.size()!=5 or row.owners.size()!=5 or row.aliases.is_empty():return {}
   if saved.keys.any(func(key):return row.aliases.has(key)):return {}
 var index:Dictionary={}
 for k in m.cells+g.connected_mine_cells+g.golden_cells:index[k]=true
 var points:Array=saved.points.duplicate();var active:Dictionary=config.get("high_active",{})
 for p in active.get("seats",[]):points.append(p.get("at"))
 points.append_array(active.get("cameras",[]))
 for p in active.get("pins",[]):
  if not p.get("registration_only",false):points.append(p.get("at"))
 if points.is_empty() or not points.all(func(p):return p is Vector3 and p.is_finite()) or points.any(func(p):return _intersects(AABB(p-Vector3.ONE*2.,Vector3.ONE*4.),index)):return {}
 var need_far:bool=points.any(func(p):return not HOME.inside(p,true) and _distance(p,FAR_BOX)<=FAR_LEAD)
 var pending:=false
 if need_far:
  pending=ResourceLoader.load_threaded_request(FAR,"PackedScene",false,ResourceLoader.CACHE_MODE_IGNORE_DEEP)==OK
  if not pending:return {}
 return {"source_only":true,"mine":m,"gold":g,"original":original,"scoped":scoped,"cells":index,"far_pending":pending,"need_far":need_far}
static func certified_artifacts()->PackedStringArray:return PackedStringArray(["owner.res","far.scn"])
static func _sealed_shape(row:Variant)->bool:
 return row is Dictionary and row.size()==2 and row.get("count") is int and row.count>0 and row.get("sha") is String and row.sha.length()==64 and row.sha.to_lower()==row.sha and row.sha.is_valid_hex_number(false)
static func _sealed_cells(rows:Variant)->bool:
 if not rows is Array or rows.is_empty():return false
 var unique:Dictionary={}
 for key in rows:
  if not key is Vector3i or unique.has(key):return false
  unique[key]=true
 return true
static func _sealed_site(row:Variant)->bool:
 if not row is Dictionary or not row.get("fire") is String or not row.get("center") is Vector3 or not row.center.is_finite() or not row.get("pads") is PackedVector3Array or row.pads.size()!=5 or not row.get("owners") is Array or row.owners.size()!=5 or not row.get("aliases") is Array or row.aliases.is_empty():return false
 for p in row.pads:
  if not p.is_finite():return false
 for k in row.aliases:
  if not k is Vector3i:return false
 for owner in row.owners:
  if owner is String:
   if owner.is_empty():return false
  elif owner is Array:
   if owner.size()!=4 or not owner[0] is String or not owner[1] is Array or not owner[2] is Array or owner[1].size()!=owner[2].size() or not owner[3] is String:return false
   for i in owner[1].size():
    if not owner[1][i] is int or owner[1][i]<0 or not owner[2][i] is String:return false
  else:return false
 return true
static func certified_record_ok(record:Dictionary)->bool:
 if record.size()!=6 or record.get("schema")!=1 or not record.has_all(["mine","gold","eager","disabled_connected","original"]):return false
 var m:Variant=record.mine;var g:Variant=record.gold;var e:Variant=record.eager
 if not m is Dictionary or not g is Dictionary or not e is Dictionary or not record.original is Dictionary:return false
 if not m.has_all(["shape","cells","native_rows","source_context"]) or not g.has_all(["golden_shape","native_secret_lines","connected_mine_cells","golden_cells","connected_shuttles","sites"]) or not e.has_all(["mine_shape","golden_shape","sites"]):return false
 if not _sealed_shape(m.shape) or not _sealed_shape(g.golden_shape) or not _sealed_shape(e.mine_shape) or not _sealed_shape(record.disabled_connected) or record.disabled_connected.count!=e.mine_shape.count or g.golden_shape!=e.golden_shape or g.connected_shuttles!=CONNECTED_NAMES or g.native_secret_lines!=2:return false
 if not _sealed_cells(m.cells) or not _sealed_cells(g.connected_mine_cells) or not _sealed_cells(g.golden_cells) or not m.native_rows is int or m.native_rows<=0 or not m.source_context is Dictionary or m.source_context.is_empty():return false
 if not g.sites is Dictionary or not e.sites is Dictionary:return false
 for id in IDS:
  var a:Variant=record.original.get(id);var b:Variant=g.sites.get(id);var c:Variant=e.sites.get(id)
  if a==null and b==null:return false
  if a!=null and not _sealed_site(a):return false
  if b!=null:
   if not _sealed_site(b) or not _sealed_site(c) or b.fire!=c.fire or b.center!=c.center or b.pads!=c.pads or b.aliases!=c.aliases:return false
 return true
static func choose_certified(permit:RefCounted)->Dictionary:
 if not AUTHORITY.compiled(permit):return {}
 return _choose_typed_context(permit,false)
static func choose_review(ctx:RefCounted)->Dictionary:
 if not AUTHORITY.review(ctx):return {}
 return _choose_typed_context(ctx,true)
static func _choose_typed_context(ctx:RefCounted,source_only:bool)->Dictionary:
 var bind:Dictionary=ctx.bound_region_binding("mine")
 if bind.is_empty():return {}
 return _select_typed(bind.record,ctx.bound_region_selection(),ctx.registry(),source_only)
# Pure typed locality selection shared by compiled and explicit source-native
# review. The caller still must establish the actual context authority.
static func _select_typed(r:Dictionary,sel:Dictionary,registry:Dictionary,source_only:bool)->Dictionary:
 if r.is_empty() or sel.is_empty() or not sel.get("durable_complete",false) or sel.get("pending_bear",true) or not registry.get("pads") is Dictionary:return {}
 for id in IDS:
  var row:Dictionary=r.original.get(id,r.gold.sites.get(id,{}))
  if row.is_empty():return {}
  for key in row.aliases:
   if not registry.pads.has(key) or registry.pads[key]!=row.pads:return {}
   if key in sel.durable_keys:return {}
 var index:Dictionary={}
 for key in r.mine.cells+r.gold.connected_mine_cells+r.gold.golden_cells:index[key]=true
 var points:Array=sel.durable_points.duplicate();var active:Dictionary=sel.active.high
 for p in active.seats:points.append(p.at)
 points.append_array(active.cameras)
 for p in active.pins:
  if not p.get("registration_only",false):points.append(p.at)
 if points.is_empty() or points.any(func(p):return not p is Vector3 or not p.is_finite() or _intersects(AABB(p-Vector3.ONE*2.,Vector3.ONE*4.),index)):return {}
 var need:bool=points.any(func(p):return not HOME.inside(p,true) and _distance(p,FAR_BOX)<=FAR_LEAD)
 return {"source_only":source_only,"mine":r.mine,"gold":r.gold,"eager":r.eager,"disabled_connected":r.disabled_connected,"original":r.original,"scoped":r.gold.sites,"cells":index,"far_pending":false,"need_far":need}
func configure(world:Node3D,owner:Node3D,record:Dictionary,regional_context:RefCounted=null)->bool:
 if regional_context==null:
  if not allowed() or record.get("source_only",false)!=true:return false
 else:
  var reviewing:=AUTHORITY.review(regional_context)
  if not reviewing and not AUTHORITY.compiled(regional_context):return false
  var expected:=choose_review(regional_context) if reviewing else choose_certified(regional_context)
  if record.is_empty() or record!=expected:return false
  var b:Dictionary=regional_context.bound_region_binding("mine")
  if b.is_empty() or not b.artifacts.has("far.scn"):return false
  var artifact:Dictionary=b.artifacts["far.scn"]
  if reviewing:
   # Exact inventoried source observation only. No supplied external path,
   # mutable source substitution or compiled permit can originate here.
   if artifact.get("path")!=REVIEW_FAR or not artifact.get("bytes") is int or artifact.bytes<=0:return false
   var file:=FileAccess.open(REVIEW_FAR,FileAccess.READ)
   if file==null or file.get_length()!=artifact.bytes or FileAccess.get_sha256(REVIEW_FAR)!=artifact.sha256:return false
   _review_context=regional_context
  else:_certified_permit=regional_context
  _far_path=artifact.path;_far_sha=artifact.sha256
 name="OriginalMineColdOwnerSourceQA";level=world;mine=owner;choice=record;cells=record.cells;_far_pending=record.far_pending
 if record.need_far:
  if _typed_context():_far_pending=ResourceLoader.load_threaded_request(_far_path,"PackedScene",false,ResourceLoader.CACHE_MODE_IGNORE_DEEP)==OK
  if not _far_pending:return false
  var scene:PackedScene=ResourceLoader.load_threaded_get(_far_path);_far_pending=false
  if not _install_far(scene):return false
 # Preserve original logically known mine object and safe route-hint
 # metadata, but no rails, cars, deep structures or physical root yet.
 mine.name="JadeMine";mine.line_hub=load("res://scripts/jade_mine_hub.gd").new();mine.line_hub.mine=mine
 mine.set_meta("source_qa_cold_mine",true)
 print("MINE COLD actual original whole mine/Golden physical owners omitted; far resident=",is_instance_valid(far_visuals))
 return true
func _typed_context()->bool:return _certified_permit!=null or _review_context!=null
func runtime_allowed()->bool:
 if _review_context!=null:return AUTHORITY.review(_review_context) and _review_context.valid_bound_region_runtime("mine")
 if _certified_permit!=null:return AUTHORITY.compiled(_certified_permit) and _certified_permit.valid_bound_region_runtime("mine")
 return allowed()
func set_host(h:Node):host=h
func cold_ids()->Array:return [] if state==State.READY else IDS.duplicate()
func _install_far(scene:PackedScene)->bool:
 if scene==null or (_typed_context() and not runtime_allowed()) or FileAccess.get_sha256(_far_path)!=_far_sha:return false
 var n:Node3D=scene.instantiate()
 if n==null or n.get_script()!=null or n.get_child_count()!=choice.mine.native_rows or n.get_meta("source_only",false)!=true or n.get_meta("physical_authority",true)!=false or n.get_meta("native_region","")!="jade_mine" or n.get_meta("source_context",{})!=choice.mine.source_context or n.get_meta("original_shape_observation",{})!=choice.mine.shape or n.get_meta("native_guard_cells",[])!=choice.mine.cells or not n.find_children("*","CollisionObject3D",true,false).is_empty():
  if is_instance_valid(n):n.free()
  return false
 n.name="OriginalJadeMineExternalFarSourceQA";far_visuals=n;add_child(n)
 return true
func _request_far():
 if state!=State.COLD or _far_pending or is_instance_valid(far_visuals) or (_typed_context() and not runtime_allowed()):return
 _far_started=Time.get_ticks_msec();_far_pending=ResourceLoader.load_threaded_request(_far_path,"PackedScene",false,ResourceLoader.CACHE_MODE_IGNORE_DEEP)==OK
 if not _far_pending:request("original native far request failed")
func reveal_ready(actor:CharacterBody3D,at:Vector3)->bool:
 if state==State.READY or is_instance_valid(far_visuals) or actor==null or not is_instance_valid(host) or host._seat_for_actor(actor)==0:return true
 if _distance(at,FAR_BOX)>FAR_LEAD:return true
 if TARGET.intent_velocity(actor).length()>.15 or not HOME.inside(at,true):_request_far()
 return HOME.inside(at,true) or is_instance_valid(far_visuals) or state==State.READY
func transport_ready(at:Vector3,actor:Node)->bool:
 if state==State.READY or not _intersects(AABB(at-Vector3.ONE,Vector3.ONE*2.),cells):return true
 if is_instance_valid(actor) and is_instance_valid(host) and actor is CharacterBody3D and host._seat_for_actor(actor)>0:request("original actual passenger transport destination")
 return false
func direct_ready(at:Vector3)->bool:
 if state==State.READY:return true
 if _intersects(AABB(at-Vector3.ONE,Vector3.ONE*2.),cells):request("actual direct native target");return false
 if not HOME.inside(at,true) and _distance(at,FAR_BOX)<=FAR_LEAD:
  _request_far();return is_instance_valid(far_visuals)
 return true
func sweep_ready(box:AABB,actor:CharacterBody3D=null)->bool:
 if state==State.READY:return true
 if not _intersects(box,cells):return reveal_ready(actor,box.get_center())
 if is_instance_valid(actor) and is_instance_valid(host) and host._seat_for_actor(actor)>0:request("actual assigned native mine body sweep")
 return false
func _nearest(at:Vector3)->Vector3:
 var closest:=Vector3.INF;var best:=INF
 for key:Vector3i in cells:
  var box:=AABB(Vector3(key)*GRID,Vector3.ONE*GRID);var q:=Vector3(clampf(at.x,box.position.x,box.end.x),clampf(at.y,box.position.y,box.end.y),clampf(at.z,box.position.z,box.end.z));var d:=at.distance_squared_to(q)
  if d<best:best=d;closest=q
 return closest
func _process(dt:float):
 if _far_pending:
  var status=ResourceLoader.load_threaded_get_status(_far_path)
  if status!=ResourceLoader.THREAD_LOAD_IN_PROGRESS:
   _far_pending=false;var scene:PackedScene=ResourceLoader.load_threaded_get(_far_path) if status in [ResourceLoader.THREAD_LOAD_LOADED,ResourceLoader.THREAD_LOAD_FAILED] else null
   if state==State.COLD:
    if not _install_far(scene):request("exact original far native fallback")
    else:print("MINE COLD exact original native external far ready rows=",far_visuals.get_child_count()," ms=",Time.get_ticks_msec()-_far_started)
 if state!=State.COLD or not is_instance_valid(host) or not host.admitted:return
 var main=host.get_parent()
 if not main.is_playing():return
 _poll-=dt
 if _poll>0.:return
 _poll=.20
 for seat in main.players:
  if not is_instance_valid(seat.pet) or seat.leaving or seat.pet.puppet or seat.pet.roster_dormant or host._seat_for_actor(seat.pet)==0:continue
  var at:Vector3=seat.pet.global_position;var v:=TARGET.intent_velocity(seat.pet)
  reveal_ready(seat.pet,at)
  if is_instance_valid(seat.cam) and is_instance_valid(seat.cam.cam) and not HOME.inside(seat.cam.cam.global_position,true) and _distance(seat.cam.cam.global_position,FAR_BOX)<=FAR_LEAD:_request_far()
  var way:=_nearest(at)-at
  if way.length()<=6. or (not _screened_lowland_walk(at) and way.length()<=LEAD and v.length()>.15 and v.normalized().dot(way.normalized())>.15):request("actual assigned controlled approaching native rail owner");return
static func _screened_lowland_walk(at:Vector3)->bool:
 # The home-to-Bog trail has no native mine entrance at this elevation.
 # Coarse mine cells under/above the path do not justify constructing rails.
 # Keep direct, transport, actual body sweep and immediate proximity guards.
 if not at.is_finite() or at.y<BOG.FLOOR-11. or at.y>WOOD.FLOOR+6.:return false
 var q:=Vector2(at.x,at.z)
 return (WOOD.BOX.has_point(q) and WOOD._to_line(q,WOOD.TRACK).x<=5.) or BOG.BOX.has_point(q)
func request(reason:String):
 if state!=State.COLD or (_typed_context() and not runtime_allowed()):return
 state=State.REQUESTED;_request_start=Time.get_ticks_msec();_memory=OS.get_static_memory_usage();print("MINE COLD actual original owner request ",reason);_mount.call_deferred()
func _live()->bool:
 if not is_instance_valid(level) or not is_instance_valid(mine) or not is_instance_valid(host) or not is_inside_tree():return false
 if _review_context!=null:return runtime_allowed()
 if _certified_permit!=null:return runtime_allowed() and _certified_permit.is_verified_for_stream()
 return true # legacy explicit source-QA behavior unchanged
func _fail(reason:String):state=State.FAILED;printerr("MINE COLD original owner refused ",reason)
func _phase(label:String,start:int):
 var dur:=Time.get_ticks_msec()-start;max_stage=maxi(max_stage,dur);print("MINE COLD original native phase ",label," ms=",dur)
func _core_lines():
 # The original deferred FallsArcadeMinecart append must occur AFTER
 # the original sixth shaft shuttle. These exact calls are indivisible.
 mine.line_hub.build(mine,level.high)
 mine.descent=mine.LongLine.new().build(mine.Bores.DESCENT,Color("6af4bf"),3)
 mine.descent.name="JadeIncline";mine.add_child(mine.descent);mine.line_hub._shuttle(mine.descent.track,5);mine.add_child(mine.line_hub)
func _mount():
 if not _live() or state!=State.REQUESTED:return
 state=State.MOUNTING;var main=host.get_parent();var mobile:bool=main._mobile_mode()
 mine.process_mode=Node.PROCESS_MODE_DISABLED
 if is_instance_valid(mine.line_hub) and mine.line_hub.get_parent()==null:mine.line_hub.free()
 # Exact original JadeMine.build ordered native constructor calls, source
 # file SHA pinned. Original procedural decor, rails/carts and geometry.
 mine._jade=Mats.jadeite().duplicate() as StandardMaterial3D;mine._jade.uv1_triplanar=true;mine._jade.uv1_scale=Vector3.ONE*.68;mine._jade.emission_energy_multiplier*=.56;mine._jade.rim=.36
 mine._dirt=Mats.jade_mine_tread();mine.line_hub=load("res://scripts/jade_mine_hub.gd").new();mine._rock=mine.line_hub.hall_material();mine._host=mine._lode_finish()
 var phases:Array=[["original mouth",mine._mouth.bind(level)],["original shaft",mine._shaft],["original hall",mine._chamber],["original shaft gallery",func():mine.GALLERIES.new().build_shaft(mine,mine.INSIDE)],["original all linked cart lines",_core_lines],["original excavation relief",func():load("res://scripts/jade_excavation_relief.gd").dress(mine,mine.line_hub.routes)],["original seven mine bees",mine._bees],["original seams",mine._install_seams],["original wayfinding",func():load("res://scripts/mine_wayfinding.gd").install(mine,level.high)]]
 for step in phases:
  if not _live():return
  var start:=Time.get_ticks_msec();step[1].call();_phase(step[0],start);await get_tree().process_frame
 if not _live():return
 var shuttle_names:Array=mine.line_hub.shuttles.map(func(c):return String(c.name))
 if SHAPES.capture(mine)!=choice.mine.shape or shuttle_names!=["JadeLineCart0","JadeLineCart1","JadeLineCart2","JadeLineCart3","JadeLineCart4","JadeLineCart5","FallsArcadeMinecart"] or mine.line_hub.routes.size()!=3 or mine.bees.size()!=7:
  print("MINE COLD actual authored shapes ",SHAPES.capture(mine)," expected ",choice.mine.shape," routes/shuttles ",shuttle_names);_fail("exact original mine shapes/rails differ");return
 print("MINE COLD exact original physical shape and shuttle identities ",choice.mine.shape," ",shuttle_names)
 mine.UNDERGROUND_LIGHT.shield_deep_meshes(mine,Valley.CAVE_LAYER);Valley.cave_layers(mine)
 load("res://scripts/world_budget.gd").tidy(mine,mobile)
 var start:=Time.get_ticks_msec();var golden=load("res://scripts/golden_honey_route.gd").new().build(level);golden.process_mode=Node.PROCESS_MODE_DISABLED;load("res://scripts/world_budget.gd").tidy(golden,mobile);level.add_child(golden);await get_tree().process_frame;await get_tree().process_frame;_phase("original Golden linked route",start)
 if not _live():return
 var eager:Dictionary=choice.eager if _typed_context() else eager_saved_proof(choice)
 # Independent source-native disabled post-budget trace; not final authority.
 # The ordinary owner settles two original HoneyPots only after floor registration.
 var disabled_connected:Dictionary=choice.disabled_connected if _typed_context() else {"count":159,"sha":"35f2661dc857d9e5504ff25c5f2f3e5ad3edc8217d450d8b837a5e1614111e7f"}
 if eager.is_empty() or SHAPES.capture(golden)!=choice.gold.golden_shape or golden.secret_lines.size()!=choice.gold.native_secret_lines or SHAPES.capture(mine)!=disabled_connected or mine.line_hub.shuttles.map(func(c):return String(c.name))!=CONNECTED_NAMES:
  print("MINE COLD actual disabled connected ",SHAPES.capture(mine)," expected ",disabled_connected," Golden ",SHAPES.capture(golden));_fail("exact original disabled Golden route differ");return
 var pots:Array=mine.find_children("*","StaticBody3D",true,false).filter(func(n):return n.is_in_group("honeypot"))
 if pots.size()!=2 or not pots.all(func(p):return p.get_script()!=null and p.get_script().resource_path=="res://scripts/props/honey.gd" and not p.broken and p.global_position==p.authored_world_site and not p.collectible_id.is_empty()):
  _fail("original two ungrounded HoneyPots differ before publication");return
 # Keep original owner admission closed (still MOUNTING), register physical
 # floor, then retry the original idempotent _ready's floor/metadata routine
 # with the same authored position and ID. build()/smash() never run again.
 mine.process_mode=Node.PROCESS_MODE_INHERIT;golden.process_mode=Node.PROCESS_MODE_INHERIT
 await get_tree().physics_frame;await get_tree().physics_frame
 for pot in pots:
  if not _live():return
  var id:String=pot.collectible_id;var authored:Vector3=pot.authored_world_site
  await pot._ready()
  if not _live():return
  if pot.collectible_id!=id or pot.authored_world_site!=authored or not level.get_meta(&"honey_collectible_sites",{}).has(id) or level.get_meta(&"honey_collectible_sites",{})[id]!=authored:
   mine.process_mode=Node.PROCESS_MODE_DISABLED;golden.process_mode=Node.PROCESS_MODE_DISABLED;_fail("native HoneyPot identity changed while retrying its floor");return
 await get_tree().physics_frame
 if not _live():return
 if SHAPES.capture(mine)!=eager.mine_shape or SHAPES.capture(golden)!=eager.golden_shape or mine.line_hub.shuttles.map(func(c):return String(c.name))!=CONNECTED_NAMES or golden.secret_lines.size()!=choice.gold.native_secret_lines:
  print("MINE COLD actual settled connected ",SHAPES.capture(mine)," expected ",eager.mine_shape," Golden ",SHAPES.capture(golden));mine.process_mode=Node.PROCESS_MODE_DISABLED;golden.process_mode=Node.PROCESS_MODE_DISABLED;_fail("exact original settled Golden route differ");return
 print("MINE COLD exact original settled connected shapes ",eager.mine_shape," Golden ",eager.golden_shape," original links=",golden.secret_lines.size()," total original cart identities=",CONNECTED_NAMES)
 if is_instance_valid(far_visuals):far_visuals.hide();far_visuals.queue_free();far_visuals=null
 state=State.PUBLISHED
 for i in 60:
  await SITES.install(level,IDS);await get_tree().physics_frame;await get_tree().physics_frame
  if not _live():return
  if _pads_ready(golden):
   if is_instance_valid(main.exploration_map):main.exploration_map.register_landmarks(level)
   state=State.READY;mine.remove_meta("source_qa_cold_mine");print("MINE COLD actual original owner READY ms=",Time.get_ticks_msec()-_request_start," static_delta=",OS.get_static_memory_usage()-_memory," max_stage_ms=",max_stage," sites=",IDS);return
 _fail("original seven native checkpoint physical groups refused")
static func _native_owner(source:Node3D,body:Node3D)->Array:
 var path:Array=[];var names:Array=[];var n:Node=body
 while n!=source:
  path.push_front(n.get_index());names.push_front("" if String(n.name).begins_with("@") else String(n.name));n=n.get_parent()
 return [String(source.name),path,names,body.get_class()]
func _row_exact(fire:Node3D,row:Dictionary,scoped:bool,golden:Node3D)->bool:
 if row.is_empty() or not fire.checkpoint_position().is_equal_approx(row.center) or not NAMED._same_pads(fire.seat_pads,row.pads):return false
 var game=get_tree().root.get_node("Game");var pads:Dictionary=game.get("_checkpoint_site_pads")
 for key in row.aliases:
  if not pads.has(key) or not NAMED._same_pads(pads[key],row.pads):return false
 var space:=level.get_world_3d().direct_space_state;var exclude:Array[RID]=[]
 for i in row.pads.size():
  var hit:Dictionary=host._native_floor_at(space,row.pads[i]-Vector3.UP,1.,exclude);var body=hit.get("collider")
  if not is_instance_valid(body) or hit.normal.y<.81 or absf(row.pads[i].y-hit.position.y-1.)>.035:return false
  if scoped:
   var source:Node3D=mine if mine.is_ancestor_of(body) else golden if golden.is_ancestor_of(body) else null
   if source==null or _native_owner(source,body)!=row.owners[i]:return false
  elif host._owner_name(hit)!=row.owners[i]:return false
 return true
func _pads_ready(golden:Node3D)->bool:
 for id in IDS:
  var original:Dictionary=choice.original.get(id,{});var scoped:Dictionary=choice.scoped.get(id,{})
  var row:Dictionary=original if not original.is_empty() else scoped;var fire=level.find_child(row.fire,true,false)
  if not is_instance_valid(fire) or String(fire.get_meta("checkpoint_site",""))!=id:return false
  # Honeyvein overlapping native floor rays can select either of two
  # independently observed original real physical owners. Both complete
  # exact five-pad witnesses must correspond to the original shape proof.
  if not _row_exact(fire,original,false,golden) and not _row_exact(fire,scoped,true,golden):return false
 return true
func _exit_tree():
 if _far_pending:ResourceLoader.load_threaded_get(_far_path);_far_pending=false
 if is_instance_valid(mine) and is_instance_valid(mine.line_hub) and mine.line_hub.get_parent()==null:mine.line_hub.free()

static func certified_saved_owner_matches(main:Node,hit:Dictionary,expected:String,permit:RefCounted)->bool:
 return AUTHORITY.compiled(permit) and _observed_saved_owner_matches(main,hit,expected,permit)
static func review_saved_owner_matches(main:Node,hit:Dictionary,expected:String,ctx:RefCounted)->bool:
 return AUTHORITY.review(ctx) and _observed_saved_owner_matches(main,hit,expected,ctx)

static func _observed_saved_owner_matches(main:Node,hit:Dictionary,expected:String,permit:RefCounted)->bool:
 if not AUTHORITY.accepts(permit) or not expected.begins_with("independent:") or hit.is_empty() or hit.normal.y<.81:return false
 var bind:Dictionary=permit.bound_region_binding("mine");var sel:Dictionary=permit.bound_region_selection()
 if bind.is_empty() or sel.is_empty() or sel.arrival_mode!="offline_continue" or not is_instance_valid(main) or not is_instance_valid(main.level) or not is_instance_valid(main.level.mine):return false
 var root_mine:Node3D=main.level.mine;var golden:Node3D=main.level.get_node_or_null("GoldenHoneyRoute");var body=hit.get("collider");var e:Dictionary=bind.record.eager
 if not is_instance_valid(golden) or not is_instance_valid(body) or not body.is_inside_tree() or root_mine.has_meta("source_qa_cold_mine") or root_mine.get_script().resource_path!="res://scripts/jade_mine.gd":return false
 if SHAPES.capture(root_mine)!=e.mine_shape or SHAPES.capture(golden)!=e.golden_shape or root_mine.line_hub.shuttles.map(func(c):return String(c.name))!=CONNECTED_NAMES:return false
 var source:Node3D=root_mine if root_mine.is_ancestor_of(body) else golden if golden.is_ancestor_of(body) else null
 if source==null:return false
 var witness:=_native_owner(source,body)
 # Exact same independently witnessed overlapping native support at a
 # specific original pad can select either original named floor or scoped
 # structural floor. No generic mine body or approximate position grant.
 for site in e.sites:
  var row:Dictionary=e.sites[site]
  var original:Dictionary=bind.record.original.get(site,{})
  for i in row.pads.size():
   var at:Vector3=row.pads[i]-Vector3.UP
   if hit.position.distance_to(at)>.035 or witness!=row.owners[i]:continue
   if expected=="independent:MineOwner/"+str(witness).sha256_text():return true
   if not original.is_empty() and original.pads==row.pads and original.aliases==row.aliases and original.owners[i] is String and expected==original.owners[i]:return true
 return false
