extends SceneTree
const ROOT="res://assets/models/folk/snow_enemies/general_pom_kai/"
var passed:=0
var failed:=0
func check(ok:bool,label:String)->void:
 if ok:passed+=1
 else:failed+=1
 print(("PASS " if ok else "FAIL ")+label)
func _initialize()->void:call_deferred("run")
func get_mats(sk:Skeleton3D,skin:Skin)->Array[Transform3D]:
 var spans:Array[Transform3D]=[]
 for i in skin.get_bind_count():
  var b=skin.get_bind_bone(i)
  if b<0:b=sk.find_bone(skin.get_bind_name(i))
  spans.append(sk.get_bone_global_pose(b)*skin.get_bind_pose(i))
 return spans
func one_vertex(i:int,v:PackedVector3Array,w:PackedFloat32Array,j:PackedInt32Array,spans:Array[Transform3D],stride:int)->Vector3:
 var p:=Vector3.ZERO
 for k in stride:
  var weight=w[i*stride+k]
  if weight>0.0000001:p+=((spans[j[i*stride+k]]*v[i])*weight)
 return p
func all_vertices(v:PackedVector3Array,w:PackedFloat32Array,j:PackedInt32Array,spans:Array[Transform3D],stride:int)->PackedVector3Array:
 var out:=PackedVector3Array();out.resize(v.size())
 for i in v.size():out[i]=one_vertex(i,v,w,j,spans,stride)
 return out
func grid_key(p:Vector3)->Vector3i:return Vector3i(round(p.x*10000),round(p.y*10000),round(p.z*10000))
func find_point(p:Vector3,grid:Dictionary,v:PackedVector3Array)->int:
 var key=grid_key(p)
 var best=-1;var dist=1.0
 for x in range(-1,2):
  for y in range(-1,2):
   for z in range(-1,2):
    var k=key+Vector3i(x,y,z)
    if grid.has(k):
     for i in grid[k]:
      var d=v[i].distance_squared_to(p)
      if d<dist:best=i;dist=d
 return best if dist<0.0000000025 else -1
func audit_edges(pos:PackedVector3Array,rest:PackedVector3Array,inds:PackedInt32Array)->Dictionary:
 var valid=0;var severe=0;var peak=0.0
 for i in range(0,inds.size(),3):
  for k in 3:
   var a=inds[i+k];var b=inds[i+(k+1)%3];var length=rest[a].distance_to(rest[b])
   if length<.002:continue
   var ratio=pos[a].distance_to(pos[b])/length
   valid+=1;peak=maxf(peak,ratio)
   if ratio>1.6:severe+=1
 return {"peak":peak,"severe":severe,"edges":valid}

