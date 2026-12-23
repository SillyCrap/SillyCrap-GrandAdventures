extends SceneTree
var good:=0
var bad:=0
func _initialize():run.call_deferred()
func check(ok:bool,label:String):
 if ok:good+=1;print("PASS ",label)
 else:bad+=1;push_error(label)
func raw(path:String)->Node3D:
 var d=GLTFDocument.new();var s=GLTFState.new();assert(d.append_from_file(path,s)==OK);return d.generate_scene(s)
func rig(n:Node)->Skeleton3D:return n.find_children("*","Skeleton3D",true,false)[0]
func anim(n:Node)->AnimationPlayer:return n.find_children("*","AnimationPlayer",true,false)[0]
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
func edges(m:MeshInstance3D,p:PackedVector3Array)->Array:
 var idx:PackedInt32Array=m.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX];var out=[];var seen={}
 for i in range(0,idx.size(),3):
  for pair in [[0,1],[1,2],[2,0]]:
   var u=mini(idx[i+pair[0]],idx[i+pair[1]]);var v=maxi(idx[i+pair[0]],idx[i+pair[1]]);var key=Vector2i(u,v)
   var l=p[u].distance_to(p[v])
   if seen.has(key) or l<=.008:continue
   seen[key]=true;out.append([u,v,l])
 return out
func strain(p:PackedVector3Array,es:Array)->Array:
 var n=0;var peak=0.
 for e in es:
  var r=p[e[0]].distance_to(p[e[1]])/e[2];peak=maxf(peak,r)
  if r>1.6:n+=1
 return [n,peak]
func max_move(src:PackedVector3Array,dst:PackedVector3Array,ids:Array)->float:
 var d=0.
 for i in ids:d=maxf(d,src[i].distance_to(dst[i]))
 return d
