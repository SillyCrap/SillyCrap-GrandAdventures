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
 var town:=Node3D.new();town.name="ActualLanternTownScope";root.add_child(town)
 var made:=L.build(town,LL.ground_y,{"runtime_admission":BAKE.reading()})
 var rows:=[];var skyline:Dictionary={}
 for h in L.HOUSES+[L.PAGODA,L.WEST_GATE]:
  var n:Node3D=made[h[0]]
  rows.append([str(n.name),n.transform,n.get_meta("order"),n.get_meta("ties"),n.get_meta("levels"),n.get_meta("sockets"),n.get_meta("size")])
  if h[0] in L.STREAM_HOUSES:skyline[h[0]]=mesh_stamp(n.get_node("Far").mesh,n.get_meta("order"))
 var decorations:=[]
 for n in made.Yards.get_children():
  if n.has_meta("triangles") and n.has_node("Near") and n.has_node("Far"):
   decorations.append([n.transform,n.get_meta("triangles"),n.get_meta("sockets"),n.get_node("Near").mesh.get_surface_count()])
 var contract:={"metadata":hash_data(rows),"decor":hash_data(decorations),"skyline":skyline,"buildings":rows.size(),"yard_instances":decorations.size()}
 print("ACTUAL_TOWN_CONTRACT ",contract)
 if BAKE.writing():
  check(town.get_tree().get_nodes_in_group("building_stream_owner").is_empty(),"writer stock town remains entirely resident")
  check(DirAccess.get_files_at(STREAM.PROXY_ROOT).size()==6,"audited actual caller authored exactly 3 separate proxies")
  var f:=FileAccess.open("user://actual_town_stream_reference.json",FileAccess.WRITE);f.store_string(JSON.stringify(contract));f.close()
 else:
  var f:=FileAccess.open("user://actual_town_stream_reference.json",FileAccess.READ)
  if not check(f!=null,"actual original town contract available"):quit(1);return
  var reference:Dictionary=JSON.parse_string(f.get_as_text());f.close()
  check(contract.metadata==reference.metadata and contract.decor==reference.decor and contract.skyline==reference.skyline and contract.buildings==int(reference.buildings) and contract.yard_instances==int(reference.yard_instances),"all exact original actual town roof ties/metadata/placed geometry/yard decoration contract")
  var owners:=get_nodes_in_group("building_stream_owner")
  check(owners.size()==3,"only three reviewed source owners opt in")
  for n in owners:check(n.name in L.STREAM_HOUSES and n.has_node("Far") and not n.has_node("Near") and not n.has_node("Body"),"actual production caller true far-only "+str(n.name))
  for h in L.HOUSES+[L.PAGODA,L.WEST_GATE]:
   if not h[0] in L.STREAM_HOUSES:check(made[h[0]].has_node("Near") and not made[h[0]].is_in_group("building_stream_owner"),"untested actual owner remains stock "+h[0])
  load("res://scripts/world_budget.gd").tidy(town,false)
  for n in owners:check(n.get_node("Far").mesh!=null and not n.has_node("Near"),"real WorldBudget retains owner-specific skyline "+str(n.name))
  var a=made.LanternInn;var b=made.HillTeahouse;var c=made.NoodleHouse
  var door:Vector3=a.to_global(a.get_meta("sockets").door);var upper:Vector3=b.to_global(b.get_meta("levels")[-1].at.origin)
  var low_box:=AABB(door-Vector3(0.5,0.2,0.5),Vector3(1.0,1.7,1.0));var high_box:=AABB(upper-Vector3(0.5,0.2,0.5),Vector3(1.0,1.7,1.0))
  check(a.gate_swept_bounds(1,AABB(low_box.position+Vector3.UP*50,low_box.size),true),"actual host sweep separated by elevation not blocked")
  check(not a.gate_swept_bounds(0,low_box,true),"seat zero cannot bypass without actual NPC")
  check(not a.gate_swept_bounds(1,low_box,true) and not b.gate_swept_bounds(2,high_box,true),"actual two-seat physical swept bounds queue separate owners")
  check(await wait_resident(a) and await wait_resident(b),"two actual source callers independently register exact native bodies")
  check(c.state()==STREAM.State.PROXY and not c.has_node("Body"),"third unrelated owner still cold")
  check(a.gate_swept_bounds(1,low_box,true) and b.gate_swept_bounds(2,high_box,true),"same actor swept bounds open only after native physics")
  check(ray_samples(a).size()>0 and ray_samples(b).size()>0,"native authored actual floors remain in full region")
 print("ACTUAL_TOWN_STREAM_QA ",good,"/",good+bad);quit(int(bad>0))
