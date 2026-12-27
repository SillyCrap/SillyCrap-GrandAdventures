extends RefCounted
## Explicit prepared-high native candidate. Original MountainRock, cut,
## Ring, mouth, cover and all per-quality Bowl appends retain authority.
## No production flag/sidecar is bestowed here; caller supplies independently
## verified runtime host admission. Never mutate/re-cut original source.
const PREP=preload("res://scripts/land/high_prepared_generation.gd")
const ROCK=preload("res://scripts/world/mountain_rock.gd")
const DRESS=preload("res://scripts/land/dress.gd")

static func _overlap_xz(a:AABB,b:AABB)->bool:
 return a.position.x<=b.end.x and a.end.x>=b.position.x and a.position.z<=b.end.z and a.end.z>=b.position.z

static func _refuse(reason:String)->Dictionary:
 if "--cache-release-smoke" in OS.get_cmdline_user_args() or "--startup-profile" in OS.get_cmdline_user_args():
  printerr("WORLD STREAM PREFLIGHT high: "+reason)
 return {}

## Exact original native Bowl bytes are compiler/platform-sensitive. The
## Windows x86_64 values below were reproduced in both headless and actual
## Vulkan Forward+ using the official 4.8 stable engine: all 818 full and
## 327 lite original rows, order, variant, transform and snow bytes matched
## the independently prepared resource; one-mm mutations changed the digest.
## Other environments retain the existing reference and fail closed if their
## original bytes differ. This does not relax prepared/plan/package admission.
static func expected_bowl_digest(lite:bool)->String:
 if OS.get_name()=="Windows" and OS.has_feature("x86_64") and String(Engine.get_version_info().get("hash",""))=="6b1d9928daae3867beddb1110a99468b4b09cf34":
  return "2a31ff7f49d40d202e0b77e73becef3b0878ab656236a8a537de12e8f54f56b5" if lite else "565cbe4d424edcc378122f4ab6a4b14ed1b84d5d4fd6dc8610d311db45666d7e"
 return "c69c3a8e90c8acdfc0e5d7abc59ef4a1a9155b2270a687772ff501c242b3b66e" if lite else "ea6e4fc7235521e112c5cc1fdc868b48203789e4e3e0eb8a61b6744dcb352017"
## Pure detached builder, before any live layer replacement.
static func compose(prepared:Resource,plan:Dictionary,active:Dictionary,snow_rects:Array=[],permit:RefCounted=null,lazy_snow:=false)->Dictionary:
 if permit!=null:
  if not preload("res://scripts/land/cell_stream.gd").stream_allowed(permit):return _refuse("signed cell permit refused")
  if not permit.verify_prepared(prepared):return _refuse("exact prepared generation refused")
 elif not PREP.verify_draft(prepared):return _refuse("source prepared generation refused")
 if plan.get("source_sha")!=FileAccess.get_sha256(prepared.resource_path) or not plan.get("native_route_certificate",false) or not plan.get("admission_owner_verified",false):return _refuse("exact prepared bytes/plan authority mismatch")
 if plan.get("grid_keys",[]).size()!=prepared.cells.size():return _refuse("original grid count mismatch")
 var bowl=load("res://scripts/world/bee_bowl.gd")
 var before:Dictionary=prepared.strewn.duplicate(true)
 bowl.trees(prepared)
 var delta:=PREP.appended(before,prepared.strewn)
 prepared.strewn=before
 if not delta.get("ok",false):return _refuse("original bowl append identity unavailable")
 var lite:bool=load("res://scripts/visual/how_fine.gd").lite
 # Actual native audit exact original per-quality append content.
 var expected:=expected_bowl_digest(lite)
 if delta.digest!=expected:return _refuse("original bowl append digest mismatch")
 # Exact per-quality append identity; no infer/remove unresolved rows.
 var kinds:Dictionary={}
 var land=prepared.land()
 for k in DRESS.chosen(land):kinds[k.name]=k
 var pinned:={}
 var count:=0
 var cell_bounds:Array[AABB]=[]
 for pair in prepared.cells:cell_bounds.append(pair[0].get_aabb().merge(pair[1].get_aabb()))
 for name in delta.rows:
  if not kinds.has(name) or kinds[name].get("near",false):return _refuse("original bowl kind ownership mismatch")
  var k:Dictionary=kinds[name]
  for q in delta.rows[name]:
   var mesh:Mesh=DRESS.meshes(land,k,false)[q[0]]
   var shape:=mesh.get_aabb()
   if k.has("plain"):shape=shape.merge(DRESS.meshes(land,k,true)[q[0]].get_aabb())
   if k.has("speck"):shape=shape.merge(DRESS.meshes(land,k,true,"speck")[q[0]].get_aabb())
   for item in q[2]:
    count+=1
    var box:AABB=item[0]*shape
    for i in cell_bounds.size():
     # Whole original appended batch resident (including Ring-only or
     # unresolved origins). Pin every overlapping high source footprint.
     if _overlap_xz(box,cell_bounds[i]):pinned[i]=true
 if count!=(327 if lite else 818):return _refuse("original bowl instance count mismatch")
 var selected:=active.duplicate(true)
 for i in pinned:
  var key:String=plan.grid_keys[i]
  var rays:Variant=plan.probes.get(key,[])
  if not rays is Array or rays.is_empty():return _refuse("original bowl overlap face probe absent")
  # Original native face probe midpoint, entire cell and seam pinned.
  var at:Vector3=(rays[0][0]+rays[0][1])*.5
  selected.pins.append({"reason":"original full-resident BeeBowl appended batch overlaps high source cell "+key,"at":at,"requires_here":true,"registration_only":true})
 var support:Dictionary={"ok":true,"active":selected,"keys":PackedStringArray(),"batches":PackedStringArray()}
 if not lazy_snow:support=load("res://scripts/world/snow_stream_support_pins.gd").apply(prepared,plan,selected,snow_rects,permit)
 if not support.ok:return _refuse("eager snow support refused")
 var root:Node3D=prepared.build_stream_candidate(plan,support.active,permit)
 if not is_instance_valid(root):return _refuse("actual high baked runtime refused")
 var things:Node3D=root.get_node_or_null("Things")
 if not is_instance_valid(things):root.free();return _refuse("actual original Things owner absent")
 var holder:=Node3D.new();holder.name="OriginalBowlScatterResident";root.add_child(holder)
 # Same land material, original exact buffers/transforms/variant and
 # single Things/Lawn owner. All unresolved trees stay exactly where the
 # original owner put them. No coordinate edits, no dropping any batch.
 for name in delta.rows:
  var k:Dictionary=kinds[name]
  var paint:=DRESS.material(land,k)
  for q in delta.rows[name]:DRESS.put_batch(land,holder,things,k,q,paint)
 var rt:Node3D=root.get_meta("cell_stream")
 rt.set_meta("eager_snow_support_batches",support.batches)
 rt.set_meta("eager_snow_support_keys",support.keys)
 rt.set_meta("lazy_snow_support",lazy_snow)
 root.set_meta("full_resident_bowl_appended",count)
 root.set_meta("bowl_overlap_pins",pinned.size())
 root.set_meta("bowl_delta",delta.digest)
 return {"root":root,"prepared":prepared,"append_count":count,"overlap_pins":pinned.size(),"delta_digest":delta.digest,"expected_append":expected}