func run():
 var arg=OS.get_cmdline_user_args();var a=raw(arg[0]);var b=raw(arg[1]);root.add_child(a);root.add_child(b)
 var sa=rig(a);var sb=rig(b);var aa=anim(a);var ba=anim(b)
 var am=a.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
 var bm=b.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
 var ap=pos(am,sa);var bp=pos(bm,sb)
 var ar:PackedVector3Array=am.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX];var br:PackedVector3Array=bm.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 check(sa.get_bone_count()==70 and sb.get_bone_count()==70 and ar==br,"All 70 actual anatomy controls and source vertex positions intact")
 check(am.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]==bm.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX],"Actual source triangle order exact")
 var restdelta=0.;var unchanged=[];var coil=[];var tip=[]
 for i in ar.size():
  restdelta=maxf(restdelta,ap[i].distance_to(bp[i]))
  var p=ar[i]
  if p.x<.20 or p.y>.30:unchanged.append(i)
  if p.x>.20 and p.y<.14 and p.z>.025:coil.append(i)
  if p.x>.20 and p.y>.26 and p.z<-.07:tip.append(i)
 check(restdelta<.0001,"Rest pose exact within native quantized skin tolerance")
 var es=edges(am,ap);var eb=edges(bm,bp)
 var sum_a=0;var sum_b=0;var src_coil=0.;var dst_coil=0.;var dst_tip=0.;var worst_src=0.;var worst_dst=0.;var same_rest=0.
 for name in ["tail.mid","tail.tip"]:
  var id=sa.find_bone(name)
  for dir in [Vector3.RIGHT,Vector3.UP,Vector3.BACK]:
   for angle in [-25.,25.]:
    for sk in [sa,sb]:
     sk.reset_bone_poses()
     var ax=sk.get_bone_global_rest(id).basis.inverse()*dir
     sk.set_bone_pose_rotation(id,sk.get_bone_rest(id).basis.get_rotation_quaternion()*Quaternion(ax,deg_to_rad(angle)))
     sk.force_update_all_bone_transforms()
    var q=pos(am,sa);var w=pos(bm,sb);var r0=strain(q,es);var r1=strain(w,eb)
    print(name," ",dir," ",angle," high ",r0[0]," -> ",r1[0]," peak ",r0[1]," -> ",r1[1]," coil ",max_move(ap,q,coil)," -> ",max_move(bp,w,coil))
    sum_a+=int(r0[0]);sum_b+=int(r1[0]);worst_src=maxf(worst_src,r0[1]);worst_dst=maxf(worst_dst,r1[1]);src_coil=maxf(src_coil,max_move(ap,q,coil));dst_coil=maxf(dst_coil,max_move(bp,w,coil));dst_tip=maxf(dst_tip,max_move(bp,w,tip));same_rest=maxf(same_rest,max_move(ap,q,unchanged));same_rest=maxf(same_rest,max_move(bp,w,unchanged))
    check(r1[0]==0 and r1[1]<1.6,name+" signed extreme remains smooth")
 print("Signed native totals ",sum_a," -> ",sum_b," peak ",worst_src," -> ",worst_dst," coil movement ",src_coil," -> ",dst_coil," actual tip movement ",dst_tip)
 check(sum_a>0 and sum_b==0 and dst_coil<.000001 and src_coil>.03 and dst_tip>.03,"Distal tail remains active while physically unrelated coil stays still")
 var clips=aa.get_animation_list();check(clips==ba.get_animation_list(),"All original authored clips intact")
 var bone_delta=0.;var outside_delta=0.;var n=0;var idle_before=0.;var idle_after=0.;var idle_tip=0.
 for clip in clips:
  check(aa.get_animation(clip).length==ba.get_animation(clip).length and aa.get_animation(clip).get_track_count()==ba.get_animation(clip).get_track_count(),"Original clip timing/tracks "+clip)
  for phase in range(8):
   for sk in [sa,sb]:sk.reset_bone_poses()
   for an in [aa,ba]:an.play(clip);an.seek(an.get_animation(clip).length*phase/8.,true);an.advance(0)
   sa.force_update_all_bone_transforms();sb.force_update_all_bone_transforms()
   for i in sa.get_bone_count():
    var x=sa.get_bone_global_pose(i);var y=sb.get_bone_global_pose(i);bone_delta=maxf(bone_delta,x.origin.distance_to(y.origin));bone_delta=maxf(bone_delta,maxf(x.basis.x.distance_to(y.basis.x),maxf(x.basis.y.distance_to(y.basis.y),x.basis.z.distance_to(y.basis.z))))
   var q=pos(am,sa);var w=pos(bm,sb)
   outside_delta=maxf(outside_delta,max_move(q,w,unchanged));n+=1
   if clip=="idle":
    for sk in [sa,sb]:
     for name in ["tail.mid","tail.tip"]:
      var id=sk.find_bone(name);sk.set_bone_pose_rotation(id,sk.get_bone_rest(id).basis.get_rotation_quaternion())
     sk.force_update_all_bone_transforms()
    idle_before=maxf(idle_before,max_move(q,pos(am,sa),coil));var base=pos(bm,sb);idle_after=maxf(idle_after,max_move(w,base,coil));idle_tip=maxf(idle_tip,max_move(w,base,tip))
 print("Authored samples ",n," original bone drift ",bone_delta," unchanged area drift ",outside_delta," idle coil leak ",idle_before," -> ",idle_after," tip motion ",idle_tip)
 check(n==40 and bone_delta==0. and outside_delta<.000001,"All actual authored original skeletal poses and unaffected body region exact")
 check(idle_before>.005 and idle_after<.000001 and idle_tip>.005,"Actual idle tail movement preserved without front coil twitch")

 aa.stop();ba.stop()
 var jaws=0
 for name in ["SerpentJaw.crown.R","SerpentJaw.high.L","SerpentJaw.middle.L","SerpentJaw.outer.R","SerpentJaw.lower.L","SerpentJaw.lower.R"]:
  var id=sa.find_bone(name);assert(id>=0 and sb.find_bone(name)==id)
  for angle in [-20.,20.]:
   for sk in [sa,sb]:
    sk.reset_bone_poses();sk.set_bone_pose_rotation(id,sk.get_bone_rest(id).basis.get_rotation_quaternion()*Quaternion(Vector3.RIGHT,deg_to_rad(angle)));sk.force_update_all_bone_transforms()
   var oldp=pos(am,sa);var newp=pos(bm,sb)
   check(max_move(oldp,newp,unchanged)==0.,"Original independent snake jaw "+name+" remains exact at signed pose")
   jaws+=1
 check(jaws==12,"All six original open snake mouths retain independent articulation")
 a.free();b.free();print("MEDUSA TAIL ",good,"/",good+bad);quit(bad)
