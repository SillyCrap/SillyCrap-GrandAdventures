extends SceneTree
func _initialize():run.call_deferred()
func make(path:String)->Node3D:
 var d=GLTFDocument.new();var st=GLTFState.new();if d.append_from_file(path,st)!=OK:return null
 return d.generate_scene(st)
func run():
 var stage=Node3D.new();root.add_child(stage)
 var env=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("263344");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color("e1e7fa");env.environment.ambient_light_energy=.62;stage.add_child(env)
 for i in 3:
  var l=DirectionalLight3D.new();l.rotation_degrees=[Vector3(-27,-32,0),Vector3(-20,45,0),Vector3(-25,160,0)][i];l.light_color=[Color("fff0d4"),Color("c4deff"),Color("ffd8a3")][i];l.light_energy=[1.0,.45,.85][i];stage.add_child(l)
 var cam=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=.405;stage.add_child(cam);cam.make_current()
 var birds=[make(OS.get_environment("SOURCE")),make(OS.get_environment("CANDIDATE"))]
 for a in birds:stage.add_child(a)
 for i in 2:
  birds[0].visible=i==0;birds[1].visible=i==1
  var a=birds[i]
  var sk:Skeleton3D=a.find_children("*","Skeleton3D",true,false)[0]
  for ang in [0.,-1.1,1.1]:
   sk.reset_bone_poses()
   var b=sk.find_bone("upperarm.L");sk.set_bone_pose_rotation(b,sk.get_bone_rest(b).basis.get_rotation_quaternion()*Quaternion(Vector3.RIGHT,ang));sk.force_update_all_bone_transforms()
   for v in [0.,.75,-.75]:
    a.rotation.y=v
    cam.look_at_from_position(Vector3(0,.84,3),Vector3(0,.84,0))
    for n in 3:await process_frame;await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png("/tmp/walter-glasses/cmp-%s-%s-%s.png"%[i,ang,v])
 quit()
