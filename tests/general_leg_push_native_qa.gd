extends SceneTree
const P="res://assets/models/folk/snow_enemies/general_pom_kai/"
var pass_n:=0;var fail_n:=0
func check(ok:bool,msg:String):
 if ok:pass_n+=1
 else:fail_n+=1
 print(("PASS " if ok else "FAIL ")+msg)
func _initialize():call_deferred("run")
func knee(sk:Skeleton3D,side:String)->float:
 var p=sk.get_bone_global_pose(sk.find_bone("thigh."+side)).origin
 var q=sk.get_bone_global_pose(sk.find_bone("shin."+side)).origin
 var r=sk.get_bone_global_pose(sk.find_bone("foot."+side)).origin
 return rad_to_deg((q-p).angle_to(r-q))
func sole(mi:MeshInstance3D,sk:Skeleton3D,points:Array)->float:
 var a=mi.mesh.surface_get_arrays(0);var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var j:PackedInt32Array=a[Mesh.ARRAY_BONES];var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS];var stride=w.size()/v.size();var miny:=INF
 var spans:Array[Transform3D]=[]
 for i in mi.skin.get_bind_count():
  var b=mi.skin.get_bind_bone(i)
  if b<0:b=sk.find_bone(mi.skin.get_bind_name(i))
  spans.append(sk.get_bone_global_pose(b)*mi.skin.get_bind_pose(i))
 # Actual source sole markers from previous owner model. Nearest positions cached by source coordinate.
 var grid={}
 for i in v.size():
  var k=Vector3i(roundi(v[i].x*10000),roundi(v[i].y*10000),roundi(v[i].z*10000))
  if not grid.has(k):grid[k]=i
 for foot in points:
  for p in foot:
   var k=Vector3i(roundi(p[0]*10000),roundi(p[1]*10000),roundi(p[2]*10000))
   if not grid.has(k):continue
   var i:int=grid[k];var q:=Vector3.ZERO
   for j0 in stride:
    if w[i*stride+j0]>.000001:q+=(spans[j[i*stride+j0]]*v[i])*w[i*stride+j0]
   miny=minf(miny,q.y)
 return miny
func run():
 var node=(load(P+"general_pom_kai.gltf") as PackedScene).instantiate();root.add_child(node)
 var sk=node.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D;var ap=node.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer;var mi=node.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
 var fx=JSON.parse_string(FileAccess.get_file_as_string(P+"general_pom_kai_motion_contact.json"))
 check(sk.get_bone_count()==67 and absf(ap.get_animation("attack").length-1.0)<.0001,"source anatomy and strike clip duration preserved")
 ap.play("attack");ap.pause()
 var data={}
 for t in [0.,.30,.43,.53,.67,.74,.8,1.]:
  ap.seek(t,true);sk.force_update_all_bone_transforms()
  data[t]=[knee(sk,"L"),knee(sk,"R"),sole(mi,sk,fx.paw_points)]
  print("time ",t," actual knees/sole ",data[t])
 check(data[.30][0]>24 and data[.30][1]>24,"actual both knees load before launch")
 check(data[.43][0]<6 and data[.43][1]<12,"actual knees extend during push")
 check(data[.53][2]>.22 and data[.30][2]<.02,"actual sole contacts before launch and lifts during leap")
 check(data[.74][2]<.035,"strike returns support close to floor at original damage timing")
 check(data[.8][0]>16 and data[.8][1]>16,"actual landing compression")
 check(data[1.][2]<.02 and absf(data[1.][0]-data[0.][0])<.1,"actual grounded recovery to original source knee pose")
 print("GENERAL_LEG_PUSH_NATIVE ",pass_n,"/",pass_n+fail_n);quit(1 if fail_n else 0)
