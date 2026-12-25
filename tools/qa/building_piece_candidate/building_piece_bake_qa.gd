extends SceneTree
## Actual authored piece variants, no full-world launch.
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
func actual_pieces()->Array:
 var a:=[]
 var yard=load("res://scripts/world/lantern_yard.gd")
 for i in [0,2,4,9,12,17]:
  var t:Array=yard.THINGS[i];a.append(["Lantern_%d"%i,t[0] if t[1]!="pull_cart" else "street",t[1],t[4] if t.size()>4 else Vector3(1.4,1.4,1.2),{"style":"shop","seed":i%6+1,"place":yard.PLACE,"trade":"general"},60.0,t[2],t[3]])
 var farm=load("res://scripts/world/farm_place.gd")
 for i in [0,1,3,6,8,9,10]:
  var t:Array=farm.THINGS[i];a.append(["Farm_%d"%i,t[0],t[1],t[2],{"style":"house","seed":5,"place":farm.PLACE},50.0,t[3],t[4]])
 a.append(["Scarecrow","backyard","scarecrow",Vector3(1.2,2.0,0.6),{"style":"house","seed":6,"place":farm.PLACE},60.0,farm.SCARECROWS[0],-1.1])
 var fields=load("res://scripts/world/farm_fields.gd")
 for i in [0,1,2,3,4,5,7]:
  a.append(["Crop_%d"%i,"crop",fields.VEG[i],Vector3(1.62,1.0,1.05),{"style":"house","seed":3+i%3,"place":{"snow":0.0,"green":0.8}},34.0,Vector2(i,0),0.0])
 var dock=load("res://scripts/world/dock_place.gd")
 for i in [1,4,13,15,16,17,18]:
  var t:Array=dock.THINGS[i];a.append(["Dock_%d"%i,t[0],t[1],t[2] if t[2]!=null else Vector3.ONE,{"seed":int(t[3].x*7.0)%9,"place":dock.PLACE},60.0,t[3],t[4]])
 for i in [0,1,2]:a.append(["DockLantern_%d"%i,"street","stone_lantern",Vector3.ONE,{"seed":i%3,"place":dock.PLACE},60.0,dock.LANTERNS[i],0.0])
 return a
func instantiate_piece(q:Array)->Node3D:
 var n:=MAKER.piece(q[1],q[2],q[3],q[4],q[5]);n.position=Vector3(q[6].x,0,q[6].y);n.rotation.y=deg_to_rad(q[7]);return n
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
func stamp(n:Node3D,p:Dictionary)->Dictionary:
 var near=n.get_node("Near") as MeshInstance3D;var far=n.get_node("Far") as MeshInstance3D
 var root_data:Array=[]
 for k in ["sockets","triangles"]:root_data.append(n.get_meta(k))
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
 var reference_mode:bool="--qa-reference" in OS.get_cmdline_user_args();var reference:Dictionary={}
 if not reference_mode:
  var f:=FileAccess.open("user://piece_reference.json",FileAccess.READ)
  if not check(f!=null,"prior procedural baseline"):quit(1);return
  reference=JSON.parse_string(f.get_as_text());f.close()
 var rows:=actual_pieces();var records:Dictionary={};var times:=0.0;var keep:Node3D;var sample:Array
 for q in rows:
  var t:=Time.get_ticks_usec();var n:=instantiate_piece(q);var elapsed:=float(Time.get_ticks_usec()-t)/1000.;times+=elapsed
  var actual:=stamp(n,MAKER.roll(q[4]));records[q[0]]=actual
  if not reference_mode:check(reference.has(q[0]) and same_stamp(actual,reference[q[0]]),"actual exact "+q[0])
  if keep==null and n.has_node("Body") and n.get_node("Body").get_child_count()>0:keep=n;sample=q
  else:n.free()
 print("PIECE_TOTAL_MS ",times," stats=",BAKE.stats()," variants=",rows.size())
 if reference_mode:
  var f:=FileAccess.open("user://piece_reference.json",FileAccess.WRITE);f.store_string(JSON.stringify(records));f.close()
 elif BAKE.writing():check(BAKE.stats().writes==rows.size(),"all actual variants written")
 elif BAKE.reading():check(BAKE.stats().hits==rows.size() and BAKE.stats().misses==0,"all fresh process variants hit without fallback")
 if reference_mode:check(BAKE.stats().hits==0 and BAKE.stats().writes==0,"default no cache I/O")
 var sibling:=instantiate_piece(sample);sibling.position=keep.position+Vector3(80,0,0);root.add_child(keep);root.add_child(sibling)
 await physics_frame;await physics_frame
 var a=keep.get_node("Body");var b=sibling.get_node("Body")
 check(a!=b and a.near.mesh==b.near.mesh and a.broken==0 and b.broken==0,"independent fresh native bodies")
 a._own();check(a._mat!=null and b._mat==null,"no live material damage shared")
 var c:CollisionShape3D=a.get_child(0);var at:=c.global_position;var hit:=keep.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*10,at-Vector3.UP*10,1));check(not hit.is_empty() and hit.collider==a,"actual collision body ray")
 if not reference_mode:
  var before:=BAKE.stats();var custom:=MAKER.own("qa arbitrary closure",sample[4],func(_s,_r,_l,_p):pass)
  custom.free();check(BAKE.stats()==before,"arbitrary own bypasses persistence")
  var key:=BAKE.piece_key(MAKER.roll(sample[4]),sample[1],sample[2],sample[3],{},PIECES,FINE.lite,FINE.plain_materials())
  check(not key.is_empty() and key!=BAKE.piece_key(MAKER.roll(sample[4]),sample[1],sample[2],sample[3]*1.01,{},PIECES,FINE.lite,FINE.plain_materials()) and key!=BAKE.piece_key(MAKER.roll(sample[4]),sample[1],sample[2],sample[3],{"lit":0.25},PIECES,FINE.lite,FINE.plain_materials()),"dimensions/effective look distinguish piece keys")
 print("PIECE_QA ",good,"/",good+bad);quit(int(bad>0))
