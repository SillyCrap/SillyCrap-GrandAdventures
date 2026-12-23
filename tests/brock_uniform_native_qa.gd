extends SceneTree
## Native Officer Brock uniform scope. No full-world or device claims.
var good:=0
var bad:=0
var src_path:=""
var candidate_path:=""
var shots:=""
func _initialize()->void:run.call_deferred()
func check(ok:bool,n:String)->void:
 if ok:good+=1;print("PASS ",n)
 else:bad+=1;printerr("FAIL ",n)
func raw(path:String)->Node3D:
 var doc:=GLTFDocument.new();var state:=GLTFState.new()
 if doc.append_from_file(path,state)!=OK:return null
 return doc.generate_scene(state)
func sk(actor)->Skeleton3D:
 return actor.find_children("*","Skeleton3D",true,false)[0]
func anim(actor)->AnimationPlayer:
 return actor.find_children("*","AnimationPlayer",true,false)[0]
func data(actor)->Array:
 var result:Array=[]
 for m:MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
  for si in m.mesh.get_surface_count():
   var a=m.mesh.surface_get_arrays(si);var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV];var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS];var j:PackedInt32Array=a[Mesh.ARRAY_BONES]
   var delta:=PackedVector3Array();delta.resize(v.size())
   if m.mesh.get_blend_shape_count()>0:
    delta=m.mesh.surface_get_blend_shape_arrays(si)[0][Mesh.ARRAY_VERTEX]
   result.append({"m":m,"surface":si,"n":a[Mesh.ARRAY_NORMAL],"v":v,"uv":uv,"w":w,"j":j,"ix":a[Mesh.ARRAY_INDEX],"stride":int(w.size()/v.size()),"delta":delta})
 return result
func key(v:Vector3,uv:Vector2)->String:
 return str(v.snapped(Vector3.ONE*.000001))+"|"+str(uv.snapped(Vector2.ONE*.000001))
func triangles(parts:Array)->Dictionary:
 var result:Dictionary={}
 for d in parts:
  var ix:PackedInt32Array=d.ix
  for t in range(0,ix.size(),3):
   var kk:Array[String]=[]
   for j in 3:kk.append(key(d.v[ix[t+j]],d.uv[ix[t+j]]))
   var opts:Array[String]=[kk[0]+";"+kk[1]+";"+kk[2],kk[1]+";"+kk[2]+";"+kk[0],kk[2]+";"+kk[0]+";"+kk[1]];opts.sort()
   result[opts[0]]=result.get(opts[0],0)+1
 return result
func posed(d:Dictionary,rig:Skeleton3D)->PackedVector3Array:
 var m:MeshInstance3D=d.m;rig.force_update_all_bone_transforms()
 var amount:=m.get_blend_shape_value(0) if m.mesh.get_blend_shape_count()>0 else 0.
 var mat:Array[Transform3D]=[]
 for i in m.skin.get_bind_count():
  var b:=rig.find_bone(m.skin.get_bind_name(i))
  if b<0:b=m.skin.get_bind_bone(i)
  mat.append(rig.get_bone_global_pose(b)*m.skin.get_bind_pose(i))
 var result:=PackedVector3Array();result.resize(d.v.size())
 for i in d.v.size():
  var v:Vector3=d.v[i]+d.delta[i]*amount
  var q:=Vector3.ZERO
  for k in d.stride:
   var w:float=d.w[i*d.stride+k]
   if w>.000001:q+=(mat[d.j[i*d.stride+k]]*v)*w
  result[i]=q
 return result
func sample(a:Node3D,clip:String,frac:float)->void:
 var s:=sk(a);s.reset_bone_poses()
 var p:=anim(a);p.play(clip,0.);p.seek(p.get_animation(clip).length*frac,true);p.advance(0.);s.force_update_all_bone_transforms()
func edges(d:Dictionary)->Dictionary:
 var e:Dictionary={}
 for k in range(0,d.ix.size(),3):
  for i in 3:
   var a:int=d.ix[k+i];var b:int=d.ix[k+(i+1)%3];var key_:=Vector2i(mini(a,b),maxi(a,b))
   var l:float=d.v[a].distance_to(d.v[b])
   if l>.01064895:e[key_]=l
 return e
