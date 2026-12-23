extends SceneTree
## Actual current MineBee production model + local animation and route scope.
const PATH="res://assets/models/props/mine_bee_rigged.glb"
var checks:=0;var failures:=0
var before_path:="";var after_path:=PATH;var shots:=""
var cache:Array[PackedScene]=[]
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
 checks+=1
 if ok:print("BEE PASS ",label)
 else:failures+=1;push_error(label)
func load_raw(path:String)->PackedScene:
 var d:=GLTFDocument.new();var s:=GLTFState.new()
 if d.append_from_file(path,s)!=OK:return null
 var n:=d.generate_scene(s);if n==null:return null
 var p:=PackedScene.new();var ok:=p.pack(n)==OK;n.free()
 if not ok:return null
 cache.append(p);p.take_over_path(PATH);return p
func actor(script:Script,scene:PackedScene,at:Vector3,label:String):
 scene.take_over_path(PATH)
 var b=script.new().build(at,label,0)
 b.process_mode=Node.PROCESS_MODE_DISABLED;root.add_child(b)
 return b
func skin_data(b)->Dictionary:
 var meshes:Array=b.model.find_children("*","MeshInstance3D",true,false)
 var m:MeshInstance3D=meshes[0]
 var points:=PackedVector3Array()
 var keys:Array=[]
 var js:=PackedInt32Array()
 var ws:=PackedFloat32Array()
 var edge:Dictionary={}
 var width:=0
 for part:MeshInstance3D in meshes:
  if part.skin==null:continue
  assert(part.skin.get_bind_count()==m.skin.get_bind_count())
  for idx in part.skin.get_bind_count():
   assert(part.skin.get_bind_name(idx)==m.skin.get_bind_name(idx) and part.skin.get_bind_bone(idx)==m.skin.get_bind_bone(idx))
  for si in part.mesh.get_surface_count():
   var a:Array=part.mesh.surface_get_arrays(si)
   var local:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
   var normal:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
   var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
   var indices:PackedInt32Array=a[Mesh.ARRAY_BONES]
   var weights:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
   var offset:=points.size()
   for idx in local.size():keys.append([local[idx],normal[idx],uv[idx]])
   points.append_array(local);js.append_array(indices);ws.append_array(weights)
   if width==0:width=int(indices.size()/local.size())
   else:assert(width==int(indices.size()/local.size()))
   var ids:PackedInt32Array=a[Mesh.ARRAY_INDEX]
   for i in range(0,ids.size(),3):
    for k in 3:
     var p:=ids[i+k];var q:=ids[i+(k+1)%3]
     var key:=Vector2i(mini(p,q)+offset,maxi(p,q)+offset);var l:=local[p].distance_to(local[q])
     if l>.008:edge[key]=l
 return {"m":m,"p":points,"keys":keys,"j":js,"w":ws,"width":width,"edges":edge,"sk":b.rig}
func skin_positions(d:Dictionary)->PackedVector3Array:
 var sk:Skeleton3D=d.sk;var m:MeshInstance3D=d.m
 sk.force_update_all_bone_transforms()
 var trans:Array[Transform3D]=[]
 for i in m.skin.get_bind_count():
  var b:=sk.find_bone(m.skin.get_bind_name(i))
  if b<0:b=m.skin.get_bind_bone(i)
  trans.append(sk.get_bone_global_pose(b)*m.skin.get_bind_pose(i))
 var p:PackedVector3Array=d.p;var js:PackedInt32Array=d.j;var ws:PackedFloat32Array=d.w
 var result:=PackedVector3Array();result.resize(p.size())
 for i in p.size():
  var at:=Vector3.ZERO
  for k in d.width:
   var t:int=i*d.width+k;at+=(trans[js[t]]*p[i])*ws[t]
  result[i]=at
 return result
func metric(d:Dictionary,p:PackedVector3Array)->Vector2:
 var peak:=0.;var high:=0
 for k:Vector2i in d.edges:
  var ratio:float=p[k.x].distance_to(p[k.y])/d.edges[k]
  peak=maxf(peak,ratio);high+=int(ratio>1.6)
 return Vector2(peak,high)
func bone_weight(d:Dictionary,i:int,name_:String)->float:
 var v:=0.;var m:MeshInstance3D=d.m;var sk:Skeleton3D=d.sk
 for k in d.width:
  var at:int=i*d.width+k;var b:int=d.j[at]
  var bn:=m.skin.get_bind_name(b)
  if bn=="" and m.skin.get_bind_bone(b)>=0:bn=sk.get_bone_name(m.skin.get_bind_bone(b))
  if bn==name_:v+=d.w[at]
 return v
