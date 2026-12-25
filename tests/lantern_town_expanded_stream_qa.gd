extends SceneTree
## Actual authored multi-level building physical stream scope.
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
const STREAM=preload("res://scripts/world/building_stream_owner.gd")
func ray_samples(n:Node3D)->Array:
 var samples:=[];var body=n.get_node("Body")
 var inside:Vector3=n.to_global(n.get_meta("sockets").inside)
 var ground_hit:=n.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(inside+Vector3.UP*1.0,inside-Vector3.UP*1.0,1))
 if not ground_hit.is_empty() and ground_hit.collider==body:samples.append([0,inside,ground_hit.position])
 for l:Dictionary in n.get_meta("levels"):
  var tr:Transform3D=l.at;var half:Vector2=l.half
  for q in [Vector2.ZERO,half*0.25,half*-0.25,Vector2(half.x*0.3,-half.y*0.3)]:
   var point:=n.to_global(tr*Vector3(q.x,0,q.y));var hit:=n.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(point+Vector3.UP*0.7,point-Vector3.UP*0.7,1))
   if not hit.is_empty() and hit.collider==body:samples.append([int(l.floor),point,hit.position])
 return samples
func wait_resident(n)->bool:
 for i in 10:
  await physics_frame;await process_frame
  if n.resident():return true
 return false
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
 check(not OS.get_environment("XDG_DATA_HOME").is_empty(),"disposable data home")
 var town:=Node3D.new();town.name="ExpandedActualLanternTownScope";root.add_child(town)
 var made:=L.build(town,LL.ground_y,{"runtime_admission":BAKE.reading(),"expanded_admission":BAKE.reading()})
 var rows:=[];var contract:Dictionary={};var expected_eligible:=[]
 for h in L.HOUSES+[L.PAGODA,L.WEST_GATE]:
  var n:Node3D=made[h[0]];var p:Dictionary=n.get_meta("order")
  rows.append([str(n.name),n.transform,p,n.get_meta("ties"),n.get_meta("levels"),n.get_meta("sockets"),n.get_meta("size")])
  if h[0] in L.STREAM_HOUSES+L.STREAM_HOUSES_EXTRA and p.walk_in and p.trade!="honey":expected_eligible.append(h[0])
 var decor:=[];for n in made.Yards.get_children():
  if n.has_meta("triangles") and n.has_node("Near") and n.has_node("Far"):decor.append([n.transform,n.get_meta("triangles"),n.get_meta("sockets"),n.get_node("Near").mesh.get_surface_count()])
 contract={"placed":hash_data(rows),"decor":hash_data(decor),"eligible":expected_eligible,"roots":rows.size(),"yards":decor.size(),"owners":{}}
 await physics_frame;await physics_frame
 if BAKE.writing():
  check(get_nodes_in_group("building_stream_owner").is_empty(),"writer remains ordinary full construction")
  check(DirAccess.get_files_at(STREAM.PROXY_ROOT).size()==expected_eligible.size()*2,"every eligible actual owner authored separate far-only pack + sidecar")
  for name_ in expected_eligible:
   var n:Node3D=made[name_];var rays:=ray_samples(n)
   contract.owners[name_] = {"stamp":stamp(n),"rays":hash_data(rays),"count":rays.size(),"far":mesh_stamp(n.get_node("Far").mesh,n.get_meta("order"))}
   print("EXPANDED_OWNER ",name_," rays=",rays.size())
  var f:=FileAccess.open("user://expanded_lantern_reference.json",FileAccess.WRITE);f.store_string(JSON.stringify(contract));f.close()
 else:
  var f:=FileAccess.open("user://expanded_lantern_reference.json",FileAccess.READ)
  if not check(f!=null,"actual original expanded town contract"):quit(1);return
  var reference:Dictionary=JSON.parse_string(f.get_as_text());f.close()
  check(contract.placed==reference.placed and contract.decor==reference.decor and expected_eligible==reference.eligible and contract.roots==int(reference.roots) and contract.yards==int(reference.yards),"all authored layout/metadata/ties/yard placements unchanged")
  var owners:=get_nodes_in_group("building_stream_owner")
  check(owners.size()==expected_eligible.size(),"all exact eligible named roots and only those start cold")
  for h in L.HOUSES+[L.PAGODA,L.WEST_GATE]:
   var n:Node3D=made[h[0]]
   if h[0] in expected_eligible:
    check(n.is_in_group("building_stream_owner") and n.has_node("Far") and not n.has_node("Near") and not n.has_node("Body"),"actual far-only "+h[0])
    check(mesh_stamp(n.get_node("Far").mesh,n.get_meta("order"))==reference.owners[h[0]].far,"original exact skyline "+h[0])
   else:check(n.has_node("Near") and not n.is_in_group("building_stream_owner"),"ineligible or pinned owner resident "+h[0])
  var before:int=int(BAKE.stats().hits);load("res://scripts/world_budget.gd").tidy(town,false)
  for i in owners.size():
   var n=owners[i];check(n.has_node("Far") and n.get_node("Far").mesh!=null,"real budget preserves proxy "+str(n.name))
   var inside:Vector3=n.to_global(n.get_meta("sockets").inside);var bounds:=AABB(inside-Vector3(0.6,0.2,0.6),Vector3(1.2,1.8,1.2))
   check(not n.gate_swept_bounds(i%5+1,bounds,true) and await wait_resident(n),"actual swept bounds wait registered full owner "+str(n.name))
   var should:Dictionary=reference.owners[n.name];var rays:=ray_samples(n)
   check(same_stamp(stamp(n),should.stamp) and hash_data(rays)==should.rays and rays.size()==int(should.count) and rays.size()>0,"exact original live geometry/material/door/collider/floor "+str(n.name))
   check(n.admissions()==1 and not n.fallback_used() and n.gate_swept_bounds(i%5+1,bounds,true),"one physical load and now-admitted actor "+str(n.name))
  check(BAKE.stats().hits-before==owners.size(),"one original full pack read per actual admitted owner")
 print("EXPANDED_LANTERN_QA eligible=",expected_eligible," ",good,"/",good+bad);quit(int(bad>0))
