extends SceneTree
func _initialize():run.call_deferred()
func run():
 var stage=Node3D.new();root.add_child(stage)
 var env=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("263344");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color("e1e7fa");env.environment.ambient_light_energy=.62;stage.add_child(env)
 for i in 3:
  var l=DirectionalLight3D.new();l.rotation_degrees=[Vector3(-27,-32,0),Vector3(-20,45,0),Vector3(-25,160,0)][i];l.light_color=[Color("fff0d4"),Color("c4deff"),Color("ffd8a3")][i];l.light_energy=[1.0,.45,.85][i];stage.add_child(l)
 var cam=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=1.26;stage.add_child(cam);cam.make_current()
 var path=OS.get_environment("SOURCE")
 var d=GLTFDocument.new();var st=GLTFState.new();if d.append_from_file(path,st)!=OK:quit(1);return
 var a=d.generate_scene(st);stage.add_child(a)
 var sk:Skeleton3D=a.find_children("*","Skeleton3D",true,false)[0]
 var anim:AnimationPlayer=a.find_children("*","AnimationPlayer",true,false)[0];print(anim.get_animation_list())
 var prefix=OS.get_environment("PREFIX")
 for clip in ["idle","walk","run","special","act","air","crouch"]:
  var an=anim.get_animation(clip);if an==null:continue
  print("clip ",clip," duration ",an.length," tracks ",an.get_track_count())
  for f in [.25]:
   sk.reset_bone_poses();anim.stop();anim.play(clip,0.0);anim.seek(an.length*f,true);anim.advance(0.);anim.pause();sk.force_update_all_bone_transforms()
   for v in [0.,.75,-.75]:
    a.rotation.y=v
    cam.look_at_from_position(Vector3(0,.49,3),Vector3(0,.49,0))
    for n in 2:await process_frame;await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png("/tmp/belton-next/%s-%s-%s-%s.png"%[prefix,clip,f,v])
 quit()
