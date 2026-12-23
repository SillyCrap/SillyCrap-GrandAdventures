extends SceneTree
## Original exterior identity, sealed extracted cord junction, independent
## source joint and actual two-seat Pet animation.
var good:=0
var bad:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
 if ok:good+=1;print("PASS ",label)
 else:bad+=1;push_error(label)
func raw(path:String)->PackedScene:
 var d=GLTFDocument.new();var s=GLTFState.new()
 if d.append_from_file(path,s)!=OK:return null
 var n=d.generate_scene(s)
 if n==null:return null
 var p=PackedScene.new();p.pack(n);n.free();return p
func rig(n:Node)->Skeleton3D:return n.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
func surfaces(n:Node)->Array:
 return n.find_children("*","MeshInstance3D",true,false).filter(func(m):return m.skin!=null)
func face_data(n:Node,include_uv:=true)->Dictionary:
 var o:Dictionary={}
 for m:MeshInstance3D in surfaces(n):
  for i in m.mesh.get_surface_count():
   var a=m.mesh.surface_get_arrays(i);var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var nor:PackedVector3Array=a[Mesh.ARRAY_NORMAL];var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV];var ind:PackedInt32Array=a[Mesh.ARRAY_INDEX];var v:Array[String]=[]
   for j in p.size():v.append(str(p[j],nor[j],uv[j]) if include_uv else str(p[j],nor[j]))
   for j in range(0,ind.size(),3):
    var key=v[ind[j]]+"|"+v[ind[j+1]]+"|"+v[ind[j+2]]
    o[key]=o.get(key,0)+1
 return o
func pos(m:MeshInstance3D,s:Skeleton3D)->PackedVector3Array:
 var a=m.mesh.surface_get_arrays(0);var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var j:PackedInt32Array=a[Mesh.ARRAY_BONES];var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS];var result:=PackedVector3Array();var transforms:Array[Transform3D]=[]
 for bi in m.skin.get_bind_count():
  var i=s.find_bone(m.skin.get_bind_name(bi))
  if i<0:i=m.skin.get_bind_bone(bi)
  transforms.append(s.get_bone_global_pose(i)*m.skin.get_bind_pose(bi))
 var stride:=int(j.size()/p.size())
 for i in p.size():
  var v:=Vector3.ZERO
  for n in stride:v+=transforms[j[i*stride+n]]*p[i]*w[i*stride+n]
  result.append(v)
 return result
func max_delta(a:PackedVector3Array,b:PackedVector3Array)->float:
 var result:=0.
 for i in a.size():result=maxf(result,a[i].distance_to(b[i]))
 return result

func topo(m:MeshInstance3D)->Vector3i:
 var a=m.mesh.surface_get_arrays(0);var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var id:PackedInt32Array=a[Mesh.ARRAY_INDEX];var edges:Dictionary={}
 for k in range(0,id.size(),3):
  for q in [[0,1],[1,2],[2,0]]:
   var p0=v[id[k+q[0]]];var p1=v[id[k+q[1]]];var x=str(Vector3i(roundi(p0.x*1000000),roundi(p0.y*1000000),roundi(p0.z*1000000)));var y=str(Vector3i(roundi(p1.x*1000000),roundi(p1.y*1000000),roundi(p1.z*1000000)));var key=x+"|"+y if x<y else y+"|"+x;edges[key]=edges.get(key,0)+1
 var bd:=0;var nm:=0
 for n in edges.values():bd+=int(n==1);nm+=int(n>2)
 return Vector3i(id.size()/3,bd,nm)