func run()->void:
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--baseline="):before_path=arg.trim_prefix("--baseline=")
  if arg.begins_with("--candidate="):after_path=arg.trim_prefix("--candidate=")
  if arg.begins_with("--shots="):shots=arg.trim_prefix("--shots=")
 if before_path.is_empty():push_error("Provide exact preimage");quit(1);return
 var old:=load_raw(before_path)
 if old==null:push_error("baseline parse failed");quit(1);return
 var scr:=load("res://scripts/props/mine_bee.gd") as Script
 var a=actor(scr,old,Vector3(-.61,0,0),"Prior")
 var fresh:=load_raw(after_path)
 if fresh==null:push_error("candidate parse failed");quit(1);return
 var b=actor(scr,fresh,Vector3(.61,0,0),"Refined")
 var da:=skin_data(a);var db:=skin_data(b)
 check(a.rig.get_bone_count()==30 and b.rig.get_bone_count()==30 and a.rig!=b.rig,"two actual production worker rigs and 30 controls")
 var after_index:Dictionary={}
 for i in db.keys.size():after_index[db.keys[i]]=i
 var pa:PackedVector3Array=da.p;var count:=0;var brim:=PackedInt32Array()
 var correspondence:=PackedInt32Array()
 for key in da.keys:
  correspondence.append(after_index.get(key,-1))
 check(not correspondence.has(-1) and da.j.size()==db.j.size() and da.w!=db.w,"original vertex positions/normal/UV identical across parts, candidate skin differs")
 if correspondence.has(-1):quit(1);return
 for i in pa.size():
  var prior_w:=bone_weight(da,i,"Head")
  if prior_w>.0001 and bone_weight(db,correspondence[i],"PickHand")>.9999:brim.append(i)
 check(brim.size()>=3 and brim.size()<=8,"three actual distal blade positions, originally head-contaminated: "+str(brim.size()))
 var motions_identical:=true
 var max_before:=0.;var max_after:=0.;var sum_before:=0;var sum_after:=0;var old_hat:=0.;var new_hat:=0.
 for k in 96:
  a.clock=k*.013;b.clock=a.clock;a.chip_t=.35*float(k%9)/8.;b.chip_t=a.chip_t
  a._animate_rig();b._animate_rig()
  for i in a.rig.get_bone_count():
   motions_identical=motions_identical and a.rig.get_bone_pose(i)==b.rig.get_bone_pose(i)
  var p0:=skin_positions(da);var p1:=skin_positions(db)
  var ma:=metric(da,p0);var mb:=metric(db,p1)
  max_before=maxf(max_before,ma.x);max_after=maxf(max_after,mb.x);sum_before+=int(ma.y);sum_after+=int(mb.y)
  for i in brim:
   var ha:int=a.rig.find_bone("PickHand");var hb:int=b.rig.find_bone("PickHand")
   var ag:Transform3D=a.rig.get_bone_global_pose(ha)*a.rig.get_bone_global_rest(ha).affine_inverse()
   var bg:Transform3D=b.rig.get_bone_global_pose(hb)*b.rig.get_bone_global_rest(hb).affine_inverse()
   old_hat=maxf(old_hat,p0[i].distance_to(ag*pa[i]));new_hat=maxf(new_hat,p1[correspondence[i]].distance_to(bg*pa[i]))
 print("actual flight/strike whole mesh stress high ",sum_before," -> ",sum_after," peaks ",max_before," -> ",max_after," pick-tip max drift ",old_hat," -> ",new_hat)
 check(sum_after<=sum_before and max_after<=max_before+.015,"current 96 actual worker role pose samples no aggregate regression")
 check(old_hat>.01 and new_hat<.0001,"authentic pickaxe tip no longer sticks to face, rigid with own hand")
 check(motions_identical,"all original 30 control transforms identical at 96 real frames")
 var l:int=b.rig.find_bone("Wing_L");var r:int=b.rig.find_bone("Wing_R");var pick:int=b.rig.find_bone("PickShoulder")
 b.clock=.03;b.chip_t=.175;b._animate_rig()
 check(b.rig.get_bone_pose_rotation(l).angle_to(b.rig.get_bone_pose_rotation(r))>.15,"independent authentic wing hinges")
 check(b.rig.get_bone_pose_rotation(pick).angle_to(Quaternion.IDENTITY)>.4,"existing pickaxe swing remains")
 if not shots.is_empty() and DisplayServer.get_name()!="headless":
  root.size=Vector2i(1400,840)
  var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("263344");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_energy=.7;root.add_child(env)
  for spec in [[Vector3(-27,-32,0),1.15],[Vector3(-20,45,0),.55],[Vector3(-25,160,0),.65]]:
   var light:=DirectionalLight3D.new();light.rotation_degrees=spec[0];light.light_energy=spec[1];root.add_child(light)
  var cam:=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=1.85;root.add_child(cam)
  cam.look_at_from_position(Vector3(0,1.72,5),Vector3(0,1.72,0));cam.make_current()
  a.position=Vector3(-.63,1.65,0);b.position=Vector3(.63,1.65,0)
  for bee in [a,b]:bee.clock=.028;bee.chip_t=.175;bee._animate_rig()
  for i in 2:
   var label:=Label3D.new();label.position=Vector3(-.63+1.26*i,.93,.2);label.font_size=32;label.pixel_size=.003;label.outline_size=6;label.text="PRIOR" if i==0 else "REFINED";root.add_child(label)
  for i in 5:await process_frame
  await RenderingServer.frame_post_draw
  check(root.get_texture().get_image().save_png(shots.path_join("Mine bee - actual flight.png"))==OK,"real native model comparison")
 for bee in [a,b]:
  bee.position=Vector3(0,1.6,0);bee.goal=bee.position;bee._flight_y=1.6;bee.clock=0.;bee.next_line=10000;bee.next_fart=10000
  bee.set_work_route(PackedVector3Array([Vector3(0,1.6,0),Vector3(2,1.6,0),Vector3(2,1.6,2)]),PackedVector3Array([Vector3(0,1.6,1.8),Vector3.INF,Vector3(2,1.6,3.7)]))
 var min_y:=INF
 var route_delta:=0.
 for i in 1600:
  a._process(1./60.);b._process(1./60.);min_y=minf(min_y,b.global_position.y)
  route_delta=maxf(route_delta,a.global_position.distance_to(b.global_position))
 check(route_delta<.00001 and a.work_stops==b.work_stops and a.loops_completed==b.loops_completed,"unchanged original real 1600-frame route and work stops")
 check(b.work_stops>2 and b.loops_completed>1 and min_y>1.35,"original looping worker route and mining stops")
 var f:int=b.farts;b.fart();check(b.farts==f+1,"existing silliness retained")
 a.queue_free();b.queue_free();await process_frame
 print("MINE BEE PICK TIP ",checks-failures,"/",checks)
 quit(failures)

