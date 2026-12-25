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
func real_plans()->Array:
 var out:=[]
 for h in [L.HOUSES[0],L.HOUSES[1],L.HOUSES[12]]:
  var o:Dictionary=h[3].duplicate(true);o["place"]=L.PLACE
  if h[4]<2.0:o["pieces"]={"path":"none"}.merged(o.get("pieces",{}),true)
  var p:=MAKER.roll(o);var span:=J._span(MAKER.plot(p),h[1],deg_to_rad(h[2]),LL.ground_y);var y:float=h[4]+0.10
  if y-span.x>0.1:o["legs"]=maxf(p.legs,p.base+y-span.x+0.3)
  out.append([h[0],o,Transform3D(Basis(Vector3.UP,deg_to_rad(h[2])),Vector3(h[1].x,y,h[1].y))])
 return out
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
 var rows:=real_plans();var ref_:Dictionary={}
 if BAKE.writing():
  for r in rows:
   var p:=MAKER.roll(r[1]);var key:=var_to_str(p);var n:=MAKER.make(r[1]);n.name=r[0];n.transform=r[2];root.add_child(n)
   var built:Dictionary=MAKER._kept.get(key,{})
   print("AUTHORED ",r[0]," walk_in ",n.get_meta("order").walk_in," levels ",n.get_meta("levels")," sockets ",n.get_meta("sockets").keys())
   check(STREAM.write_proxy(r[1],n.get_meta("order"),built),"write separate original far proxy "+r[0])
   await physics_frame;await physics_frame
   var rays:=ray_samples(n);ref_[r[0]]={"stamp":stamp(n),"ray_count":rays.size(),"rays":hash_data(rays),"far":mesh_stamp(built.far,n.get_meta("order")),"near_vertices":built.near.get_surface_count(),"shape_count":built.solids.size()+built.ramps.size()+built.hulls.size()}
   print("AUTHORED RAYS ",r[0]," ",rays)
   n.free()
  var f:=FileAccess.open("user://building_stream_reference.json",FileAccess.WRITE);f.store_string(JSON.stringify(ref_));f.close()
 else:
  var f:=FileAccess.open("user://building_stream_reference.json",FileAccess.READ)
  if not check(f!=null,"writer reference available"):quit(1);return
  ref_=JSON.parse_string(f.get_as_text());f.close()
  var owners:=[]
  for r in rows:
   var n:=STREAM.create(r[1],true);n.name=r[0];n.transform=r[2];root.add_child(n);owners.append(n)
   if not check(n.has_method("resident"),"valid far-only authored proxy "+r[0]):quit(1);return
   check(n.get_child_count()==1 and n.has_node("Far") and not n.has_node("Near") and not n.has_node("Body") and not n.resident(),"no near mesh/body/doors instantiated "+r[0])
   check(mesh_stamp(n.get_node("Far").mesh,n.get_meta("order"))==ref_[r[0]].far,"exact original far skyline mesh "+r[0])
  check(BAKE.stats().hits==0 and MAKER._kept.is_empty(),"no full pack read or procedural near geometry before admission")
  var a=owners[0];var b=owners[1];var upper=owners[2]
  var door:Vector3=a.to_global(a.get_meta("sockets").door)
  var above:=door+Vector3.UP*100.0
  check(not a.requires_point(above) and a.gate_segment(1,above,above+Vector3.RIGHT,true),"same XZ high unrelated elevation does not load lower owner")
  check(not a.request_point(1,door,false) and a.state()==STREAM.State.PROXY,"unverified remote denied")
  check(not a.request_portal(1,"door",door+Vector3.UP*50.0,true) and a.state()==STREAM.State.PROXY,"wrong-altitude named portal denied")
  check(not a.gate_segment(1,door+Vector3.RIGHT*30.,door,true),"movement sweep to cold authored door held")
  check(not a.request_portal(1,"door",door,true),"real door reservation stays pending until physics")
  check(await wait_resident(a),"lower shop actual native body registered")
  check(b.state()==STREAM.State.PROXY and upper.state()==STREAM.State.PROXY,"other seat/owner still far-only")
  check(a.gate_segment(1,door+Vector3.RIGHT*30.,door,true),"held movement permitted only after body registration")
  var levels:Array=upper.get_meta("levels");var high:Vector3=upper.to_global(levels[-1].at.origin)
  check(high.y>door.y+3.0,"actual higher town terrace/interior elevation differs")
  check(not upper.request_point(2,high,true),"seat two upper floor cold admission pending")
  check(await wait_resident(upper),"upper floor whole intact owner native ready")
  check(b.state()==STREAM.State.PROXY and a.resident(),"independent lower/upper seats; unrelated NoodleHouse still unloaded")
  var bdoor:Vector3=b.to_global(b.get_meta("sockets").door)
  check(not b.request_portal(2,"door",bdoor,true),"second lower shop portal pending")
  check(await wait_resident(b),"second lower shop native ready")
  for n in owners:
   var expected:Dictionary=ref_[n.name];var actual:=stamp(n)
   check(same_stamp(actual,expected.stamp),"whole building exact authored arrays/UVs/materials/door/body/placement "+str(n.name))
   var rays:=ray_samples(n);check(rays.size()>0 and rays.size()==int(expected.ray_count) and hash_data(rays)==expected.rays,"actual authored ground-interior and upper floor native ray parity "+str(n.name))
   check(rays.any(func(q):return q[0]==0) and rays.any(func(q):return q[0]>0),"both real interior ground and upper floor physical surfaces "+str(n.name))
   check(n.admissions()==1 and not n.fallback_used(),"one full load only "+str(n.name))
  var live=a.get_node("Body");live._own();var mat:Material=live._mat
  var hinge:Node3D
  for child in a.get_children():
   if child.get_script()==load("res://scripts/buildings/swing_door.gd"):hinge=child;break
  if check(hinge!=null,"original dynamic door exists"):
   hinge.hit(hinge.to_global(Vector3(hinge.size.x,1,0)),hinge.global_basis.z,4.0)
   check(absf(hinge.speed)>.01,"actual original door swings")
  check(a.request_point(2,door,true) and a.get_node("Body")==live and live._mat==mat and a.admissions()==1,"live damage and owner state retained across seats")
  check(BAKE.stats().hits==3,"only 3 selected full packs read")
  var full_path:=BAKE.path_for(STREAM._key_for(rows[1][1]))+".sha256"
  var side_full:=FileAccess.open(full_path,FileAccess.WRITE);side_full.store_string("corrupt");side_full.close()
  var miss:=STREAM.create(rows[1][1],true);miss.transform=rows[1][2];miss.position+=Vector3(100.0,0.0,0.0);root.add_child(miss)
  check(miss.has_method("resident") and not miss.has_node("Near"),"valid far proxy remains cheap with missing full checksum")
  var miss_door:Vector3=miss.to_global(miss.get_meta("sockets").door)
  check(not miss.request_portal(1,"door",miss_door,true) and await wait_resident(miss) and miss.fallback_used(),"corrupt full pack fails closed to original procedural native body")
  miss.free()
  var corrupt_path:=STREAM._proxy_path(STREAM._key_for(rows[0][1]))+".sha256"
  var side:=FileAccess.open(corrupt_path,FileAccess.WRITE);side.store_string("corrupt");side.close()
  var fallback:=STREAM.create(rows[0][1],true);check(not fallback.has_method("resident") and fallback.has_node("Near") and fallback.has_node("Body"),"invalid far proxy falls back to original whole building")
  fallback.free()
 print("BUILDING_STREAM_QA ",good,"/",good+bad);quit(int(bad>0))