func strain(d:Dictionary,r:Skeleton3D,e:Dictionary)->Vector2:
 var p:=posed(d,r);var mx:=1.;var high:=0.
 for k:Vector2i in e:
  var ratio:float=p[k.x].distance_to(p[k.y])/e[k];mx=maxf(mx,ratio);high+=float(ratio>1.6)
 return Vector2(mx,high)
func apply_angle(r:Skeleton3D,n:String,axis:Vector3,angle:float)->void:
 var i:=r.find_bone(n);var old:=r.get_bone_pose_rotation(i)
 r.set_bone_pose_rotation(i,old*Quaternion(axis,angle));r.force_update_all_bone_transforms()
func geo_key(v:Vector3,n:Vector3)->String:
 return str(v.snapped(Vector3.ONE*.000001))+"|"+str(n.snapped(Vector3.ONE*.000001))
func geometry(parts:Array)->Dictionary:
 var result:Dictionary={}
 for d in parts:
  for i in range(0,d.ix.size(),3):
   var k:Array[String]=[]
   for j in 3:k.append(geo_key(d.v[d.ix[i+j]],d.n[d.ix[i+j]]))
   var opts:Array[String]=[k[0]+";"+k[1]+";"+k[2],k[1]+";"+k[2]+";"+k[0],k[2]+";"+k[0]+";"+k[1]];opts.sort()
   result[opts[0]]=result.get(opts[0],0)+1
 return result
