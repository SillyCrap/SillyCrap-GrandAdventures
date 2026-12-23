extends SceneTree
var checks:=0
var fails:=0
func _initialize():run.call_deferred()
func need(ok:bool,label:String):
 if not ok:fails+=1;printerr("FAIL ",label);return
 checks+=1;print("PASS ",label)
func take_model(src:String,dst:String)->PackedScene:
 var d=GLTFDocument.new();var s=GLTFState.new()
 if d.append_from_file(src,s)!=OK:return null
 var a=d.generate_scene(s);var p=PackedScene.new();p.pack(a);a.free();p.take_over_path(dst);return p
func skin(sk:Skeleton3D,mi:MeshInstance3D)->PackedVector3Array:
 sk.force_update_all_bone_transforms()
 var a=mi.mesh.surface_get_arrays(0);var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var j:PackedInt32Array=a[Mesh.ARRAY_BONES];var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
 var mat=[]
 for i in mi.skin.get_bind_count():
  var b=sk.find_bone(mi.skin.get_bind_name(i));if b<0:b=mi.skin.get_bind_bone(i)
  mat.append(sk.get_bone_global_pose(b)*mi.skin.get_bind_pose(i))
 var out=PackedVector3Array();out.resize(p.size())
 for i in p.size():
  for k in 4:
   out[i]+=(mat[j[i*4+k]]*p[i])*w[i*4+k]
 return out
func run():
 var p=take_model(OS.get_environment("CANDIDATE"),"res://assets/models/folk/walter_mini_rigged.glb")
 need(p!=null,"fresh exact raw candidate resource")
 if p==null:quit(1);return
 var world=Node3D.new();root.add_child(world);current_scene=world
 var old_script=load("res://tests/fixtures/mini_flock_baseline.gd");var new_script=load("res://scripts/props/flock.gd")
 seed(125);var old=old_script.new().build(Vector3.ZERO,[])
 seed(125);var new=new_script.new().build(Vector3.ZERO,[])
 world.add_child(old);world.add_child(new);old.set_process(false);new.set_process(false)
 need(old.birds.size()==18 and new.birds.size()==18,"18 original/new flight actors")
 var before:Node3D=new.birds[0].node
 var sk:Skeleton3D=before.get_meta("penguin_skeleton")
 var mi:MeshInstance3D=before.find_children("*","MeshInstance3D",true,false)[0]
 var base=skin(sk,mi)
 var edges={};var arr=mi.mesh.surface_get_arrays(0);var idx:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
 for i in range(0,idx.size(),3):
  for e in [[idx[i],idx[i+1]],[idx[i+1],idx[i+2]],[idx[i+2],idx[i]]]:
   edges[Vector2i(mini(e[0],e[1]),maxi(e[0],e[1]))]=true
 var jnames=["Foot_L","Foot_R","WebToes_L","WebToes_R","ScarfTail","ScarfTip"]
 var moved=PackedInt32Array();moved.resize(6)
 var peak=1.;var high=0;var wing_peak=1.;var wing_high=0;var route_delta=0.;var scale_ok=true
 var os:Skeleton3D=old.birds[0].node.get_meta("penguin_skeleton")
 var omi:MeshInstance3D=old.birds[0].node.find_children("*","MeshInstance3D",true,false)[0]
 for tick in 120:
  old._process(1.0/60.0);new._process(1.0/60.0)
  for b in 18:
   var bn:Node3D=new.birds[b].node
   var bo:Node3D=old.birds[b].node
   route_delta=maxf(route_delta,bn.position.distance_to(bo.position));route_delta=maxf(route_delta,new.birds[b].vel.distance_to(old.birds[b].vel))
   scale_ok=scale_ok and (bn.get_meta("penguin") as Node3D).scale.is_equal_approx(Vector3.ONE*.3)
   var rig:Skeleton3D=bn.get_meta("penguin_skeleton")
   for j in 6:
    var k=rig.find_bone(jnames[j])
    if rig.get_bone_pose_rotation(k).angle_to(rig.get_bone_rest(k).basis.get_rotation_quaternion())>.025:moved[j]+=1
  var q=skin(sk,mi);var bq=skin(os,omi)
  for e:Vector2i in edges:
   var length=base[e.x].distance_to(base[e.y]);if length<.004:continue
   var ratio=q[e.x].distance_to(q[e.y])/length
   var orig=bq[e.x].distance_to(bq[e.y])/length
   peak=maxf(peak,ratio);wing_peak=maxf(wing_peak,orig)
   if ratio>1.6:high+=1
   if orig>1.6:wing_high+=1
 print("MAX flight path delta ",route_delta," full posed edge peak ",wing_peak," -> ",peak," severe ",wing_high," -> ",high," moved ",moved)
 need(route_delta<.00001 and scale_ok,"exact original flight path/velocity and scale for all 18 actors over 120 native updates")
 need(Array(moved).min()>800,"all six existing trim anatomy controls animate on actual flock birds")
 need(high<=wing_high and peak<1.6,"combined actual wing/feet/scarf poses avoid high edge strain")
 print("MINI FLOCK TRIM QA ",checks,"/",checks+fails);quit(int(fails>0))
