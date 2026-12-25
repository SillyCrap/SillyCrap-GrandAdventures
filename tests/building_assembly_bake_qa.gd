extends SceneTree
## Native actual authored 7-building bake pilot; not a world-level speed claim.
const MAKER=preload("res://scripts/buildings/building_maker.gd")
const BAKE=preload("res://scripts/buildings/assembly_bake.gd")
const PIECES=preload("res://scripts/buildings/pieces.gd")
const FINE=preload("res://scripts/visual/how_fine.gd")
const L=preload("res://scripts/world/lantern_town.gd")
const J=preload("res://scripts/world/jade_town.gd")
const B=preload("res://scripts/world/bog_town.gd")
const LL=preload("res://scripts/world/lantern_land.gd")
const JL=preload("res://scripts/world/jade_land.gd")
const BL=preload("res://scripts/world/bog_land.gd")
var good:=0
var bad:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String)->bool:
 good+=int(ok);bad+=int(not ok);print(("PASS " if ok else "FAIL ")+label);return ok
func real_plans()->Array:
 var plans:=[]
 # Actual selected founder homes and tall pagoda, exact authored terrain-based legs/plan calculation, no full scene build.
 for h in [L.HOUSES[0],L.HOUSES[1],L.PAGODA]:
  var o:Dictionary=h[3].duplicate(true);o["place"]=L.PLACE
  if h[4]<2.0:o["pieces"]={"path":"none"}.merged(o.get("pieces",{}),true)
  var p:=MAKER.roll(o);var span:=J._span(MAKER.plot(p),h[1],deg_to_rad(h[2]),LL.ground_y);var y:float=h[4]+.10
  if y-span.x>.1:o["legs"]=maxf(p.legs,p.base+y-span.x+.3)
  plans.append([h[0],o,Transform3D(Basis(Vector3.UP,deg_to_rad(h[2])),Vector3(h[1].x,y,h[1].y))])
 for h in [J.HOUSES[0],J.HOUSES[1]]:
  var o:Dictionary=h[3].duplicate(true);o["place"]=J.PLACE
  if h[1].x<-99.0:o["pieces"]={"path":"none"}.merged(o.get("pieces",{}),true)
  var p:=MAKER.roll(o);var span:=J._span(MAKER.plot(p),h[1],deg_to_rad(h[2]),JL.ground_y);var y:=lerpf(span.x,span.y,.7)
  if y-span.x>.1:o["legs"]=maxf(p.legs,p.base+y-span.x+.3)
  plans.append([h[0],o,Transform3D(Basis(Vector3.UP,deg_to_rad(h[2])),Vector3(h[1].x,y,h[1].y))])
 for h in [B.HOUSES[0],B.HOUSES[1]]:
  var o:Dictionary=h[3].duplicate(true);o["place"]=B.PLACE
  var p:=MAKER.roll(o);var span:=B._span(MAKER.plot(p),h[1],deg_to_rad(h[2]),BL.ground_y);var y:=lerpf(span.x,span.y,.75)
  o["legs"]=maxf(p.legs,p.base+y-span.x+.3)
  plans.append([h[0],o,Transform3D(Basis(Vector3.UP,deg_to_rad(h[2])),Vector3(h[1].x,y,h[1].y))])
 return plans
func hash_data(v:Variant)->String:
 var ctx:=HashingContext.new();ctx.start(HashingContext.HASH_SHA256);ctx.update(var_to_bytes(v));return ctx.finish().hex_encode()
func material_key(mat:Material,plan:Dictionary)->String:
 var canonical:=MAKER._bake_materials(plan)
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
 return {"near":mesh_stamp(near.mesh,p),"far":mesh_stamp(far.mesh,p),"root":hash_data(root_data),"doors":hash_data(doors),"collision":hash_data(shapes),"body":hash_data(body_data),"placement":hash_data(n.transform),"door_count":doors.size(),"shape_count":shapes.size()}
func same_stamp(a:Dictionary,b:Dictionary)->bool:
 if a.size()!=b.size():return false
 for k in a:
  if not b.has(k):return false
  if k in ["door_count","shape_count"]:
   if int(a[k])!=int(b[k]):return false
  elif a[k]!=b[k]:return false
 return true