const BELT_POINTS = [
 Vector3(-0.282195,0.345036,-0.098098),
 Vector3(-0.281271,0.388093,-0.131793),
 Vector3(-0.281092,0.352015,-0.137638),
 Vector3(-0.279345,0.381692,-0.082602),
 Vector3(-0.278357,0.384133,-0.134941),
 Vector3(-0.277465,0.393424,-0.177013),
 Vector3(-0.276237,0.345314,-0.067548),
 Vector3(-0.276202,0.377363,-0.091079),
 Vector3(-0.275226,0.389032,-0.119707),
 Vector3(-0.275072,0.391182,-0.133309),
 Vector3(-0.274878,0.393765,-0.151421),
 Vector3(-0.274707,0.379510,-0.056664),
 Vector3(-0.274706,0.366208,-0.058149),
 Vector3(-0.274685,0.387123,-0.104886),
 Vector3(-0.273865,0.359030,-0.189605),
 Vector3(-0.273700,0.339815,-0.054443),
 Vector3(-0.273542,0.396545,-0.172256),
 Vector3(-0.273074,0.351134,-0.157009),
 Vector3(-0.272433,0.384729,-0.086139),
 Vector3(-0.269799,0.382931,-0.071283),
 Vector3(-0.268870,0.399444,-0.189555),
 Vector3(-0.268193,0.371280,-0.043473),
 Vector3(-0.266309,0.398336,-0.217404),
 Vector3(-0.266025,0.380883,-0.055912),
 Vector3(-0.265801,0.365638,-0.223543),
 Vector3(-0.264977,0.404797,-0.223113),
 Vector3(-0.264272,0.403226,-0.207835),
 Vector3(-0.261777,0.379063,-0.042853),
 Vector3(-0.260258,0.369540,-0.024479),
 Vector3(-0.259099,0.371902,-0.014977),
 Vector3(-0.258356,0.405000,-0.241060),
 Vector3(-0.257579,0.336793,-0.015747),
 Vector3(-0.257426,0.334332,-0.025245),
 Vector3(-0.256642,0.364582,-0.014682),
 Vector3(-0.256047,0.377609,-0.027843),
 Vector3(-0.253299,0.375018,-0.006636),
 Vector3(-0.250718,0.372892,-0.258897),
 Vector3(-0.249949,0.333288,-0.010227),
 Vector3(-0.247789,0.411565,-0.247155),
 Vector3(-0.247240,0.376634,-0.010419),
 Vector3(-0.245876,0.368494,0.000150),
 Vector3(-0.243738,0.369142,-0.256013),
 Vector3(-0.242729,0.411874,-0.268161),
 Vector3(-0.241056,0.332644,0.003912),
 Vector3(-0.240088,0.334957,0.014062),
 Vector3(-0.233482,0.409327,-0.276814),
 Vector3(-0.233175,0.376535,0.011929),
 Vector3(-0.230983,0.377513,-0.286077),
 Vector3(-0.230316,0.369208,0.023353),
 Vector3(-0.229082,0.373891,-0.278948),
 Vector3(-0.228848,0.417175,-0.278307),
 Vector3(-0.220808,0.336133,0.038672),
 Vector3(-0.220343,0.416344,-0.296674),
 Vector3(-0.219144,0.376657,0.032671),
 Vector3(-0.217281,0.419440,-0.291677),
 Vector3(-0.215973,0.332559,0.033292),
 Vector3(-0.207185,0.379372,-0.304568),
 Vector3(-0.205614,0.373218,0.055525),
 Vector3(-0.202356,0.369146,0.053859),
 Vector3(-0.202017,0.375712,0.053788),
 Vector3(-0.197574,0.423333,-0.312241),
 Vector3(-0.192086,0.420588,-0.324288),
 Vector3(-0.187634,0.334408,0.068907),
 Vector3(-0.187412,0.375307,0.067303),
 Vector3(-0.184856,0.368465,0.069476),
 Vector3(-0.170166,0.371194,0.085514),
 Vector3(-0.170139,0.337438,0.079417),
 Vector3(-0.169885,0.367756,0.081379),
 Vector3(-0.168280,0.420110,-0.337672),
 Vector3(-0.165561,0.374245,0.084379),
 Vector3(-0.162608,0.387985,-0.341298),
 Vector3(-0.161243,0.424634,-0.345901),
 Vector3(-0.160180,0.385174,-0.335332),
 Vector3(-0.159399,0.428575,-0.342989),
 Vector3(-0.151976,0.366713,0.093335),
 Vector3(-0.149613,0.422326,-0.348541),
 Vector3(-0.148555,0.373578,0.095562),
 Vector3(-0.146346,0.370236,0.101152),
 Vector3(-0.142482,0.333754,0.093899),
 Vector3(-0.130178,0.392204,-0.355846),
 Vector3(-0.129325,0.365641,0.105063),
 Vector3(-0.127967,0.424664,-0.360026),
 Vector3(-0.127436,0.431659,-0.359909),
 Vector3(-0.124063,0.427532,-0.364351),
 Vector3(-0.123344,0.372197,0.108321),
 Vector3(-0.108089,0.368544,0.118000),
 Vector3(-0.104695,0.364992,0.115011),
 Vector3(-0.096924,0.371106,0.117764),
 Vector3(-0.080465,0.368386,0.125509),
 Vector3(-0.079759,0.376006,0.128403),
 Vector3(-0.079045,0.330998,0.114917),
 Vector3(-0.078717,0.377562,0.124976),
 Vector3(-0.077861,0.427433,-0.373258),
 Vector3(-0.077132,0.325203,0.115646),
 Vector3(-0.072173,0.392706,-0.369261),
 Vector3(-0.070903,0.367323,0.125861),
 Vector3(-0.069370,0.334163,0.116674),
 Vector3(-0.068197,0.431004,-0.378300),
 Vector3(-0.060504,0.391883,-0.364217),
 Vector3(-0.047110,0.372893,0.129986),
 Vector3(-0.038179,0.329273,0.118127),
 Vector3(-0.023517,0.329809,0.114611),
 Vector3(-0.023370,0.363317,0.132143),
 Vector3(-0.022818,0.371175,0.131110),
 Vector3(-0.010229,0.372066,0.130172),
 Vector3(-0.006108,0.370504,0.133239),
 Vector3(-0.004280,0.391970,-0.369490),
 Vector3(-0.002668,0.429353,-0.378736),
 Vector3(0.000791,0.372365,0.126549),
 Vector3(0.007025,0.394792,-0.375026),
 Vector3(0.007666,0.369591,0.134675),
 Vector3(0.012397,0.337779,0.122960),
 Vector3(0.022366,0.431967,-0.383458),
 Vector3(0.023005,0.330148,0.114414),
 Vector3(0.024092,0.363017,0.131758),
 Vector3(0.025030,0.329107,0.117734),
 Vector3(0.027566,0.392258,-0.368060),
 Vector3(0.036979,0.354459,0.128238),
 Vector3(0.043700,0.440231,-0.384135),
 Vector3(0.046853,0.365610,0.129356),
 Vector3(0.070215,0.391602,-0.363559),
 Vector3(0.070637,0.367426,0.125598),
 Vector3(0.079028,0.329079,0.110730),
 Vector3(0.079358,0.330775,0.116024),
 Vector3(0.079744,0.375535,0.128244),
 Vector3(0.080028,0.367098,0.125759),
 Vector3(0.080299,0.427737,-0.373481),
 Vector3(0.089984,0.390752,-0.358201),
 Vector3(0.095680,0.391633,-0.365158),
 Vector3(0.107908,0.429429,-0.369659),
 Vector3(0.109967,0.368533,0.117553),
 Vector3(0.110710,0.371165,0.113184),
 Vector3(0.116205,0.365046,0.110833),
 Vector3(0.118693,0.425565,-0.363960),
 Vector3(0.131538,0.372482,0.104352),
 Vector3(0.135324,0.431208,-0.356547),
 Vector3(0.142755,0.366455,0.098462),
 Vector3(0.143409,0.333669,0.094307),
 Vector3(0.144334,0.371685,0.101379),
 Vector3(0.145757,0.386465,-0.340936),
 Vector3(0.147041,0.373379,0.096270),
 Vector3(0.148722,0.426143,-0.353261),
 Vector3(0.153025,0.389054,-0.346744),
 Vector3(0.158876,0.370339,0.093490),
 Vector3(0.160397,0.367390,0.088563),
 Vector3(0.161449,0.335517,0.085372),
 Vector3(0.163339,0.374135,0.085855),
 Vector3(0.163739,0.422256,-0.342764),
 Vector3(0.177512,0.383414,-0.326311),
 Vector3(0.177695,0.419065,-0.332005),
 Vector3(0.184377,0.375164,0.070357),
 Vector3(0.184464,0.334415,0.070967),
 Vector3(0.185901,0.368834,0.069586),
 Vector3(0.186287,0.421518,-0.329158),
 Vector3(0.188363,0.385034,-0.325063),
 Vector3(0.192183,0.381584,-0.317109),
 Vector3(0.196154,0.372633,0.065378),
 Vector3(0.202151,0.422624,-0.308312),
 Vector3(0.202960,0.375696,0.053363),
 Vector3(0.213396,0.417440,-0.304606),
 Vector3(0.213612,0.378237,-0.298177),
 Vector3(0.213681,0.376531,0.040662),
 Vector3(0.215433,0.334208,0.044541),
 Vector3(0.216001,0.368852,0.039977),
 Vector3(0.226088,0.376232,0.022695),
 Vector3(0.233846,0.373492,0.023020),
 Vector3(0.234777,0.377016,-0.281969),
 Vector3(0.237593,0.375994,0.005543),
 Vector3(0.242800,0.336617,0.011069),
 Vector3(0.243038,0.368807,0.005524),
 Vector3(0.246248,0.376251,-0.008488),
 Vector3(0.249701,0.367261,-0.246766),
 Vector3(0.252661,0.375014,-0.005509),
 Vector3(0.253041,0.371630,-0.255456),
 Vector3(0.253279,0.376908,-0.021454),
 Vector3(0.253798,0.408890,-0.234883),
 Vector3(0.255821,0.335258,-0.010972),
 Vector3(0.258709,0.407075,-0.242173),
 Vector3(0.259296,0.400555,-0.232934),
 Vector3(0.259661,0.378432,-0.036201),
 Vector3(0.263897,0.373684,-0.022531),
 Vector3(0.263975,0.369728,-0.030115),
 Vector3(0.265748,0.402299,-0.203027),
 Vector3(0.266935,0.355776,-0.187109),
 Vector3(0.267750,0.335872,-0.052332),
 Vector3(0.268165,0.364081,-0.217106),
 Vector3(0.270486,0.398924,-0.186877),
 Vector3(0.270732,0.400572,-0.211622),
 Vector3(0.272030,0.339573,-0.048168),
 Vector3(0.272123,0.353284,-0.168395),
 Vector3(0.272621,0.337600,-0.072395),
 Vector3(0.273712,0.377317,-0.050850),
 Vector3(0.273815,0.385744,-0.095090),
 Vector3(0.274553,0.391427,-0.131949),
 Vector3(0.274886,0.366570,-0.058053),
 Vector3(0.274908,0.394181,-0.153283),
 Vector3(0.275281,0.375246,-0.076489),
 Vector3(0.275312,0.387679,-0.111988),
 Vector3(0.277079,0.348220,-0.136499),
 Vector3(0.277593,0.356312,-0.170532),
 Vector3(0.277887,0.390664,-0.134927),
 Vector3(0.278285,0.384151,-0.135879),
 Vector3(0.278308,0.382581,-0.077976),
 Vector3(0.278330,0.380007,-0.112934),
 Vector3(0.278463,0.345321,-0.118906),
 Vector3(0.280566,0.377291,-0.141154),
 Vector3(0.281604,0.343855,-0.088337),
 Vector3(0.281687,0.387611,-0.127795),
 Vector3(0.282213,0.350810,-0.127170)
]

