extends SceneTree
## Native raw authored clips, complete source skeleton and true independent
## spectacles control; no world fixture or gameplay claims.
var good:=0
var bad:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
 if ok:good+=1;print("PASS ",label)
 else:bad+=1;push_error(label)
func raw(path:String)->Node3D:
 var d=GLTFDocument.new();var s=GLTFState.new()
 if d.append_from_file(path,s)!=OK:return null
 return d.generate_scene(s)
func rig(n:Node)->Skeleton3D:return n.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
func anim(n:Node)->AnimationPlayer:return n.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
func meshes(n:Node)->Array:
 return n.find_children("*","MeshInstance3D",true,false).filter(func(m):return m.skin!=null)
func triangles(n:Node)->int:
 var total=0
 for m:MeshInstance3D in meshes(n):
  for i in m.mesh.get_surface_count():total+=int(m.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX].size()/3)
 return total
func pos(m:MeshInstance3D,s:Skeleton3D)->PackedVector3Array:
 var a=m.mesh.surface_get_arrays(0);var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var j:PackedInt32Array=a[Mesh.ARRAY_BONES];var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS];var out:=PackedVector3Array();var ts:Array[Transform3D]=[]
 for b in m.skin.get_bind_count():
  var i=s.find_bone(m.skin.get_bind_name(b))
  if i<0:i=m.skin.get_bind_bone(b)
  ts.append(s.get_bone_global_pose(i)*m.skin.get_bind_pose(b))
 var stride=int(j.size()/p.size())
 for i in p.size():
  var q:=Vector3.ZERO
  for k in stride:q+=ts[j[i*stride+k]]*p[i]*w[i*stride+k]
  out.append(q)
 return out
func delta(a:PackedVector3Array,b:PackedVector3Array)->float:
 var d=0.
 assert(a.size()==b.size())
 for i in a.size():d=maxf(d,a[i].distance_to(b[i]))
 return d
func run():
 var args=OS.get_cmdline_user_args();var a=raw(args[0]);var b=raw(args[1]);root.add_child(a);root.add_child(b);var sa=rig(a);var sb=rig(b);var aa=anim(a);var ba=anim(b);var ac=a.find_child("GrannyRam_CompleteCane",true,false) as MeshInstance3D;var bc=b.find_child("GrannyRam_CompleteCane",true,false) as MeshInstance3D
 var orig=pos(ac,sa);var tipids=[]
 for i in orig.size():
  if orig[i].y<.012:tipids.append(i)
 var samples=0;var lowest=INF
 for clip in ["idle","walk","idle","act","idle","run","idle","walk"]:
  aa.play(clip,.25);ba.play(clip,.25);var x=[];var y=[];var tx=[];var ty=[]
  for i in range(180):
   aa.advance(1./60.);ba.advance(1./60.);sa.force_update_all_bone_transforms();sb.force_update_all_bone_transforms()
   var p=pos(ac,sa);var q=pos(bc,sb);var m=INF;var n=INF
   for j in tipids:m=minf(m,p[j].y);n=minf(n,q[j].y)
   if i>30:x.append(m);y.append(n)
   else:tx.append(m);ty.append(n)
  print(clip," settled src ",x.min(),"..",x.max()," dst ",y.min(),"..",y.max()," transition src ",tx.min(),"..",tx.max()," dst ",ty.min(),"..",ty.max())
  samples+=180;lowest=minf(lowest,minf(y.min(),ty.min()))
  if clip=="idle":check(y.min()>.001 and y.max()<.004,"Native blended idle settles to nominal support")
  elif clip=="walk":check(y.min()>.001 and y.min()<.004 and y.max()>.035 and y.max()<.048,"Native blended walk settles into stance/lift")
  else:check(absf(y.min()-x.min())<.000002 and absf(y.max()-x.max())<.000002,"Native blended "+clip+" settles exact original movement")
 check(samples==1440 and lowest>.001,"1440 actual blended source frames avoid nominal-plane cane penetration")
 a.free();b.free();print("GRANNY SUPPORT BLENDS ",good,"/",good+bad," min ",lowest);quit(bad)
