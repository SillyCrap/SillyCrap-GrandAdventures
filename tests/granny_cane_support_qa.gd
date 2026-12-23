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
## Source native authored AnimationPlayer support, exact related props and
## held cane fit. A direct source clip fixture, not a full world test.
func run():
 var args=OS.get_cmdline_user_args();var a=raw(args[0]);var b=raw(args[1]);var other=raw(args[1]);check(a!=null and b!=null and other!=null,"Exact source plus two candidate instances import")
 if bad:quit(bad);return
 root.add_child(a);root.add_child(b);root.add_child(other);var sa=rig(a);var sb=rig(b);var so=rig(other);var aa=anim(a);var ba=anim(b);var oa=anim(other)
 var ma:MeshInstance3D=meshes(a).filter(func(m):return str(m.name).begins_with("Meshy"))[0];var mb:MeshInstance3D=meshes(b).filter(func(m):return str(m.name).begins_with("Meshy"))[0]
 var ac=a.find_child("GrannyRam_CompleteCane",true,false) as MeshInstance3D;var bc=b.find_child("GrannyRam_CompleteCane",true,false) as MeshInstance3D
 var ah=a.find_child("GrannyRam_HangingWindChime",true,false) as MeshInstance3D;var bh=b.find_child("GrannyRam_HangingWindChime",true,false) as MeshInstance3D
 var ag=a.find_child("GrannyRam_Spectacles",true,false) as MeshInstance3D;var bg=b.find_child("GrannyRam_Spectacles",true,false) as MeshInstance3D
 check(sa.get_bone_count()==25 and sb.get_bone_count()==25 and triangles(a)==triangles(b) and meshes(a).size()==4 and meshes(b).size()==4,"All 25 controls, original cane/chime/spectacles and triangles retained")
 var exact=true
 var am=meshes(a);var bm=meshes(b)
 for i in am.size():
  for j in am[i].mesh.get_surface_count():
   var x=am[i].mesh.surface_get_arrays(j);var y=bm[i].mesh.surface_get_arrays(j)
   for k in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_INDEX,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS]:
    exact=exact and x[k]==y[k]
 check(exact,"Every native source position, normal, UV, index and skin row exact")
 var src_body=pos(ma,sa);var src_cane=pos(ac,sa);var edges={};var ix:PackedInt32Array=ma.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
 for i in range(0,ix.size(),3):
  for j in 3:
   var x=ix[i+j];var y=ix[i+(j+1)%3];var e=Vector2i(mini(x,y),maxi(x,y));var l=src_body[x].distance_to(src_body[y])
   if l>.008:edges[e]=l
 var tipids=[];var grip_pairs=[]
 var body_arrays=ma.mesh.surface_get_arrays(0);var jj:PackedInt32Array=body_arrays[Mesh.ARRAY_BONES];var ww:PackedFloat32Array=body_arrays[Mesh.ARRAY_WEIGHTS];var stride=jj.size()/src_body.size()
 var rigid_share=[]
 for v in src_body.size():
  var share=0.
  for l in stride:
   var bi=jj[v*stride+l];var bn=ma.skin.get_bind_name(bi)
   if bn.is_empty():bn=sa.get_bone_name(ma.skin.get_bind_bone(bi))
   if bn in [&"forearm.R",&"hand_cane.R",&"cane.prop"]:share+=ww[v*stride+l]
  rigid_share.append(share)
 for i in src_cane.size():
  if src_cane[i].y<.012:tipids.append(i)
  if src_cane[i].y>.41:
   var best=INF;var partner=-1
   for j in src_body.size():
    var d=src_cane[i].distance_to(src_body[j])
    if d<best and rigid_share[j]>.999:best=d;partner=j
   if best<.002:grip_pairs.append(Vector2i(i,partner))
 print("TIP ",tipids.size()," rigid grip pairs ",grip_pairs.size())
 check(tipids.size()>0 and grip_pairs.size()>=20,"Identify actual cane tip and welded rest grip contacts")
 var idlesrc=[];var idledst=[];var stancesrc=[];var stancedst=[];var swing=[];var other_delta=0.;var grip_delta=0.;var rigid=0.;var motion=0.;var fixed_delta=0.;var other_clip_delta=0.;var maxnew=0.;var old_high=0;var new_high=0;var crossing=0;var old_peak=0.;var new_peak=0.
 var clips=aa.get_animation_list();check(clips==ba.get_animation_list() and clips.size()==8,"Original 8 authored clips retained")
 var unrelated=PackedInt32Array()
 var rootarm=sa.find_bone("forearm.R")
 for i in sa.get_bone_count():
  var j=i;var related=false
  while j>=0:
   if j==rootarm:related=true;break
   j=sa.get_bone_parent(j)
  if not related:unrelated.append(i)
 var initial_other=pos(other.find_child("GrannyRam_CompleteCane",true,false),so)
 for clip in clips:
  var al=aa.get_animation(clip);var bl=ba.get_animation(clip);check(is_equal_approx(al.length,bl.length),"Original clip duration "+clip)
  var corrected=clip in ["idle","walk"]
  var count=48 if corrected else 6
  for i in count:
   var t=float(i)/float(count);sa.reset_bone_poses();sb.reset_bone_poses();aa.play(clip);ba.play(clip);aa.seek(al.length*t,true);ba.seek(bl.length*t,true);aa.advance(0);ba.advance(0);sa.force_update_all_bone_transforms();sb.force_update_all_bone_transforms()
   var x=pos(ac,sa);var y=pos(bc,sb);var p=pos(ma,sa);var q=pos(mb,sb)
   fixed_delta=maxf(fixed_delta,delta(pos(ah,sa),pos(bh,sb)));fixed_delta=maxf(fixed_delta,delta(pos(ag,sa),pos(bg,sb)))
   for j in (unrelated if corrected else range(25)):
    var ta=sa.get_bone_global_pose(j);var tb=sb.get_bone_global_pose(j)
    other_delta=maxf(other_delta,ta.origin.distance_to(tb.origin));other_delta=maxf(other_delta,maxf(ta.basis.x.distance_to(tb.basis.x),maxf(ta.basis.y.distance_to(tb.basis.y),ta.basis.z.distance_to(tb.basis.z))))
   if not corrected:
    other_clip_delta=maxf(other_clip_delta,delta(x,y));other_clip_delta=maxf(other_clip_delta,delta(p,q));continue
   for e in grip_pairs:grip_delta=maxf(grip_delta,absf(x[e.x].distance_to(p[e.y])-y[e.x].distance_to(q[e.y])))
   for j in range(x.size()-1):rigid=maxf(rigid,absf(x[j].distance_to(x[j+1])-y[j].distance_to(y[j+1])))
   var ma_y=INF;var mb_y=INF
   for j in tipids:ma_y=minf(ma_y,x[j].y);mb_y=minf(mb_y,y[j].y)
   if clip=="idle":idlesrc.append(ma_y);idledst.append(mb_y)
   elif t>=.125 and t<=.5:stancesrc.append(ma_y);stancedst.append(mb_y)
   else:swing.append(mb_y)
   motion=maxf(motion,delta(x,y))
   for e in edges:
    var r=p[e.x].distance_to(p[e.y])/edges[e];var s=q[e.x].distance_to(q[e.y])/edges[e];old_peak=maxf(old_peak,r);new_peak=maxf(new_peak,s)
    if r>1.6:old_high+=1
    if s>1.6:new_high+=1
    if r<=1.6 and s>1.6:crossing+=1;maxnew=maxf(maxnew,s)
 print("IDLE nominal tip source ",idlesrc.min(),"..",idlesrc.max()," candidate ",idledst.min(),"..",idledst.max())
 print("WALK stance source ",stancesrc.min(),"..",stancesrc.max()," candidate ",stancedst.min(),"..",stancedst.max()," swing max ",swing.max())
 print("GRIP deltas ",grip_delta," rigid lengths ",rigid," unrelated joint delta ",other_delta," chime/spectacles delta ",fixed_delta," other clip delta ",other_clip_delta)
 print("BODY motion severe incidences ",old_high," -> ",new_high," peak ",old_peak," -> ",new_peak," crossings ",crossing," max new ",maxnew)
 check(idlesrc.min()>.06 and idledst.min()>.001 and idledst.max()<.004,"Actual native idle now supports cane above nominal plane")
 check(stancesrc.min()>.06 and stancedst.min()>.001 and stancedst.max()<.004 and swing.max()>.035 and swing.max()<.048,"Actual authored stride supported stance and visible bounded recovery lift")
 check(grip_delta<.000002 and rigid<.000002 and motion>.04,"Actual source grip contacts preserved and cane rigid under support fit")
 check(other_delta<.000002 and fixed_delta<.000002 and other_clip_delta<.000002,"Unrelated head, feet, chime, glasses; attack/run/air/fidget/special/crouch motion exact")
 check(new_high<old_high and new_peak<=old_peak+.0001 and maxnew<1.65,"Actual source body pose edge screen improves overall with bounded documented residual crossing")
 check(delta(initial_other,pos(other.find_child("GrannyRam_CompleteCane",true,false),so))<.000002,"Second candidate instance retains independent untouched source pose")
 oa.play("act");oa.seek(.2,true);oa.advance(0);ba.play("walk");ba.seek(.25,true);ba.advance(0);check(oa.current_animation=="act" and ba.current_animation=="walk","Separate authored animation modes independent")
 a.free();b.free();other.free();print("GRANNY CANE SUPPORT ",good,"/",good+bad);quit(bad)
