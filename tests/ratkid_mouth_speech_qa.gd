extends SceneTree
const LOW=[Vector3(-0.033497,0.559751,0.206187),Vector3(-0.00376,0.570394,0.238945),Vector3(0.020538,0.570567,0.244219),Vector3(0.033976,0.57765,0.239171),Vector3(0.051626,0.57807,0.223165),Vector3(0.069499,0.569351,0.214052)]
const UPPER=[Vector3(-0.053225,0.64795,0.241681),Vector3(-0.049354,0.631289,0.268805),Vector3(-0.039882,0.605726,0.238343),Vector3(-0.024875,0.604186,0.290772),Vector3(0.001126,0.629617,0.310756),Vector3(0.0043,0.602647,0.296072),Vector3(0.004628,0.600651,0.275548),Vector3(0.014852,0.628689,0.277399),Vector3(0.019101,0.650576,0.288614),Vector3(0.028644,0.606,0.302862),Vector3(0.03057,0.651422,0.301404),Vector3(0.036154,0.644905,0.284794),Vector3(0.040694,0.641425,0.261467),Vector3(0.04931,0.630032,0.291083),Vector3(0.057412,0.622171,0.240086),Vector3(0.05744,0.592405,0.249809),Vector3(0.057659,0.649293,0.266106),Vector3(0.06219,0.64855,0.241652),Vector3(0.065822,0.641696,0.296822),Vector3(0.066225,0.651707,0.261652),Vector3(0.070779,0.627631,0.275087)]
var good=0
var bad=0
var samples=[[],[]]
var actual_pose_records=[{},{}]
var actors=[]
var rigs=[]
var bodies=[]
var faces=[]
var arrays=[]
var indices=[]
var rest=[]
func _initialize():run.call_deferred()
func check(ok:bool,msg:String):
 if ok:good+=1;print("PASS ",msg)
 else:bad+=1;push_error(msg)
func import_source(path:String):
 var d=GLTFDocument.new();var s=GLTFState.new()
 if d.append_from_file(path,s)!=OK:return null
 return d.generate_scene(s)
func matching(p:PackedVector3Array,targets:Array)->Array:
 var out=[]
 for t in targets:
  var err=INF;var idx=-1
  for k in p.size():
   var e=p[k].distance_squared_to(t)
   if e<err:err=e;idx=k
  check(err<.000001,"native exact mouth source position match "+str(t)) # source import <1mm
  out.append(idx)
 return out
func current_points(i:int)->Array:
 var sk:Skeleton3D=rigs[i]
 var m:MeshInstance3D=bodies[i]
 var a:Array=arrays[i];var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var j:PackedInt32Array=a[Mesh.ARRAY_BONES];var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
 var mats:Array[Transform3D]=[]
 for k in m.skin.get_bind_count():
  var b=sk.find_bone(m.skin.get_bind_name(k));if b<0:b=m.skin.get_bind_bone(k)
  mats.append(sk.get_bone_global_pose(b)*m.skin.get_bind_pose(k))
 var points=[]
 for group in indices[i]:
  var output=[]
  for k in group:
   var v=Vector3.ZERO
   for slot in 4:v+=(mats[j[k*4+slot]]*p[k])*w[k*4+slot]
   output.append(v)
  points.append(output)
 return points
func avg(points:Array)->Vector3:
 var ret=Vector3.ZERO
 for p in points:ret+=p
 return ret/points.size()
func capture(i:int):
 var sk:Skeleton3D=rigs[i]
 var jaw_angle=sk.get_bone_pose_rotation(sk.find_bone("jaw")).angle_to(sk.get_bone_rest(sk.find_bone("jaw")).basis.get_rotation_quaternion())
 var p=current_points(i)
 var opening=avg(p[1]).y-avg(p[0]).y-(avg(rest[i][1]).y-avg(rest[i][0]).y)
 samples[i].append([jaw_angle,opening,avg(p[0]),avg(p[1]),faces[i].mouth_amount])
 var transforms={}
 var mesh:MeshInstance3D=bodies[i]
 for b in mesh.skin.get_bind_count():
  var bone=sk.find_bone(mesh.skin.get_bind_name(b));if bone<0:bone=mesh.skin.get_bind_bone(b)
  var t=sk.get_bone_global_pose(bone)*mesh.skin.get_bind_pose(b)
  transforms[str(sk.get_bone_name(bone))]=[[t.basis.x.x,t.basis.y.x,t.basis.z.x,t.origin.x],[t.basis.x.y,t.basis.y.y,t.basis.z.y,t.origin.y],[t.basis.x.z,t.basis.y.z,t.basis.z.z,t.origin.z]]
 actual_pose_records[i]["speech-%s"%samples[i].size()]=transforms
