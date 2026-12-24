extends SceneTree
var good:=0
var bad:=0
func check(ok:bool,msg:String):
 if ok:good+=1;print("PASS "+msg)
 else:bad+=1;push_error(msg)
func _initialize():run.call_deferred()
func raw(p:String)->Node3D:
 var d=GLTFDocument.new();var s=GLTFState.new()
 if d.append_from_file(p,s)!=OK:return null
 return d.generate_scene(s)
func body(node:Node3D)->MeshInstance3D:
 for m:MeshInstance3D in node.find_children("*","MeshInstance3D",true,false):
  if m.skin!=null and m.mesh.get_surface_count()==4:return m
 return null
func matrix_skin(m:MeshInstance3D,s:Skeleton3D,i:int=0)->PackedVector3Array:
 var a=m.mesh.surface_get_arrays(i);var p=a[Mesh.ARRAY_VERTEX] as PackedVector3Array;var j=a[Mesh.ARRAY_BONES] as PackedInt32Array;var w=a[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array
 var out:=PackedVector3Array();out.resize(p.size());var ts:Array[Transform3D]=[]
 for b in m.skin.get_bind_count():
  var bi=s.find_bone(m.skin.get_bind_name(b))
  if bi<0:bi=m.skin.get_bind_bone(b)
  ts.append(s.get_bone_global_pose(bi)*m.skin.get_bind_pose(b))
 var stride:=int(j.size()/p.size())
 for q in p.size():
  var v:=Vector3.ZERO
  for k in stride:
   var weight=w[q*stride+k]
   if weight>0.:v+=(ts[j[q*stride+k]]*p[q])*weight
  out[q]=v
 return out
func make_edges(m:MeshInstance3D)->Array:
 var a=m.mesh.surface_get_arrays(0);var p=a[Mesh.ARRAY_VERTEX] as PackedVector3Array;var f=a[Mesh.ARRAY_INDEX] as PackedInt32Array
 var seen:Dictionary={};var e:Array=[]
 for i in range(0,f.size(),3):
  for k in 3:
   var u=mini(f[i+k],f[i+(k+1)%3]);var v=maxi(f[i+k],f[i+(k+1)%3]);var key=Vector2i(u,v)
   if seen.has(key):continue
   seen[key]=true;var l=p[u].distance_to(p[v])
   if l>.008:e.append([u,v,l])
 return e
func metric(p:PackedVector3Array,e:Array)->Vector3:
 var peak:=0.;var severe:=0;var physical:=0
 for k in e:
  var l=p[k[0]].distance_to(p[k[1]]);var r=l/k[2]
  if r>1.6:severe+=1
  if r>1.6 and l-k[2]>.01:physical+=1
  peak=maxf(peak,r)
 return Vector3(peak,severe,physical)

func run():
 var args=OS.get_cmdline_user_args();var base=raw(args[0]);var revised=raw(args[1])
 var before=body(base);var after=body(revised);var e=make_edges(before)
 var d:Dictionary={}
 for c:Dictionary in Characters.ALL:
  if c.model=="casey":d=c;break
 var p=load("res://scripts/pet.gd").new()
 p.setup(d,"p1_");p.process_mode=Node.PROCESS_MODE_DISABLED;root.add_child(p)
 await process_frame
 var m=p._casey_overdrive;var sk=m.get_skeleton();var anim=p.anim
 check(sk.get_bone_count()==78 and m._locks.size()==9,"real production Pet rig and all actual groom controls")
 var gait_ok:=true
 for c in ["walk","run"]:
  var clip=anim.get_animation(c);var keys:=0
  for ti in clip.get_track_count():
   if "forecoffin.L" in str(clip.track_get_path(ti)) and clip.track_get_type(ti)==Animation.TYPE_ROTATION_3D:keys=maxi(keys,clip.track_get_key_count(ti))
  print("REAL gait ",c," tracks ",clip.get_track_count()," forecoffin keys ",keys)
  gait_ok=gait_ok and keys==65
 check(gait_ok,"actual 65-key production rebased hoof gait, not raw clip")
 var j=load("res://scripts/props/booze.gd").new().build(p)
 j.scripted=true;j.keep_after_drink=true;j.saddle_mount=true;j.native_saddle_shell=true
 p.add_child(j);j.process_mode=Node.PROCESS_MODE_DISABLED;m.attached_bottle=j;m.bottle_anchor=Booze.TIE;j.bottle.visible=true
 var jaw=sk.find_bone("casey_playable_jaw");check(jaw>=0 and sk.get_bone_parent(jaw)==sk.find_bone("head"),"actual playable jaw fitted beneath original head")
 var actual_jaw_min:=0.;var actual_jaw_max:=0.;var sip_jaw_max:=0.;var skid_jaw_min:=0.
 var total_old=Vector3.ZERO;var total_new=Vector3.ZERO;var count_regress:=0;var physical_regress:=0;var samples:=0;var max_prop_error:=0.;var skid:=0.
 for role in ["walk","run","sprint","rope","swig"]:
  var clip="walk" if role=="walk" else ("run" if role in ["run","sprint"] else "act")
  var duration=anim.get_animation(clip).length
  anim.play(clip);if role=="rope":j.begin_strike(Vector3.FORWARD)
  if role=="swig":j.flip()
  var role_old=Vector3.ZERO;var role_new=Vector3.ZERO;var role_regress:=0;var role_physical:=0
  for k in (241 if role=="swig" else 121):
   sk.reset_bone_poses();anim.seek(fposmod(k/60.,duration),true);anim.advance(0.);sk.force_update_all_bone_transforms()
   m.drive=1. if role=="sprint" else 0.
   if role=="rope":j.strike_progress=clampf(k/96.,0.,1.)
   j._process(1./60.);m._process_modification_with_delta(1./60.)
   if is_instance_valid(j.tug) and j.tug.active:
    j.tug._process_modification_with_delta(1./60.);sk.force_update_all_bone_transforms();j._after_head_pose()
    # Same real bottle projection after the manual fixture's drink pose callback;
    # the ordinary skeleton modifier runs on every actual frame.
    m._update_bottle(sk)
   sk.force_update_all_bone_transforms()
   if role=="sprint":skid=maxf(skid,m.face_plant);skid_jaw_min=minf(skid_jaw_min,m._jaw_angle)
   if role=="swig":sip_jaw_max=maxf(sip_jaw_max,absf(m._jaw_angle))
   actual_jaw_min=minf(actual_jaw_min,m._jaw_angle);actual_jaw_max=maxf(actual_jaw_max,m._jaw_angle)
   if k%4!=0:continue
   var x=metric(matrix_skin(before,sk),e);var y=metric(matrix_skin(after,sk),e)
   role_old.x=maxf(role_old.x,x.x);role_new.x=maxf(role_new.x,y.x);role_old.y+=x.y;role_new.y+=y.y;role_old.z+=x.z;role_new.z+=y.z
   if y.y>x.y:count_regress+=1;role_regress+=1
   if y.z>x.z:physical_regress+=1;role_physical+=1
   samples+=1
   if role in ["rope","swig"]:
    var anchor=sk.global_transform*sk.get_bone_global_pose(sk.find_bone("casey_saddle_bottle")).origin
    max_prop_error=maxf(max_prop_error,anchor.distance_to(j.bottle.global_transform*Booze.TIE))
  print("REAL PRODUCTION ",role," original ",role_old," candidate ",role_new," count increases ",role_regress," physical increases ",role_physical)
  total_old.x=maxf(total_old.x,role_old.x);total_new.x=maxf(total_new.x,role_new.x);total_old.y+=role_old.y;total_new.y+=role_new.y;total_old.z+=role_old.z;total_new.z+=role_new.z
  j.strike_progress=-1.
 print("REAL PRODUCTION total ",samples," original ",total_old," candidate ",total_new," count regress ",count_regress," physical regress ",physical_regress," max rope tie ",max_prop_error," skid ",skid)
 print("JAW actual min/max ",rad_to_deg(actual_jaw_min)," ",rad_to_deg(actual_jaw_max)," actual sip ",rad_to_deg(sip_jaw_max)," skid ",rad_to_deg(skid_jaw_min))
 check(actual_jaw_min>=deg_to_rad(-8.01) and actual_jaw_max<=deg_to_rad(6.01) and sip_jaw_max>.025 and skid_jaw_min<-.08,"real skinned jaw bounded across actual sprint, rope and source swig")
 # Independent rare hiccup and legacy no-op test; no gameplay action.
 var q=load("res://scripts/pet.gd").new();q.setup(d,"p2_");q.process_mode=Node.PROCESS_MODE_DISABLED;root.add_child(q);var qm=q._casey_overdrive
 m.drive=0.;qm.drive=0.;m._jaw_clock=0.;qm._jaw_clock=3.;m._jaw_angle=0.;qm._jaw_angle=0.;j.trick="";j.strike_progress=-1.
 var first:=0.;var second:=0.
 for k in 95:
  sk.reset_bone_poses();qm.get_skeleton().reset_bone_poses();m._process_modification_with_delta(1./60.);qm._process_modification_with_delta(1./60.)
  first=maxf(first,absf(m._jaw_angle));second=maxf(second,absf(qm._jaw_angle))
 check(first>.04 and second<.001,"actual two actor local jaw clocks independent; rare hiccup not a gait loop")
 root.add_child(base);var old_sk=base.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D;var old_mod=load("res://scripts/visual/casey_overdrive.gd").new();old_sk.add_child(old_mod);old_mod._update_casey_jaw(old_sk,1./60.)
 check(old_mod._jaw==-1 and old_mod._jaw_angle==0.,"old legacy source without optional jaw remains unchanged")
 q.free()
 check(samples==185 and skid>.95,"native 185 source geometry samples under actual gait, skid and bottle modifier")
 check(max_prop_error<.002,"native genuine rope tie remains attached during actual swing and swig")
 check(total_new.y<=total_old.y and total_new.z<=total_old.z,"total actual runtime skin stress and physical high strain do not increase")
 check(total_new.x<=total_old.x+.025 and physical_regress==0,"actual runtime pose peaks and per-sample physical strain retained")
 base.free();revised.free();p.free()
 print("CASEY JAW PRODUCTION ",good,"/",good+bad);quit(1 if bad else 0)
