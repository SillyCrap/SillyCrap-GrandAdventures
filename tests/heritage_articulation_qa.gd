extends SceneTree
## Native real Pet/Npc setup, imports and live animation tracks. Run isolated.
var passed:=0
var failed:=0
func _initialize()->void:
 run.call_deferred()
func check(ok:bool,desc:String)->void:
 if ok:
  print("HERITAGE_PASS ",desc)
  passed+=1
 else:
  printerr("HERITAGE_FAIL ",desc)
  failed+=1
func rig(owner)->Skeleton3D:
 return owner.model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
func check_motion(owner,clip:String,joint:String)->void:
 var sk:=rig(owner)
 var ap:AnimationPlayer=owner.anim
 var k:=sk.find_bone(joint)
 if k<0 or not ap.has_animation(clip):
  check(false,owner.char_name+" "+clip+" "+joint+" missing")
  return
 ap.stop()
 sk.reset_bone_poses()
 ap.play(clip,0.0)
 ap.seek(ap.get_animation(clip).length*(.5 if joint=="hand_chime.L" else .29),true)
 ap.advance(0)
 var angle:=sk.get_bone_pose_rotation(k).angle_to(sk.get_bone_rest(k).basis.get_rotation_quaternion())
 check(angle>.015,owner.char_name+" "+clip+" changes "+joint+" by %.3f"%angle)
func mesh_valid(owner,expected:int)->void:
 var sk:=rig(owner)
 var mesh:MeshInstance3D=owner.model.find_children("*","MeshInstance3D",true,false)[0]
 check(sk.get_bone_count()==expected and mesh.skin.get_bind_count()==expected,owner.char_name+" native new skeleton+skin")
 var a:=mesh.mesh.surface_get_arrays(0)
 var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
 var j:PackedInt32Array=a[Mesh.ARRAY_BONES]
 var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
 var max_err:=0.
 var bad:=0
 sk.reset_bone_poses()
 sk.force_update_all_bone_transforms()
 for i in v.size():
  var sum:=0.
  var result:=Vector3.ZERO
  for c in 4:
   var k:=j[i*4+c]
   var weight:=w[i*4+c]
   if k>=expected or k<0 or weight<0.:
    bad+=1
    continue
   var b:=sk.find_bone(mesh.skin.get_bind_name(k))
   if b<0: b=mesh.skin.get_bind_bone(k)
   sum+=weight
   result+=(sk.get_bone_global_pose(b)*mesh.skin.get_bind_pose(k)*v[i])*weight
  if absf(sum-1.)>.001:bad+=1
  max_err=maxf(max_err,result.distance_to(v[i]))
 check(bad==0 and max_err<.0001,owner.char_name+" normalized real skin bind error %.8f"%max_err)