func run()->void:
 var args=OS.get_cmdline_user_args();var src=raw(args[0]);var new=raw(args[1])
 check(src!=null and new!=null,"Both exact source GLBs import")
 if bad:quit(bad);return
 var a=src.instantiate();var b=new.instantiate();root.add_child(a);root.add_child(b)
 var s=rig(b);var prop=b.find_child("ChickOriginalPartyBlower",true,false) as MeshInstance3D
 var body:MeshInstance3D=surfaces(b).filter(func(m):return m!=prop)[0]
 check(rig(a).get_bone_count()==21 and s.get_bone_count()==21,"All 21 original joints retained")
 check(prop!=null and prop.skin!=null and prop.get_node_or_null(prop.skeleton)==s,"Actual independent named blower")
 var f0=face_data(a);var f1=face_data(b);var retained:=0;var total0:=0;var total1:=0
 for k in f0:retained+=mini(f0[k],f1.get(k,0));total0+=f0[k]
 for k in f1:total1+=f1[k]
 var g0=face_data(a,false);var g1=face_data(b,false);var ok=true
 for k in g0:ok=ok and g1.get(k,0)>=g0[k]
 check(ok and retained==5993 and total0==5995 and total1==6019,"All original geometry and normals; 5993 UV-identical faces, two oral UV repairs and 24 closures")
 check(topo(prop)==Vector3i(110,0,0),"True closed blower shell, 92 exterior and 18 closure triangles")
 check(topo(body)==Vector3i(5909,1,4),"Mouth closed without adding new body defects (original unrelated boundaries retained)")
 check(prop.mesh.surface_get_material(0)==body.mesh.surface_get_material(0),"Shared authentic texture material and UV")
 s.reset_bone_poses();s.force_update_all_bone_transforms()
 var bp=pos(body,s);var cp=pos(prop,s)
 check(max_delta(cp,prop.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])<.0001,"Exact source rest position after pivot refit")
 var h=s.find_bone("chick_party_blower");var motion:=0.;var drift:=0.;var strain:=0.
 for angle in [-25.,25.]:
  s.reset_bone_poses();s.set_bone_pose_rotation(h,s.get_bone_rest(h).basis.get_rotation_quaternion()*Quaternion(Vector3.RIGHT,deg_to_rad(angle)));s.force_update_all_bone_transforms()
  var q=pos(prop,s);motion=maxf(motion,max_delta(cp,q));drift=maxf(drift,max_delta(bp,pos(body,s)))
  for i in cp.size()-1:strain=maxf(strain,absf(cp[i].distance_to(cp[i+1])-q[i].distance_to(q[i+1])))
 print("BLOWER rigid delta ",strain," body drift ",drift," tip movement ",motion)
 check(strain<.000002 and motion>.15,"Rigid original prop articulates cleanly")
 check(drift<.000001,"No body leakage from blower control")
 s.reset_bone_poses();s.force_update_all_bone_transforms();s.set_bone_pose_rotation(s.find_bone("foot.L"),Quaternion(Vector3.RIGHT,.4));s.force_update_all_bone_transforms()
 check(max_delta(cp,pos(prop,s))<.000001,"Original blower never follows left foot")
 a.free();b.free()
 new.take_over_path("res://assets/models/folk/chick.glb")
 var npc=load("res://scripts/npc.gd")
 var boss=npc.new().setup({"name":"QA Cheeks","role":"cheeks","model":"cheeks","height":1.0,"at":Vector3.ZERO,"voice":"cheeks","gait":"waddle","speed":1.8},null);boss.process_mode=Node.PROCESS_MODE_DISABLED;root.add_child(boss)
 for role in ["chick","camp_chick"]:
  var bird=npc.new().setup({"name":"QA Chick","role":role,"model":"chick","height":.45,"at":boss.home+Vector3(2,0,0),"voice":"chick","gait":"waddle","speed":1.8},null)
  bird.process_mode=Node.PROCESS_MODE_DISABLED;root.add_child(bird);bird.leader=boss;bird.extra["slot"]=.7
  var velocity:Vector3=bird._chick(1./60.);var r=rig(bird.model);var pr=bird.model.find_child("ChickOriginalPartyBlower",true,false)
  check(velocity.length()>.1 and r.get_bone_count()==21 and pr!=null and bird.anim.has_animation("act"),"Actual "+role+" retains squad follow and separate blower")
  bird.play_act();bird.anim.advance(.12);var puff:=0.
  for i in 16:
   bird.anim.seek(bird.anim.get_animation("act").length*float(i)/16.,true)
   r.force_update_all_bone_transforms()
   puff=maxf(puff,r.get_bone_pose_rotation(r.find_bone("chick_party_blower")).angle_to(r.get_bone_rest(r.find_bone("chick_party_blower")).basis.get_rotation_quaternion()))
  print(role," native actual action blower radians ",puff)
  check(puff>.10,"Actual "+role+" authored action articulates new blower track")
  bird.free()
 boss.free()
 var pet:Node3D=load("res://scripts/pet.gd").new();pet.setup(Characters.named("Cheeks"),"p1_");pet.process_mode=Node.PROCESS_MODE_DISABLED;root.add_child(pet)
 var baby=load("res://scripts/visual/baby_cheeks_boost.gd").new()
 baby.setup(pet,Vector3.FORWARD,pet.global_position.y);pet.add_child(baby)
 baby.approach(.23)
 check(rig(baby.model).get_bone_count()==21 and baby.motion!=null and baby.anim.has_animation("run") and baby.model.find_child("ChickOriginalPartyBlower",true,false)!=null,"Actual Baby helper keeps approach, refined chick and separate blower")
 baby.pop();check(baby.popped and baby.feathers.size()==10 and not baby.model.visible,"Actual Baby still pops into ten feathers")
 pet.free()
 print("CHICK BLOWER ",good,"/",good+bad);quit(bad)
