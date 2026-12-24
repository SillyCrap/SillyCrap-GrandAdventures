extends SceneTree
const SMALL="res://assets/models/folk/mountain_snail.glb"
const LARGE="res://assets/models/folk/super_slug.glb"
var keep:Array[Resource]=[]
func _initialize():run.call_deferred()
func run():
 var stage=Node3D.new();root.add_child(stage)
 var d=GLTFDocument.new();var st=GLTFState.new();if d.append_from_file(OS.get_environment("SOURCE"),st)!=OK:quit(1);return
 var n=d.generate_scene(st)
 var p=PackedScene.new()
 if p.pack(n)!=OK:quit(2);return
 n.free();p.take_over_path(LARGE);keep.append(p)
 # Dormant other named preload in isolated scope; never instantiate or test it.
 var empty=Node3D.new();var unused=PackedScene.new();unused.pack(empty);empty.free();unused.take_over_path(SMALL);keep.append(unused)
 var sc=load("res://scripts/honey_slug.gd") as Script
 var a=sc.new().build(true);stage.add_child(a)
 var sk:Skeleton3D=a.rig
 var mi:MeshInstance3D=a.actual.find_children("*","MeshInstance3D",true,false)[0]
 var records={}
 var poses:Array=[]
 if "--dense" in OS.get_cmdline_user_args():
  for age_value in [0.0,.24,.71,1.27]:
   for swig_value in [0.0,.045,.09,.135,.18,.225,.27,.315,.36,.405,.45,.8,1.175,1.9,2.035,2.17,2.305,2.35]:
    poses.append(["sip-idle",age_value,0.,0.,false,swig_value])
    poses.append(["sip-run",age_value,1.,0.,false,swig_value])
    poses.append(["sip-flight",age_value,1.,0.,true,swig_value])
    poses.append(["sip-flex",age_value,0.,.5,false,swig_value])
 else:
  for i in 16:poses.append(["idle",i*.091,0.,0.,false,0.])
  for i in 16:poses.append(["flight",i*.091,1.,0.,true,0.])
  for i in 16:poses.append(["ground-run",i*.091,1.,0.,false,0.])
  for i in 5:poses.append(["flex",.24,0.,float(i)/4.,false,0.])
  for i in 8:poses.append(["sip",.24,0.,0.,false,float(i)/7.*1.175])
 for spec in poses:
  a.age=spec[1];a.swig=spec[5];a.pose(0.0,spec[2],spec[3],spec[4]);sk.force_update_all_bone_transforms()
  var tr={}
  for j in mi.skin.get_bind_count():
   var nm=mi.skin.get_bind_name(j);var k=sk.find_bone(nm) if nm!=&"" else mi.skin.get_bind_bone(j)
   var t=sk.get_bone_global_pose(k)*mi.skin.get_bind_pose(j)
   tr[str(sk.get_bone_name(k))]=[[t.basis.x.x,t.basis.y.x,t.basis.z.x,t.origin.x],[t.basis.x.y,t.basis.y.y,t.basis.z.y,t.origin.y],[t.basis.x.z,t.basis.y.z,t.basis.z.z,t.origin.z]]
  records["%s-%s-%s"%[spec[0],spec[1],spec[3] if spec[0]=="flex" else spec[5]]]=tr
 var f=FileAccess.open(OS.get_environment("POSE_OUTPUT"),FileAccess.WRITE);f.store_string(JSON.stringify(records));f.close()
 quit()