func run()->void:
 var scene:=Node3D.new()
 root.add_child(scene)
 for spec in [
  ["Granny Ram","ram","ram",23,1.15,[["act","jaw"],["walk","hoof.L"],["walk","hoof.R"],["fidget","ear.R"],["act","chime.hang"],["act","hand_chime.L"]]],
  ["Ja-Wu","herder","jui_herder",26,1.15,[["act","jaw"],["act","wrist.L"],["special","paw_digits.L"],["fidget","ear.R"],["walk","toe_pad.L"],["idle","tail.mid"],["idle","tail.tip"]]]
 ]:
  var npc=(load("res://scripts/npc.gd") as GDScript).new().setup({"role":spec[1],"name":spec[0],"model":spec[2],"height":spec[4],"at":Vector3.ZERO,"vary":false,"state":"sleep" if spec[1]=="bear" else "sit"},null)
  npc.process_mode=Node.PROCESS_MODE_DISABLED
  scene.add_child(npc)
  mesh_valid(npc,int(spec[3]))
  check(npc.role==spec[1] and is_equal_approx(npc.model.scale.y,float(spec[4])) and npc.col.shape is CapsuleShape3D,npc.char_name+" original role scale/collision")
  npc.play_act()
  check(npc.cur_anim=="act" and npc.act_until>npc.clock,npc.char_name+" existing named act remains")
  npc.hold("special",1.02)
  check(npc.cur_anim=="special" and npc.act_until>npc.clock,npc.char_name+" existing special remains")
  for m in spec[5]:check_motion(npc,m[0],m[1])
  var sk:=rig(npc)
  var mesh:MeshInstance3D=npc.model.find_children("*","MeshInstance3D",true,false)[0]
  var body:=prep(sk,mesh.skin,mesh.mesh.surface_get_arrays(0))
  npc.anim.stop(); sk.reset_bone_poses();sk.force_update_all_bone_transforms()
  var neutral:=skin(sk,body)

  if spec[2]=="ram":
   var grip:=sk.find_bone("hand_cane.R")
   var ids:=PackedInt32Array()
   for i in body.v.size():
    var at:Vector3=body.v[i]
    if at.x>=.128 and at.x<=.202 and at.y<=.42 and at.z>=.164 and at.z<=.243:
     var total:=0.
     for c in 4:
      if body.bones[body.j[i*4+c]]==grip:total+=body.w[i*4+c]
     if total>=.995:ids.append(i)
   check(ids.size()>100,"Granny rigid source cane vertices "+str(ids.size()))
   var longest:=0.;var max_drift:=0.;var tip:=ids[0]
   for i in ids:
    if body.v[i].y<body.v[tip].y:tip=i
   for clip in ["walk","run","act"]:
    npc.anim.play(clip,0.0)
    for phase in range(0,11):
     npc.anim.seek(npc.anim.get_animation(clip).length*phase/11.0,true)
     npc.anim.advance(0)
     sk.force_update_all_bone_transforms()
     var points:=skin(sk,body)
     for i in ids:
      longest=maxf(longest,neutral[tip].distance_to(neutral[i]))
      max_drift=maxf(max_drift,absf(points[tip].distance_to(points[i])-neutral[tip].distance_to(neutral[i])))
   check(longest>.15 and max_drift<.005,"Granny cane remained rigid through 33 phases %.7f"%max_drift)
   npc.anim.stop()
  var stressed:Array=spec[5].duplicate()
  stressed.append(["manual","hand_cane.R" if spec[2]=="ram" else "pipe_grip.R"])
  for m in stressed:
   var name_:String=m[1];var b:=sk.find_bone(name_)
   sk.reset_bone_poses()
   sk.set_bone_pose_rotation(b,sk.get_bone_rest(b).basis.get_rotation_quaternion()*Quaternion(Vector3.RIGHT,deg_to_rad(5.0 if name_.contains("chime") or name_.contains("grip") else 10.0)))
   sk.force_update_all_bone_transforms()
   var points:=skin(sk,body)
   var worst:=1.0;var moved:=0;var split:=0;var stretched:=0
   for i in points.size():
    if points[i].distance_to(neutral[i])>.0005:moved+=1
   for e:Vector2i in body.edges:
    var d:float=body.v[e.x].distance_to(body.v[e.y])
    if d<.008:continue
    var ratio:=points[e.x].distance_to(points[e.y])/d
    worst=maxf(worst,ratio)
    if ratio>1.6:stretched+=1
   for pair:Vector2i in body.splits:
    if points[pair.x].distance_to(points[pair.y])>.004:split+=1
   print("HERITAGE_BEND ",npc.char_name," ",name_," moved=",moved," peak=",worst," edges=",stretched," seams=",split)
   check(moved>=8 and split==0 and worst<1.7 and stretched<=3,npc.char_name+" "+name_+" smooth restrained bend")
  npc.queue_free()
  await process_frame
 print("HERITAGE_FINISH ",passed," fail=",failed)
 quit(1 if failed else 0)

func prep(sk: Skeleton3D, binding: Skin, a: Array) -> Dictionary:
 var v: PackedVector3Array=a[Mesh.ARRAY_VERTEX]
 var n: PackedVector3Array=a[Mesh.ARRAY_NORMAL]
 var idx: PackedInt32Array=a[Mesh.ARRAY_INDEX]
 var bones:=PackedInt32Array()
 var rest: Array[Transform3D]=[]
 for bind in binding.get_bind_count():
  var b:=sk.find_bone(binding.get_bind_name(bind))
  bones.append(b if b>=0 else binding.get_bind_bone(bind))
  rest.append(binding.get_bind_pose(bind))
 var edges: Dictionary={}
 for t in range(0,idx.size()-2,3):
  for i in 3:
   var x:=idx[t+i]
   var y:=idx[t+(i+1)%3]
   edges[Vector2i(mini(x,y),maxi(x,y))]=true
 var clusters: Dictionary={}
 for i in v.size():
  var at:=Vector3i(roundi(v[i].x*100000.),roundi(v[i].y*100000.),roundi(v[i].z*100000.))
  if not clusters.has(at):clusters[at]=PackedInt32Array()
  clusters[at].append(i)
 var splits: Array[Vector2i]=[]
 for group: PackedInt32Array in clusters.values():
  if group.size()<2 or group.size()>12:continue
  for i in group.size()-1:
   for j in range(i+1,group.size()):
    if n[group[i]].dot(n[group[j]])>.89:
     splits.append(Vector2i(group[i],group[j]))
 return {"v":v,"j":a[Mesh.ARRAY_BONES],"w":a[Mesh.ARRAY_WEIGHTS],"rest":rest,"bones":bones,"edges":edges.keys(),"splits":splits}

func skin(sk: Skeleton3D, r: Dictionary) -> PackedVector3Array:
 var v: PackedVector3Array=r.v
 var j: PackedInt32Array=r.j
 var w: PackedFloat32Array=r.w
 var matrices: Array[Transform3D]=[]
 for i in r.bones.size():
  var index: int=r.bones[i]
  matrices.append(sk.get_bone_global_pose(index)*r.rest[i] if index>=0 else Transform3D.IDENTITY)
 @warning_ignore("integer_division")
 var width:=j.size()/v.size()
 var out:=PackedVector3Array()
 out.resize(v.size())
 for i in v.size():
  var on:=Vector3.ZERO
  var total:=0.0
  for offset in width:
   var p:=i*width+offset
   var influence:=w[p]
   if influence>.0001 and j[p]<matrices.size():
    on+=(matrices[j[p]]*v[i])*influence
    total+=influence
  out[i]=on/total if total>.0 else v[i]
 return out
