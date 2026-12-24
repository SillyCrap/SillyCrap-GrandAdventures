extends SceneTree
const ROOT="res://assets/models/folk/snow_enemies/pom_eye/"
var passed:=0
var failed:=0
var _morph_shapes:Array=[]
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
func actual_morph_vertices(mi:MeshInstance3D,v:PackedVector3Array)->PackedVector3Array:
 var out:=v
 if _morph_shapes.is_empty():_morph_shapes=mi.mesh.surface_get_blend_shape_arrays(0)
 var copied:=false
 for j in mi.mesh.get_blend_shape_count():
  var w:=mi.get_blend_shape_value(j)
  if absf(w)<.000001:continue
  if not copied:out=v.duplicate();copied=true
  var q:PackedVector3Array=_morph_shapes[j][Mesh.ARRAY_VERTEX]
  # Native imported normalized shapes contain full base positions; relative
  # shapes contain actual deltas. Respect the imported resource mode.
  var relative:bool=mi.mesh.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_RELATIVE
  for k in out.size():out[k]+=(q[k] if relative else q[k]-v[k])*w
 return out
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
 var model=load(ROOT+"pom_eye.gltf") as PackedScene
 check(model!=null,"authentic production model imported")
 var node=model.instantiate();root.add_child(node)
 var mi=node.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
 var sk=node.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
 var ap=node.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
 var a=mi.mesh.surface_get_arrays(0)
 var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS];var j:PackedInt32Array=a[Mesh.ARRAY_BONES];var inds:PackedInt32Array=a[Mesh.ARRAY_INDEX];var stride=w.size()/v.size()
 check(sk.get_bone_count()==23 and sk.find_bone("hock.L")>=0 and sk.find_bone("hock.R")>=0 and sk.find_bone("toe.L")>=0 and sk.find_bone("toe.R")>=0 and inds.size()/3==179657 and stride==8,"intact source geometry, 19 original + paired fitted toes and hocks, native eight weights")
 var mat=mi.mesh.surface_get_material(0) as StandardMaterial3D
 check(mat.albedo_texture.get_width()==2048 and mat.albedo_texture.resource_path.ends_with("pom_eye_owner_base_color.png"),"untouched original 2K texture")
 var fix=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"pom_eye_motion_contact.json")) as Dictionary
 var grid:Dictionary={}
 for i in v.size():
  var k=grid_key(v[i]);if not grid.has(k):grid[k]=[]
  grid[k].append(i)
 var contacts:Array[PackedInt32Array]=[]
 var found=0;var wanted=0
 for foot in fix.paw_points:
  var index:=PackedInt32Array()
  for point in foot:
   wanted+=1
   var i=find_point(Vector3(point[0],point[1],point[2]),grid,v)
   if i>=0:index.append(i);found+=1
  contacts.append(index)
 check(found==wanted,"actual source paw contact vertices mapped "+str(found)+"/"+str(wanted))
 if found!=wanted:quit(1);return
 var fur_contacts:=PackedInt32Array()
 for point in fix.terminal_body_contact_points:
  var i=find_point(Vector3(point[0],point[1],point[2]),grid,v)
  if i>=0:fur_contacts.append(i)
 check(fur_contacts.size()==fix.terminal_body_contact_points.size(),"all actual terminal body fur contact points mapped")
 # Real imported bone weights identify actual claw/head/ear mesh vertices.
 var emerge_groups:Dictionary={}
 var group_names=["claw.L","claw.R","head","ear.L","ear.R"]
 for nm in group_names:emerge_groups[nm]=PackedInt32Array()
 var bind_names:Array[String]=[]
 for bind in mi.skin.get_bind_count():
  var bone=mi.skin.get_bind_bone(bind)
  if bone<0:bone=sk.find_bone(mi.skin.get_bind_name(bind))
  bind_names.append(sk.get_bone_name(bone) if bone>=0 else "")
 for i in v.size():
  var best=0
  for k in range(1,stride):
   if w[i*stride+k]>w[i*stride+best]:best=k
  var nm=bind_names[j[i*stride+best]]
  if emerge_groups.has(nm):emerge_groups[nm].append(i)
 var show="render" in OS.get_cmdline_user_args()
 var movie="movie" in OS.get_cmdline_user_args()
 var movie_index=0
 if show:
  var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#293744");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color.WHITE;env.environment.ambient_light_energy=.65;root.add_child(env)
  var light:=DirectionalLight3D.new();light.rotation_degrees=Vector3(-38,-40,0);light.light_energy=.95;root.add_child(light)
  var floor_node:=MeshInstance3D.new();var floor_mesh:=PlaneMesh.new();floor_mesh.size=Vector2(4,4);floor_node.mesh=floor_mesh;floor_node.position.y=-.003
  var fm:=StandardMaterial3D.new();fm.albedo_color=Color("#8c9499");fm.roughness=.9;floor_node.material_override=fm;root.add_child(floor_node)
  var camera=Camera3D.new();root.add_child(camera);camera.position=Vector3(2.3,1.1,3.8);camera.look_at(Vector3(0,.65,0));camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=2.1;camera.current=true
 var durations={"idle":1.6,"walk":1.0,"run":2.0/3,"attack":1.0,"hit":.6,"defeated":.8,"emerge":1.35}
 for clip in durations:
  check(ap.has_animation(clip) and absf(ap.get_animation(clip).length-durations[clip])<.002,clip+" existing timing retained")
  var length=ap.get_animation(clip).length;var count=roundi(length*30)+1
  var min_floor=100.0;var max_floor_gap=0.0;var max_lift=0.0;var peak=0.0;var severe=0;var before:Array[Quaternion]=[];var max_joint=0.0;var seam=0.0;var hit_floor:=100.0;var start_floor:=100.0;var end_floor:=100.0;var buried_top:=100.0;var claw_only:=0;var peak_claw:=0.0;var head_burst:=false
  for frame in count:
   var t=float(frame)/(count-1)
   ap.play(clip);ap.seek(length*t,true);ap.pause();sk.force_update_all_bone_transforms()
   if frame==0:
    for b in sk.get_bone_count():before.append(sk.get_bone_pose_rotation(b))
   for b in sk.get_bone_count():
    var change=before[b].angle_to(sk.get_bone_pose_rotation(b));max_joint=maxf(max_joint,change)
    if frame==count-1:seam=maxf(seam,change)
   var spans=get_mats(sk,mi.skin)
   var posed_v:=actual_morph_vertices(mi,v) if mi.mesh.get_blend_shape_count()>0 else v
   var lows=[100.0,100.0]
   for f in 2:
    for i in contacts[f]:lows[f]=minf(lows[f],one_vertex(i,posed_v,w,j,spans,stride).y)
   if clip=="attack":
    var skinned=all_vertices(posed_v,w,j,spans,stride);var low:=100.0
    for point in skinned:low=minf(low,point.y)
    min_floor=minf(min_floor,low);max_floor_gap=maxf(max_floor_gap,low)
    if frame==0:start_floor=low
    if frame==count-1:end_floor=low
    if frame==roundi((count-1)*.48):hit_floor=low
   elif clip=="emerge":
    var top:Dictionary={}
    for nm in group_names:
     var highest:=-100.0
     for i in emerge_groups[nm]:highest=maxf(highest,one_vertex(i,posed_v,w,j,spans,stride).y)
     top[nm]=highest
    var head_top=maxf(top.head,maxf(top["ear.L"],top["ear.R"]))
    var paw_top=maxf(top["claw.L"],top["claw.R"])
    if t<.43 and paw_top>.015 and head_top<-.015:claw_only+=1
    if t<.43:peak_claw=maxf(peak_claw,paw_top)
    if t>.52 and t<.82 and head_top>.70:head_burst=true
    if frame==0 or frame==count-1:
     var posed=all_vertices(posed_v,w,j,spans,stride)
     var low:=100.;var high:=-100.
     for point in posed:low=minf(low,point.y);high=maxf(high,point.y)
     if frame==0:buried_top=high
     else:end_floor=low
   elif clip!="defeated":
    min_floor=minf(min_floor,minf(lows[0],lows[1]));max_floor_gap=maxf(max_floor_gap,absf(minf(lows[0],lows[1])));max_lift=maxf(max_lift,maxf(lows[0],lows[1]))
   else:
    var skinned=all_vertices(posed_v,w,j,spans,stride)
    var low:=100.0
    for point in skinned:low=minf(low,point.y)
    min_floor=minf(min_floor,low);max_floor_gap=maxf(max_floor_gap,absf(low))
    if frame==count-1:
     var fur_near=0
     var fur_low:=100.0
     for i in fur_contacts:
      var height=skinned[i].y-low;fur_low=minf(fur_low,height)
      if height<.028:fur_near+=1
     check(fur_near>250 and fur_low<.003,"terminal side roll rests on actual body fur, grounded surface points "+str(fur_near)+" gap "+str(fur_low))
   if frame%3==0 or frame==count-1:
    var pos=all_vertices(posed_v,w,j,spans,stride);var ed=audit_edges(pos,v,inds);peak=maxf(peak,ed.peak);severe+=ed.severe
   if show and (movie or frame in [0,roundi((count-1)*.29),roundi((count-1)*.48),roundi((count-1)*.78),count-1]):
    await process_frame;await process_frame;await RenderingServer.frame_post_draw
    var img=root.get_texture().get_image()
    if movie:
     img.save_png("res://motion_frames/frame_%04d.png"%movie_index)
     movie_index+=1
    if frame in [0,roundi((count-1)*.29),roundi((count-1)*.48),roundi((count-1)*.78),count-1]:
     img.save_png("res://pom_eye_"+clip+"_"+str(frame)+".png")
  print("ROLE ",clip," floor_min=",min_floor," support_gap=",max_floor_gap," lift=",max_lift," native_peak=",peak," severe=",severe," joint_motion=",max_joint," seam=",seam)
  check(max_joint>.02 and severe==0,clip+" actual native articulation no severe edge stretch")
  if clip=="attack":
   check(min_floor>-.012 and max_floor_gap>.015 and max_floor_gap<.080 and absf(start_floor)<.008 and absf(hit_floor)<.018 and absf(end_floor)<.008,"actual source foot tuck and floor contact; ballistic hop belongs to production capsule "+str([max_floor_gap,start_floor,hit_floor,end_floor]))
  elif clip=="emerge":
   check(buried_top<-.075 and claw_only>=3 and peak_claw>.07 and head_burst and absf(end_floor)<.01,"actual native claws exposed before head, burst and planted ending "+str([buried_top,claw_only,peak_claw,head_burst,end_floor]))
  else:check(min_floor>-.012 and max_floor_gap<.013,clip+" actual support surface grounded with no excessive penetration")
  if clip in ["idle","walk","run"]:check(seam<.003,clip+" exact relative loop seam")
  if clip in ["walk","run"]:check(max_lift>.015,clip+" alternate physical airborne foot")
  if clip=="defeated":check(seam>.1,"defeat holds non-neutral collapse")
 print("POM_EYE_MOTION_QA PASS=",passed," FAIL=",failed)
 quit(1 if failed else 0)