func run()->void:
 var node=load(ROOT+"general_pom_kai.gltf").instantiate();root.add_child(node)
 var mi=node.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D;var sk=node.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D;var ap=node.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
 var a=mi.mesh.surface_get_arrays(0);var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS];var j:PackedInt32Array=a[Mesh.ARRAY_BONES];var inds:PackedInt32Array=a[Mesh.ARRAY_INDEX];var stride=w.size()/v.size()
 check(sk.get_bone_count()==67 and stride==8 and inds.size()/3==179809,"same actual 67-control owner source geometry")
 check(absf(ap.get_animation("emerge").length-1.5)<.002,"exact 1.50s embedded source emergence")
 var fix=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"general_pom_kai_motion_contact.json")) as Dictionary
 var grid:Dictionary={}
 for i in v.size():
  var k=grid_key(v[i]);if not grid.has(k):grid[k]=[]
  grid[k].append(i)
 var groups:Array[PackedInt32Array]=[]
 var total=0;var found=0
 for key in ["claw_lead_points","helmet_lead_points","blade_lead_points","other_lead_points","free_claw_points","staff_endpoints"]:
  var group:=PackedInt32Array()
  for point in fix[key]:
   total+=1;var i=find_point(Vector3(point[0],point[1],point[2]),grid,v)
   if i>=0:group.append(i);found+=1
  groups.append(group)
 check(found==total,"all physical source claw/helmet/pole/other surface extrema map to native skin "+str(found)+"/"+str(total))
 if found!=total:quit(1);return
 var lead=0;var lead_all=0;var hand_center_above=0;var first_claw=-1;var first_helmet=-1;var first_blade=-1;var first_other=-1
 var start_high=0.0;var final_floor=0.0;var initial_root_y=0.0;var peak=0.0;var severe=0;var staff_error=0.0;var claw_zmin=100.0;var claw_zmax=-100.0
 var length=ap.get_animation("emerge").length
 for frame in range(46):
  ap.play("emerge");ap.seek(length*frame/45.0,true);ap.pause();sk.force_update_all_bone_transforms()
  var spans=get_mats(sk,mi.skin)
  if frame==0:initial_root_y=sk.get_bone_global_pose(sk.find_bone("root")).origin.y
  var highs:Array[float]=[]
  for f in 4:
   var high=-100.0
   for i in groups[f]:high=maxf(high,one_vertex(i,v,w,j,spans,stride).y)
   highs.append(high)
  var center=Vector3.ZERO
  for i in groups[4]:center+=one_vertex(i,v,w,j,spans,stride)
  center/=groups[4].size()
  var p0=one_vertex(groups[5][0],v,w,j,spans,stride);var p1=one_vertex(groups[5][1],v,w,j,spans,stride)
  staff_error=maxf(staff_error,absf(p0.distance_to(p1)-fix.staff_length))
  if highs[0]>.02 and first_claw<0:first_claw=frame
  if highs[1]>.02 and first_helmet<0:first_helmet=frame
  if highs[2]>.02 and first_blade<0:first_blade=frame
  if highs[3]>.02 and first_other<0:first_other=frame
  if highs[0]>.02 and maxf(highs[1],highs[2])<-.015:
   lead+=1;claw_zmin=minf(claw_zmin,center.z);claw_zmax=maxf(claw_zmax,center.z)
   if highs[3]<-.015:
    lead_all+=1
    if center.y>.015:hand_center_above+=1
  if frame%3==0 or frame==45:
   var pos=all_vertices(v,w,j,spans,stride);var ed=audit_edges(pos,v,inds);peak=maxf(peak,ed.peak);severe+=ed.severe
   if frame==0:
    start_high=-100.0
    for p in pos:start_high=maxf(start_high,p.y)
   if frame==45:
    final_floor=100.0
    for p in pos:final_floor=minf(final_floor,p.y)
  print("CLAW_LEAD ",frame," claw ",highs[0]," helmet ",highs[1]," blade ",highs[2]," other ",highs[3]," center ",center)
 check(initial_root_y<-.35 and start_high<-.035,"actual source root starts fully buried "+str([initial_root_y,start_high]))
 check(first_claw>=0 and first_helmet>first_claw and first_blade>first_claw and first_other>first_claw,"actual first visible source surface is free claw before helmet, blade and other body "+str([first_claw,first_helmet,first_blade,first_other]))
 check(lead>=5 and lead_all>=3,"actual visible claw-only lead duration "+str(lead_all)+" frames, helmet/blade lead "+str(lead))
 check(hand_center_above>=3,"actual pink hand center above snow during claw-only lead "+str(hand_center_above)+" frames")
 check(claw_zmax-claw_zmin>.025,"actual planted snow scrape/pull displacement "+str(claw_zmax-claw_zmin))
 check(absf(final_floor)<.004,"actual completed uncurl ends grounded "+str(final_floor))
 check(staff_error<.002,"actual held shaft remains rigid throughout "+str(staff_error))
 check(severe==0,"native source skin strain safe through buried root and uncurl "+str(peak)+" severe "+str(severe))
 print("GENERAL_CLAWS_FIRST_NATIVE_QA PASS=",passed," FAIL=",failed," lead=",lead," lead_all=",lead_all)
 quit(1 if failed else 0)
