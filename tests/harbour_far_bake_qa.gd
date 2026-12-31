extends SceneTree
## Actual seven Harbour house assembly/placement loop. Source-only
## comparison in independent ordinary and baked native processes.
var MAKER
var BAKE
var FINE
var HARBOUR
var FAR
var good:=0
var bad:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String)->bool:
 good+=int(ok);bad+=int(not ok);print(("PASS " if ok else "FAIL ")+label);return ok
func hash_data(v:Variant)->String:
 var ctx:=HashingContext.new();ctx.start(HashingContext.HASH_SHA256);ctx.update(var_to_bytes(v));return ctx.finish().hex_encode()
func material_key(mat:Material,plan:Dictionary)->String:
 var canonical:Dictionary=MAKER._bake_materials(plan)
 if mat==null:return "null"
 for label in canonical:
  if canonical[label]==mat:return label
 return mat.resource_path+"|"+mat.resource_name+"|"+mat.get_class()
func mesh_stamp(mesh:ArrayMesh,plan:Dictionary)->String:
 var rows:Array=[]
 for i in mesh.get_surface_count():
  var name_:=mesh.surface_get_name(i)
  if name_.begins_with("own:"):name_="own:source_material"
  rows.append([mesh.surface_get_arrays(i),mesh.surface_get_primitive_type(i),mesh.surface_get_format(i),name_,material_key(mesh.surface_get_material(i),plan)])
 return hash_data(rows)
func stamp(n:Node3D)->Dictionary:
 var p:Dictionary=n.get_meta("order");var near=n.get_node("Near") as MeshInstance3D;var far=n.get_node("Far") as MeshInstance3D
 var root_data:Array=[]
 for k in ["order","size","sockets","levels","bore","ties","route","triangles"]:root_data.append(n.get_meta(k))
 var doors:Array=[]
 for d in n.get_children():
  if d.get_script()!=load("res://scripts/buildings/swing_door.gd"):continue
  var leaf:MeshInstance3D=d.get_node("Leaf");var area:=d.get_child(1) as Area3D;var col:=area.get_child(0) as CollisionShape3D
  doors.append([d.transform,d.size,d.rest,d.angle,leaf.rotation,leaf.visibility_range_end,mesh_stamp(leaf.mesh,p),col.transform,col.shape.size,area.collision_layer,area.collision_mask])
 var body=n.get_node_or_null("Body");var shapes:Array=[];var body_data:Array=[]
 if body:
  for col:CollisionShape3D in body.get_children():
   shapes.append([col.transform,col.shape.size if col.shape is BoxShape3D else col.shape.points,col.disabled])
  var panes:Array=[]
  for id in body.panes:panes.append([id,body.panes[id].get_index()])
  var loose:Array=body.loose.duplicate(true)
  for row:Dictionary in loose:
   if str(row.get("finish","")).begins_with("own:"):
    # Existing procedural output's own: suffix is a process-local material
    # ID. The live cache must restore the matching material's new ID.
    var source_material:Material
    for i in near.mesh.get_surface_count():
     if near.mesh.surface_get_name(i)==row.finish:source_material=near.mesh.surface_get_material(i);break
    row.finish="own:"+material_key(source_material,p)
  body_data=[loose,body.springs,panes,body.collision_layer,body.collision_mask,body.state,body.broken]
 return {"near":mesh_stamp(near.mesh,p),"far":mesh_stamp(far.mesh,p),"root":hash_data(root_data),"doors":hash_data(doors),"collision":hash_data(shapes),"body":hash_data(body_data),"placement":hash_data(n.transform),"node_count":n.find_children("*","",true,false).size(),"near_aabb":hash_data(near.custom_aabb),"far_aabb":hash_data(far.custom_aabb),"lod":hash_data([near.visibility_range_begin,near.visibility_range_end,far.visibility_range_begin,far.visibility_range_end,near.cast_shadow,far.cast_shadow]),"door_count":doors.size(),"shape_count":shapes.size()}
func same_stamp(a:Dictionary,b:Dictionary)->bool:
 if a.size()!=b.size():return false
 for k in a:
  if not b.has(k):return false
  if k in ["door_count","shape_count","node_count"]:
   if int(a[k])!=int(b[k]):return false
  elif a[k]!=b[k]:return false
 return true

