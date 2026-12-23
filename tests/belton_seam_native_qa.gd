extends SceneTree
## Native direct source A/B skin and real production Pet/NPC. Tests source and isolated roles, not full world.
## Run: godot --headless --fixed-fps 60 --path . --script tests/belton_pelvis_qa.gd -- /path/to/preimage-35d4342.glb /path/to/refined.glb [source root for slug preloads]
## The exact original GLB preimage is necessary to compare deformations.
var checks:=0
var failed:=0
var keep:Array[Resource]=[]
func _initialize()->void: run.call_deferred()
func check(ok:bool,msg:String)->void:
 checks+=1
 if ok: print("BELTON_PASS ",msg)
 else: failed+=1;push_error(msg)
func ticks(n:int)->void:
 for i in n: await physics_frame
func load_raw(path:String)->Node3D:
 var gltf:=GLTFDocument.new()
 var state:=GLTFState.new()
 if gltf.append_from_file(path,state)!=OK:return null
 return gltf.generate_scene(state) as Node3D
func mesh_of(n:Node)->MeshInstance3D:
 return n.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
func sk_of(n:Node)->Skeleton3D:
 return n.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
func actor_data(n:Node)->Dictionary:
 var mesh:=mesh_of(n)
 var sk:=sk_of(n)
 var ar:=mesh.mesh.surface_get_arrays(0)
 var vert:PackedVector3Array=ar[Mesh.ARRAY_VERTEX]
 var bones:PackedInt32Array=ar[Mesh.ARRAY_BONES]
 var weights:PackedFloat32Array=ar[Mesh.ARRAY_WEIGHTS]
 var ids:PackedInt32Array=ar[Mesh.ARRAY_INDEX]
 var edges:Dictionary={}
 for i in range(0,ids.size(),3):
  for k in 3:
   var a:=ids[i+k];var b:=ids[i+(k+1)%3]
   var pair:=Vector2i(mini(a,b),maxi(a,b))
   if vert[a].distance_to(vert[b])>.008:edges[pair]=vert[a].distance_to(vert[b])
 return {"sk":sk,"mesh":mesh,"verts":vert,"bones":bones,"weights":weights,"width":bones.size()/vert.size(),"edges":edges}

func pose_verts(d:Dictionary)->PackedVector3Array:
 var sk:Skeleton3D=d.sk
 var skin:Skin=d.mesh.skin
 sk.force_update_all_bone_transforms()
 var tr:Array[Transform3D]=[]
 for i in skin.get_bind_count():
  var b:=sk.find_bone(skin.get_bind_name(i))
  if b<0:b=skin.get_bind_bone(i)
  tr.append(sk.get_bone_global_pose(b)*skin.get_bind_pose(i))
 var result:=PackedVector3Array();result.resize(d.verts.size())
 for i in result.size():
  var pp:=Vector3.ZERO
  for k in d.width:
   var wi:int=i*d.width+k;var w:float=d.weights[wi]
   if w>0:pp+=(tr[d.bones[wi]]*d.verts[i])*w
  result[i]=pp
 return result
func metric(d:Dictionary)->Vector2:
 var pv:=pose_verts(d)
 var peak:=0.;var count:=0.
 for e:Vector2i in d.edges:
  var rat:float=pv[e.x].distance_to(pv[e.y])/d.edges[e]
  peak=maxf(peak,rat)
  if rat>1.6:count+=1
 return Vector2(peak,count)
func validate(d:Dictionary)->void:
 var sk:Skeleton3D=d.sk
 sk.reset_bone_poses()
 var pv:=pose_verts(d)
 var err:=0.;var worst:=0.
 for i in pv.size():
  err=maxf(err,pv[i].distance_to(d.verts[i]))
  var sum:=0.
  for k in d.width:sum+=d.weights[i*d.width+k]
  worst=maxf(worst,absf(sum-1.))
 check(sk.get_bone_count()==26 and d.mesh.skin.get_bind_count()==26,"26 original native bind references")
 check(d.width==8,"eight-weight source imported")
 check(err<.00012 and worst<.001,"normalized native rest bind error %.7f weights %.8f"%[err,worst])
func raw_pose_checks(a:Dictionary,b:Dictionary)->void:
 for key in ["spine","chest","thigh.L","thigh.R","jiggle"]:
  var maxima:=Vector2.ZERO
  var total:=Vector2.ZERO;var regressions:=0
  for axis in [Vector3.RIGHT,Vector3.UP,Vector3.BACK]:
   for degrees in [-25.,25.]:
    for local in [false,true]:
     var results:Array[Vector2]=[]
     for d:Dictionary in [a,b]:
      var sk:Skeleton3D=d.sk
      sk.reset_bone_poses();sk.force_update_all_bone_transforms()
      var k:=sk.find_bone(key)
      var direction:Vector3=axis if local else (sk.get_bone_global_rest(k).basis.inverse()*axis).normalized()
      sk.set_bone_pose_rotation(k,(sk.get_bone_rest(k).basis.get_rotation_quaternion()*Quaternion(direction,deg_to_rad(degrees))).normalized())
      results.append(metric(d))
     maxima.x=maxf(maxima.x,results[0].x);maxima.y=maxf(maxima.y,results[1].x)
     total.x+=results[0].y;total.y+=results[1].y
     if results[1].x>results[0].x+.025 or results[1].y>results[0].y:regressions+=1
  print("BELTON_PROBE ",key," maxima ",maxima," total severe ",total)
  check(regressions==0,key+" 12 signed world/local rotations no regression")
  check(total.y<=total.x,key+" severe edge count nonincreasing")

