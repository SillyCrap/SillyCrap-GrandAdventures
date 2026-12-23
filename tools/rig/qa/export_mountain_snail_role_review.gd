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
 n.free();p.take_over_path(SMALL);keep.append(p)
 # Dormant other named preload in isolated scope; never instantiate or test it.
 var empty=Node3D.new();var unused=PackedScene.new();unused.pack(empty);empty.free();unused.take_over_path(LARGE);keep.append(unused)
 var sc=load("res://scripts/honey_slug.gd") as Script
 var a=sc.new().build(false);stage.add_child(a)
 var sk:Skeleton3D=a.rig
 var mi:MeshInstance3D=a.actual.find_children("*","MeshInstance3D",true,false)[0]
 var records={}
 for i in 96:
  a.age=i*.091;a.pose(0.0,0. if i<24 else 1.,0.,false)
  sk.force_update_all_bone_transforms()
  var tr={}
  for j in mi.skin.get_bind_count():
   var nm=mi.skin.get_bind_name(j);var k=sk.find_bone(nm) if nm!=&"" else mi.skin.get_bind_bone(j)
   var t=sk.get_bone_global_pose(k)*mi.skin.get_bind_pose(j)
   tr[str(sk.get_bone_name(k))]=[[t.basis.x.x,t.basis.y.x,t.basis.z.x,t.origin.x],[t.basis.x.y,t.basis.y.y,t.basis.z.y,t.origin.y],[t.basis.x.z,t.basis.y.z,t.basis.z.z,t.origin.z]]
  records[str(i)]=tr
 var f=FileAccess.open(OS.get_environment("POSE_OUTPUT"),FileAccess.WRITE);f.store_string(JSON.stringify(records));f.close()
 if DisplayServer.get_name()!="headless":
  var env=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("263344");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color("e1e7fa");env.environment.ambient_light_energy=.72;stage.add_child(env)
  for i in 3:
   var l=DirectionalLight3D.new();l.rotation_degrees=[Vector3(-27,-32,0),Vector3(-20,45,0),Vector3(-25,160,0)][i];l.light_color=[Color("fff0d4"),Color("c4deff"),Color("ffd8a3")][i];l.light_energy=[1.0,.45,.85][i];stage.add_child(l)
  var cam=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=2.;stage.add_child(cam);cam.make_current()
  for i in [0,12,26,38,56,78]:
   a.age=i*.091;a.pose(0.0,0. if i<24 else 1.,0.,false);sk.force_update_all_bone_transforms()
   for v in [0.,.75,-.75,1.5,3.14159]:
    a.rotation.y=v
    cam.look_at_from_position(Vector3(0,.72,4),Vector3(0,.50,0))
    for k in 2:await process_frame;await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png("/tmp/snail-next/%s-%s-%s.png"%[OS.get_environment("PREFIX"),i,v])
 quit()