func run()->void:
 MAKER=load("res://scripts/buildings/building_maker.gd")
 BAKE=load("res://scripts/buildings/assembly_bake.gd")
 FINE=load("res://scripts/visual/how_fine.gd")
 HARBOUR=load("res://scripts/world/harbour_place.gd")
 FAR=load("res://scripts/world/harbour_house_far_bake.gd")
 if not check(not OS.get_environment("XDG_DATA_HOME").is_empty(),"isolated native profile"):quit(1);return
 FINE.lite=true
 load("res://scripts/mats.gd").set_handheld_materials(true)
 var reference:bool="--qa-harbour-far-reference" in OS.get_cmdline_user_args()
 if "--qa-harbour-far-disabled" in OS.get_cmdline_user_args():
  check(not FAR.for_house("Freight").is_valid(),"ordinary source never incurs author validation/asset load")
  print("HARBOUR FAR QA ",good,"/",good+bad);quit(1 if bad else 0);return
 if "--qa-harbour-prefingerprint" in OS.get_cmdline_user_args():
  var preflight:=Time.get_ticks_usec()
  check(BAKE.source_context()==FAR.SOURCE_SHA,"exact source input fingerprint prevalidated (source QA only)")
  check(not BAKE._registry_context(load("res://scripts/buildings/pieces.gd")).is_empty(),"exact original source piece registry initialized")
  print("HARBOUR_SOURCE_PREFLIGHT_MS ",float(Time.get_ticks_usec()-preflight)/1000.0)
 var actual=HARBOUR.new()
 var start:=Time.get_ticks_usec()
 actual._houses() # exact production house loop and placement
 var elapsed:=float(Time.get_ticks_usec()-start)/1000.0
 var records:Dictionary={}
 for house in HARBOUR.HOUSES:
  var n:Node3D=actual.made[house[0]]
  records[house[0]]=stamp(n)
  print("HARBOUR HOUSE ",house[0]," fingerprint=",JSON.stringify(records[house[0]]))
 if reference:
  var f:=FileAccess.open("user://harbour_far_reference.json",FileAccess.WRITE)
  f.store_string(JSON.stringify(records));f.close()
  check(FAR.stats().hits==0,"reference used live ordinary near and far assembly")
 else:
  var f:=FileAccess.open("user://harbour_far_reference.json",FileAccess.READ)
  if not check(f!=null,"separate fresh native reference exists"):quit(1);return
  var previous=JSON.parse_string(f.get_as_text());f.close()
  for house in HARBOUR.HOUSES:
   check(previous.has(house[0]) and same_stamp(records[house[0]],previous[house[0]]),"exact original live near/body/doors/far mesh/LOD/placement "+house[0])
  check(FAR.stats().hits==7 and FAR.stats().misses==0,"actual ordinary mobile house loop reused all seven author far assemblies")
 print("HARBOUR_HOUSE_TOTAL_MS ",elapsed," stats=",FAR.stats()," building_source_stats=",BAKE.stats())
 if not reference:
  # Attach the actual finished house loop and survey five different
  # original body support shapes, not the cached far visual.
  root.add_child(actual)
  for i in 3:await physics_frame
  var support:=0
  for house in HARBOUR.HOUSES:
   var node:Node3D=actual.made[house[0]]
   var body:StaticBody3D=node.get_node_or_null("Body")
   if not is_instance_valid(body):continue
   check(PhysicsServer3D.body_get_shape_count(body.get_rid())==int(records[house[0]].shape_count),"actual registered original body shapes "+house[0])
   var space:=body.get_world_3d().direct_space_state
   for child in body.get_children():
    if not child is CollisionShape3D or child.disabled or not child.shape is BoxShape3D:continue
    var box:BoxShape3D=child.shape
    var up:Vector3=child.global_transform.basis.y.normalized()
    if box.size.x<1.3 or box.size.z<1.3 or box.size.y>1.0 or up.y<0.95:continue
    var at:Vector3=child.global_transform*Vector3(0.0,box.size.y*0.5,0.0)
    var q:=PhysicsRayQueryParameters3D.create(at+up*.35,at-up*.25,body.collision_layer)
    var hit:=space.intersect_ray(q)
    if hit.get("collider")!=body:continue
    support+=1;print("HARBOUR_SUPPORT ",house[0]," ",hit.position)
    break
  check(support>=5,"five distinct original house bodies supply real registered support rays")
  # Source-only negative checks. A changed order, quality or missing
  # authored source uses the ordinary live far path, not a proxy.
  var ordinary_order:Dictionary=HARBOUR.house_order(HARBOUR.HOUSES[0])
  ordinary_order["seed"]=int(ordinary_order.seed)+100
  var plan:Dictionary=MAKER.roll(ordinary_order)
  var near=MAKER._put_together(plan,false)
  check(FAR.lookup(plan,near.chosen,HARBOUR.HOUSES[0][0]).is_empty(),"changed actual building plan refused")
  FINE.lite=false
  check(not FAR.for_house("Freight").is_valid(),"other graphics profile uses original provider")
  FINE.lite=true
  # Refuse an actual damaged derived vista in this disposable source
  # fixture. The user-visible authored source masters are not touched.
  var absolute:=ProjectSettings.globalize_path(FAR.PATH)
  var backup:=absolute+".qa_saved"
  if FileAccess.file_exists(backup) or DirAccess.rename_absolute(absolute,backup)!=OK:quit(2);return
  var damaged:=FileAccess.open(FAR.PATH,FileAccess.WRITE)
  if damaged==null:DirAccess.rename_absolute(backup,absolute);quit(2);return
  damaged.store_string("damaged authored far QA fixture");damaged.close()
  FAR._rows={};FAR._checked=false
  MAKER._kept.clear()
  var fallback=HARBOUR.new();fallback._houses()
  DirAccess.remove_absolute(absolute)
  if DirAccess.rename_absolute(backup,absolute)!=OK:quit(2);return
  for house in HARBOUR.HOUSES:
   check(same_stamp(stamp(fallback.made[house[0]]),records[house[0]]),"damaged author asset exact original procedural fallback "+house[0])
  check(FileAccess.get_sha256(FAR.PATH)==FAR.PACK_SHA,"original derived author asset restored")
  fallback.free()
 actual.free()
 print("HARBOUR FAR QA ",good,"/",good+bad)
 quit(1 if bad else 0)