## Same exact original static notes and independent provider construction.
## No partial mutation of high until compose succeeds; original fallback
## remains available under unchanged MountainRock.put_up().
static func install(high,prepared:Resource,plan:Dictionary,active:Dictionary)->bool:
 var built:=compose(prepared,plan,active)
 if built.is_empty():return false
 return install_built(high,built)

static func install_built(high,built:Dictionary)->bool:
 var it:Resource=built.prepared
 high.rock=it
 var n:PackedFloat32Array=it.h
 high.fine=n;high.fine_x=roundi((high.X0-it.from.x)/it.step);high.fine_z=roundi((high.Z0-it.from.y)/it.step);high.heights.resize(high.w*high.d)
 for j in high.d:
  for i in high.w:high.heights[j*high.w+i]=n[(high.fine_z+j*2)*it.w+high.fine_x+i*2]
 var bowl=load("res://scripts/world/bee_bowl.gd")
 high.add_child(built.root)
 high.add_child(bowl.rock(it.land().skin()))
 load("res://scripts/world/hollow_cloud.gd").put(high);high.set_meta("land",it.land())
 var body:=StaticBody3D.new();body.name="RockAroundMine";body.add_to_group("land")
 var mesh:=MeshInstance3D.new();mesh.mesh=it.notes.mouths;mesh.material_override=it.land().skin();body.add_child(mesh)
 var shape:=CollisionShape3D.new();var solid:=ConcavePolygonShape3D.new();solid.set_faces(preload("res://scripts/land/collision_faces.gd").extract(mesh.mesh));shape.shape=solid;body.add_child(shape);high.add_child(body)
 if not load("res://scripts/world/lower_slopes.gd").there():high.add_child(load("res://scripts/land_seam.gd").new().build(high.terrain,high))
 if DisplayServer.get_name()!="headless":
  var under:=n.duplicate()
  for z in range(high.fine_z+381,it.d):
   for x in range(int((-220.-it.from.x)/2.),int((160.-it.from.x)/2.)+1):under[z*it.w+x]=-300.
  load("res://scripts/land_cover.gd").install(high,under,it.w,it.d,it.from,it.step,8,1.6,load("res://scripts/jade_bores.gd").CLEAR)
 if OS.is_debug_build() and not ROCK.fits(high):push_error("Prepared high source road/yard mismatch")
 return true
