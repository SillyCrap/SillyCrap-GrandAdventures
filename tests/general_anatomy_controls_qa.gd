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

func run()->void:
 var node=(load(ROOT+"general_pom_kai.gltf") as PackedScene).instantiate();root.add_child(node)
 var sk=node.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
 var mi=node.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
 var ap=node.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
 ap.stop();sk.reset_bone_poses();sk.force_update_all_bone_transforms()
 var a=mi.mesh.surface_get_arrays(0);var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS];var j:PackedInt32Array=a[Mesh.ARRAY_BONES];var inds:PackedInt32Array=a[Mesh.ARRAY_INDEX];var stride=w.size()/v.size()
 check(sk.get_bone_count()==67 and stride==8 and inds.size()/3==179809,"67 actual source controls, 8 normalized influences, unchanged triangle count")
 var neutral=all_vertices(v,w,j,get_mats(sk,mi.skin),stride);var err=0.0
 for i in v.size():err=maxf(err,neutral[i].distance_to(v[i]))
 check(err<.00025,"native neutral geometry remains exact source silhouette "+str(err))
 var controls=JSON.parse_string(FileAccess.get_file_as_string(ROOT+"general_anatomy_control_audit.json")) as Dictionary
 var show="render" in OS.get_cmdline_user_args()
 if show:
  var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#303c49");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color.WHITE;env.environment.ambient_light_energy=.60;root.add_child(env)
  var light:=DirectionalLight3D.new();light.rotation_degrees=Vector3(-35,-30,0);light.light_energy=.95;root.add_child(light)
  var camera=Camera3D.new();root.add_child(camera);camera.position=Vector3(2.2,1.45,4.1);camera.look_at(Vector3(0,.94,0));camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=2.55;camera.current=true
 var max_peak=0.0
 for label in controls:
  var b=sk.find_bone(label);check(b>=0,label+" exact native bone")
  if b<0:continue
  var descendant_bind:Dictionary={}
  for bind in mi.skin.get_bind_count():
   var k=mi.skin.get_bind_bone(bind)
   if k<0:k=sk.find_bone(mi.skin.get_bind_name(bind))
   while k>=0:
    if k==b:descendant_bind[bind]=true;break
    k=sk.get_bone_parent(k)
  var active:=PackedByteArray();active.resize(v.size());var active_indices:=PackedInt32Array()
  for i in v.size():
   for z in stride:
    if w[i*stride+z]>.000001 and descendant_bind.has(j[i*stride+z]):active[i]=1;active_indices.append(i);break
  var edges:=PackedInt32Array();var needed:=PackedByteArray();needed.resize(v.size())
  for i in range(0,inds.size(),3):
   for z in 3:
    var x=inds[i+z];var y=inds[i+(z+1)%3]
    if not active[x] and not active[y]:continue
    if neutral[x].distance_to(neutral[y])<.002:continue
    edges.append(x);edges.append(y);needed[x]=1;needed[y]=1
  var work:=PackedInt32Array()
  for i in v.size():
   if needed[i]:work.append(i)
  var local_axis=Vector3.ZERO;local_axis[int(controls[label].bend_axis)]=1
  var q0=sk.get_bone_pose_rotation(b);var peak=0.0;var severe=0;var delta=0.0
  for sign_ in [-1,1]:
   sk.set_bone_pose_rotation(b,q0*Quaternion(local_axis,deg_to_rad(float(controls[label].bend_degrees)*sign_)))
   sk.force_update_all_bone_transforms();var spans=get_mats(sk,mi.skin)
   var pos:=neutral.duplicate()
   for i in work:pos[i]=one_vertex(i,v,w,j,spans,stride)
   for i in active_indices:delta=maxf(delta,pos[i].distance_to(neutral[i]))
   for i in range(0,edges.size(),2):
    var x=edges[i];var y=edges[i+1];var ratio=pos[x].distance_to(pos[y])/neutral[x].distance_to(neutral[y]);peak=maxf(peak,ratio)
    if ratio>1.6:severe+=1
  sk.set_bone_pose_rotation(b,q0);sk.force_update_all_bone_transforms()
  max_peak=maxf(max_peak,peak)
  check(active_indices.size()>20 and delta>.001 and severe==0,label+" genuine source deformation, "+str(active_indices.size())+" points, "+str(delta)+"m, peak "+str(peak)+" severe "+str(severe))
 print("NEW_ANATOMY_NATIVE_QA PASS=",passed," FAIL=",failed," max_peak=",max_peak)
 quit(1 if failed else 0)