func run():
 if not check(not OS.get_environment("XDG_DATA_HOME").is_empty(),"disposable data home"):quit(1);return
 var reference_mode:bool="--qa-reference" in OS.get_cmdline_user_args()
 var reference:Dictionary={}
 if not reference_mode:
  var f:=FileAccess.open("user://building_assembly_reference.json",FileAccess.READ)
  if not check(f!=null,"fresh process has actual prior procedural reference"):quit(1);return
  var data=JSON.parse_string(f.get_as_text());f.close()
  if data is Dictionary:reference=data
 var plans:=real_plans();var records:Dictionary={};var times:=0.0;var keep:Node3D
 for r in plans:
  var t:=Time.get_ticks_usec();var n:=MAKER.make(r[1]);var elapsed:=float(Time.get_ticks_usec()-t)/1000.0;times+=elapsed
  n.transform=r[2];var actual:=stamp(n);records[r[0]]=actual
  print("ASSEMBLY ",r[0]," ms=",elapsed," fingerprint=",JSON.stringify(actual))
  if not reference_mode:check(reference.has(r[0]) and same_stamp(actual,reference.get(r[0])),"exact actual "+str(r[0])+" mesh arrays/UVs/materials/doors/body/collision/placement")
  if keep==null:keep=n
  else:n.free()
 print("ASSEMBLY_TOTAL_MS ",times," stats=",BAKE.stats())
 if reference_mode:
  var out:=FileAccess.open("user://building_assembly_reference.json",FileAccess.WRITE);out.store_string(JSON.stringify(records));out.close()
 if BAKE.writing():check(BAKE.stats().writes==plans.size(),"seven exact eligible authored packs written")
 elif BAKE.reading():check(BAKE.stats().hits==plans.size() and BAKE.stats().misses==0,"seven fresh-process disk hits with no fallback construction")
 else:check(BAKE.stats().hits==0 and BAKE.stats().writes==0,"normal default launch incurs no bake access")
 # Real runtime nodes and state remain independently instantiated.
 var sibling:=MAKER.make(plans[0][1]);sibling.position=keep.position+Vector3(45,0,0);root.add_child(keep);root.add_child(sibling)
 await physics_frame;await physics_frame
 var a=keep.get_node("Body");var b=sibling.get_node("Body")
 check(a!=b and a.near.mesh==b.near.mesh and a.broken==0 and b.broken==0,"fresh independent bodies share only original immutable mesh")
 a._own()
 check(a._mat!=null and b._mat==null and a.near.get_surface_override_material(0)!=b.near.get_surface_override_material(0),"damage material/state does not bleed across houses")
 var da:Node3D;var db:Node3D
 for child in keep.get_children():
  if child.get_script()==load("res://scripts/buildings/swing_door.gd"):da=child;break
 for child in sibling.get_children():
  if child.get_script()==load("res://scripts/buildings/swing_door.gd"):db=child;break
 if check(is_instance_valid(da) and is_instance_valid(db),"actual fresh swing doors intact"):
  da.hit(da.to_global(Vector3(da.size.x,1,0)),da.global_basis.z,4.0)
  check(da!=db and absf(da.speed)>.01 and db.speed==0.0,"one live door swings and the other remains untouched")
 # Check solver really sees the original physical colliders.
 var col:=a.get_child(0) as CollisionShape3D
 var at:=col.global_position
 var hit:=keep.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*30,at-Vector3.UP*30,1))
 check(not hit.is_empty() and hit.collider==a,"actual native ray hits independent authored body")
 keep.free();sibling.free()
 if BAKE.reading():
  var p:=MAKER.roll(plans[0][1]);var key:=BAKE.key(p,PIECES,FINE.lite,FINE.plain_materials());var edited:=p.duplicate(true);edited.legs+=.137
  check(key!=BAKE.key(edited,PIECES,FINE.lite,FINE.plain_materials()),"terrain-dependent foundation change cannot use stale pack")
  check(key!=BAKE.key(p,PIECES,not FINE.lite,FINE.plain_materials()),"independent quality profile key")
  edited=p.duplicate(true);edited.finishes={"wood":Color.RED}
  check(BAKE.key(edited,PIECES,FINE.lite,FINE.plain_materials()).is_empty(),"custom finishes deliberately fall back")
  var path:=BAKE.path_for(key)+".sha256";var original:=FileAccess.get_file_as_string(path);var f:=FileAccess.open(path,FileAccess.WRITE);f.store_string("corrupt");f.close()
  MAKER._kept.erase(var_to_str(p));var repaired:=MAKER.make(plans[0][1]);repaired.transform=plans[0][2]
  check(BAKE.stats().misses==1 and same_stamp(stamp(repaired),reference[plans[0][0]]),"corrupt pack refused, original procedural output recovered exactly")
  repaired.free();f=FileAccess.open(path,FileAccess.WRITE);f.store_string(original);f.close()
  PIECES.register("yard","qa_untrusted_dynamic_callback",func(_s,_size,_r,_look):pass,{"weight":0.0})
  check(BAKE.key(p,PIECES,FINE.lite,FINE.plain_materials()).is_empty(),"unknown runtime registration invalidates baked context")
 print("BUILDING ASSEMBLY BAKE QA ",good,"/",good+bad)
 quit(int(bad>0))