func jiggle_translation_checks(a:Dictionary,b:Dictionary)->void:
 # Existing spring caps offset at .035m. Probe the real skinned response,
 # including ±.022m drive range rather than just isolated rotations.
 var counts:=Vector2.ZERO;var peak:=Vector2.ZERO;var regressions:=0
 for axis in [Vector3.RIGHT,Vector3.UP,Vector3.BACK]:
  for amount in [-.035,-.022,.022,.035]:
   var values:Array[Vector2]=[]
   for d:Dictionary in [a,b]:
    var sk:Skeleton3D=d.sk
    sk.reset_bone_poses()
    var k:=sk.find_bone("jiggle")
    var parent:=sk.get_bone_parent(k)
    var local:Vector3=sk.get_bone_global_rest(parent).basis.inverse()*axis*amount
    sk.set_bone_pose_position(k,sk.get_bone_rest(k).origin+local)
    values.append(metric(d))
   counts+=Vector2(values[0].y,values[1].y)
   peak.x=maxf(peak.x,values[0].x);peak.y=maxf(peak.y,values[1].x)
   if values[1].y>values[0].y or values[1].x>values[0].x+.025:regressions+=1
 print("BELTON_JIGGLE_TRANSLATION counts ",counts," peak ",peak)
 check(regressions==0 and counts.y<=counts.x,"original spring offset envelope: no regressions and smoother pelvis detail")
func clip_checks(a:Node,b:Node,da:Dictionary,db:Dictionary)->void:
 for clip in ["idle","walk","run","special","act","air","crouch","fidget"]:
  var worst:=Vector2.ZERO
  var count:=Vector2.ZERO
  for i in 13:
   for d:Dictionary in [da,db]:
    var actor:Node=a if d==da else b
    var anim:=actor.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
    d.sk.reset_bone_poses();anim.stop();anim.play(clip,0.0)
    anim.seek(anim.get_animation(clip).length*.999*float(i)/12,true);anim.advance(0.)
    var m:=metric(d)
    if d==da:worst.x=maxf(worst.x,m.x);count.x+=m.y
    else:worst.y=maxf(worst.y,m.x);count.y+=m.y
  print("BELTON_CLIP ",clip," maxima ",worst," total severe ",count)
  check(worst.y<=worst.x+.025 and count.y<=count.x,clip+" authored full pose no increased severe stress")
func run()->void:
 var args:=OS.get_cmdline_user_args()
 if args.size()<2:quit(2);return
 var a:=load_raw(args[0]);var b:=load_raw(args[1])
 check(a!=null and b!=null,"fresh direct original and candidate")
 if a==null or b==null:quit(1);return
 root.add_child(a);root.add_child(b)
 var da:=actor_data(a);var db:=actor_data(b)
 validate(da);validate(db)
 check(da.verts==db.verts and da.edges==db.edges,"identical native positions and indices")
 var ar=da.mesh.mesh.surface_get_arrays(0);var br=db.mesh.mesh.surface_get_arrays(0)
 check(ar[Mesh.ARRAY_NORMAL]==br[Mesh.ARRAY_NORMAL] and ar[Mesh.ARRAY_TEX_UV]==br[Mesh.ARRAY_TEX_UV],"original normals/UV unchanged")
 var p0:AnimationPlayer=a.find_children("*","AnimationPlayer",true,false)[0]
 var p1:AnimationPlayer=b.find_children("*","AnimationPlayer",true,false)[0]
 check(p0.get_animation_list()==p1.get_animation_list() and p1.get_animation_list().size()==8,"all eight original authored clips")
 for n in p0.get_animation_list():
  var aa=p0.get_animation(n);var bb=p1.get_animation(n)
  var same=aa.length==bb.length and aa.get_track_count()==bb.get_track_count()
  for i in aa.get_track_count():
   same=same and aa.track_get_path(i)==bb.track_get_path(i) and aa.track_get_key_count(i)==bb.track_get_key_count(i)
   for j in aa.track_get_key_count(i):same=same and aa.track_get_key_value(i,j)==bb.track_get_key_value(i,j)
  check(same,"exact original native clip "+n)
 raw_pose_checks(da,db);jiggle_translation_checks(da,db);clip_checks(a,b,da,db)
 a.queue_free();b.queue_free();await process_frame
 print("BELTON SEAM RAW FINISH ",checks-failed,"/",checks," failures=",failed)
 quit(int(failed>0))