func run():
 var args=OS.get_cmdline_user_args()
 if args.size()<2:quit(1);return
 for i in 2:
  var n=import_source(args[i])
  if n==null:quit(2);return
  root.add_child(n);actors.append(n)
  var sk=n.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
  var m=n.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
  var ap=n.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
  ap.stop();ap.active=false;sk.reset_bone_poses();sk.force_update_all_bone_transforms()
  rigs.append(sk);bodies.append(m)
  var arr=m.mesh.surface_get_arrays(0);arrays.append(arr)
  indices.append([matching(arr[Mesh.ARRAY_VERTEX],LOW),matching(arr[Mesh.ARRAY_VERTEX],UPPER)])
  rest.append(current_points(i))
  var face=load("res://scripts/face_pose.gd").on_model(n,0.0,"ratkid",null)
  faces.append(face)
  face.modification_processed.connect(capture.bind(i))
  check(face!=null and face.jaw==sk.find_bone("jaw"),"actual source FacePose uses native existing named jaw")
 var pure=[]
 for i in 2:
  var sk:Skeleton3D=rigs[i];var j=sk.find_bone("jaw")
  sk.set_bone_pose_rotation(j,sk.get_bone_rest(j).basis.get_rotation_quaternion()*Quaternion(Vector3.RIGHT,.30))
  sk.force_update_all_bone_transforms()
  var p=current_points(i)
  var low_dist=0.;var up_dist=0.
  for k in p[0].size():low_dist+=p[0][k].distance_to(rest[i][0][k])
  for k in p[1].size():up_dist+=p[1][k].distance_to(rest[i][1][k])
  pure.append([avg(p[1]).y-avg(p[0]).y-(avg(rest[i][1]).y-avg(rest[i][0]).y),low_dist/p[0].size(),up_dist/p[1].size()])
  sk.reset_bone_poses();sk.force_update_all_bone_transforms()
 print("PURE native source speech range before/after ",pure)
 check(pure[0][0]<-.01 and pure[1][0]>.003,"real native jaw opening direction corrected instead of closing")
 check(pure[1][2]<.0001 and absf(pure[1][1]-pure[0][1])<.0001,"native upper teeth fixed and prior lower jaw response retained")
 for f in faces:
  f.speaking("Ah, you cannot catch me!");f.voice_beat(1.2,true)
 for i in 90:await process_frame
 print("ACTUAL FacePose callbacks ",samples[0].size(),"/",samples[1].size())
 check(samples[0].size()>15 and samples[1].size()>15,"actual automatic native FacePose modifier samples")
 var before=-1.;var after=-1.;var ang=0.;var bpeak=0.;var apeak=0.
 for i in mini(samples[0].size(),samples[1].size()):
  var old=samples[0][i];var new=samples[1][i]
  if new[0]>ang:ang=new[0];before=old[1];after=new[1]
  bpeak=minf(bpeak,old[1]);apeak=maxf(apeak,new[1])
 print("FacePose strongest actual angle ",ang," jaw opening source ",before," candidate ",after)
 check(ang>.08,"actual source speaking modifier drives fitted jaw")
 check(after>before+.002,"actual speech produces measurably more open mouth than source")
 check(actual_pose_records[0]==actual_pose_records[1],"actual source FacePose native transforms exactly equal")
 if args.size()>2:
  var f=FileAccess.open(args[2],FileAccess.WRITE);f.store_string(JSON.stringify(actual_pose_records[0]));f.close()
 print("RATKID_FACE_ROLE ",good," passed ",bad," failed")
 quit(bad)