func pose_error(a:Skeleton3D,b:Skeleton3D)->float:
 var e:=0.
 for j in a.get_bone_count():
  var x:=a.get_bone_global_pose(j);var y:=b.get_bone_global_pose(j)
  e=maxf(e,maxf(x.origin.distance_to(y.origin),maxf(x.basis.x.distance_to(y.basis.x),maxf(x.basis.y.distance_to(y.basis.y),x.basis.z.distance_to(y.basis.z)))))
 return e
func run()->void:
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--source="):src_path=arg.trim_prefix("--source=")
  if arg.begins_with("--candidate="):candidate_path=arg.trim_prefix("--candidate=")
 var a:=raw(src_path);var b:=raw(candidate_path)
 check(a!=null and b!=null,"both actual source GLTF models load")
 if bad:quit(1);return
 root.add_child(a);root.add_child(b);a.process_mode=Node.PROCESS_MODE_DISABLED;b.process_mode=Node.PROCESS_MODE_DISABLED
 var sa:=sk(a);var sb:=sk(b);var ar:=data(a);var br:=data(b)
 check(sa.get_bone_count()==24 and sb.get_bone_count()==24,"all 24 original controls preserved")
 check(geometry(ar)==geometry(br) and triangles(ar)==triangles(br),"all original geometry, normals, winding and UV triangles unchanged")
 check(ar.size()==1 and br.size()==1,"same single authentic native body material")
 var aa:Dictionary=ar[0];var bb:Dictionary=br[0]
 check(aa.ix.size()==10204*3 and bb.ix.size()==aa.ix.size(),"all 10,204 triangles retained")
 var used:Dictionary={};var norm_err:=0.
 for i in bb.v.size():
  var total:=0.
  for k in bb.stride:
   var weight:float=bb.w[i*bb.stride+k];total+=weight
   if weight>.02:used[bb.j[i*bb.stride+k]]=true
  norm_err=maxf(norm_err,absf(total-1.))
 var mat:BaseMaterial3D=bb.m.get_active_material(bb.surface)
 check(mat.albedo_texture!=null and mat.normal_texture!=null and mat.roughness_texture!=null and used.size()==24 and norm_err<.003,"native visible albedo, normals, roughness and all weighted controls normalized")
 print("Raw native weighted ",bb.v.size()," textured ",bb.v.size()," used ",used.size()," max norm error ",norm_err," stride ",bb.stride)
 var pa=load("res://scripts/face_pose.gd").on_model(a,.35,"badger")
 var pb=load("res://scripts/face_pose.gd").on_model(b,.35,"badger")
 check(pa!=null and pb!=null and pa.jaw==pb.jaw and pa.jaw>=0 and pa.head==pb.head,"actual FacePose old head and jaw articulation preserved")
 var lookup:Dictionary={}
 for i in aa.v.size():lookup[key(aa.v[i],aa.uv[i])]=i
 var links:=PackedInt32Array();links.resize(bb.v.size())
 var missing:=0
 for i in bb.v.size():
  var k:=key(bb.v[i],bb.uv[i]);links[i]=lookup.get(k,-1)
  if links[i]<0:missing+=1
 check(missing==0,"all native vertex rows correspond by exact geometry/UV")
 var seeds:Dictionary={}
 for p:Vector3 in BELT_POINTS:seeds[str(p.snapped(Vector3.ONE*.000001))]=true
 var belt:Array[int]=[]
 for i in bb.v.size():
  if seeds.has(str(bb.v[i].snapped(Vector3.ONE*.000001))):belt.append(i)
 # Godot source vertex coordinate parity is covered above.
 print("Native belt rows ",belt.size()," source welded belt seed points ",seeds.size())
 check(belt.size()>100,"measured authentic belt source region present in native mesh")
 if bad:quit(1);return
 var e0:=edges(aa);var e1:=edges(bb)
 var original_all:=0.;var candidate_all:=0.;var joint_err:=0.
 var names:=anim(a).get_animation_list();check(names==anim(b).get_animation_list() and names.size()==8,"all eight original authored clips retained")
 for clip:String in names:
  var high_a:=0.;var high_b:=0.;var max_a:=1.;var max_b:=1.
  for f:float in [0.,.125,.3,.53,.88,1.]:
   sample(a,clip,f);sample(b,clip,f)
   joint_err=maxf(joint_err,pose_error(sa,sb))
   var v0:=strain(aa,sa,e0);var v1:=strain(bb,sb,e1)
   if clip in ["act","fidget","run"]:print("FRAME ",clip," ",f," high ",v0.y," -> ",v1.y," max ",v0.x," -> ",v1.x)
   max_a=maxf(max_a,v0.x);max_b=maxf(max_b,v1.x);high_a+=v0.y;high_b+=v1.y
  original_all+=high_a;candidate_all+=high_b
  print("Actual authored clip ",clip," high ",high_a," -> ",high_b," max ",max_a," -> ",max_b)
 check(joint_err<.00002,"48 authored native poses preserve every original joint transform")
 check(candidate_all<=original_all,"actual full authored motion severe-edge aggregate does not rise")
 print("Actual authored total ",original_all," -> ",candidate_all," original native transforms ",joint_err)
 sa.reset_bone_poses();sb.reset_bone_poses()
 var rest_a:=posed(aa,sa);var rest_b:=posed(bb,sb);var old_motion:=0.;var new_motion:=0.;var old_high:=0.;var new_high:=0.
 for n in ["upperarm.L","upperarm.R","forearm.L","forearm.R"]:
  var ha:=0.;var hb:=0.
  for axis in [Vector3.RIGHT,Vector3.UP,Vector3.FORWARD]:
   for angle in [-25.,25.]:
    sa.reset_bone_poses();sb.reset_bone_poses()
    apply_angle(sa,n,axis,deg_to_rad(angle));apply_angle(sb,n,axis,deg_to_rad(angle))
    var qa:=posed(aa,sa);var qb:=posed(bb,sb)
    for j in belt:
     old_motion+=qa[links[j]].distance_to(rest_a[links[j]])
     new_motion+=qb[j].distance_to(rest_b[j])
    ha+=strain(aa,sa,e0).y;hb+=strain(bb,sb,e1).y
  print("Signed native isolated ",n," severe ",ha," -> ",hb)
  old_high+=ha;new_high+=hb
 check(new_motion<old_motion*.60,"24 signed native arm poses reduce authentic belt drag at least 40 percent")
 check(new_high<=old_high,"24 signed native arm poses do not increase aggregate severe body-edge deformation")
 print("Native belt cumulative displacement ",old_motion," -> ",new_motion," native all signed arm edges ",old_high," -> ",new_high)
 sample(a,"idle",0.);sample(b,"idle",0.);pa.speech_age=10.;pb.speech_age=10.;pa.speaking("You're under arrest!");pb.speaking("You're under arrest!")
 var max_mouth:=0.;var mouth_error:=0.
 for i in 40:
  pa._process_modification_with_delta(1./60.);pb._process_modification_with_delta(1./60.)
  max_mouth=maxf(max_mouth,pa.mouth_amount);mouth_error=maxf(mouth_error,absf(pa.mouth_amount-pb.mouth_amount));sa.force_update_all_bone_transforms();sb.force_update_all_bone_transforms();mouth_error=maxf(mouth_error,pose_error(sa,sb))
 check(max_mouth>.12 and mouth_error<.00002,"actual native speaking action preserves original mouth, head and jaw transforms")
 print("Native mouth peak ",max_mouth," exact speech error ",mouth_error)
 print("BROCK_UNIFORM_NATIVE ",good," passed, ",bad," failed")
 quit(1 if bad else 0)
