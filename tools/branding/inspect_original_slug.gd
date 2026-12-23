extends SceneTree
func _initialize()->void: run.call_deferred()
func run()->void:
 var view=SubViewport.new()
 view.own_world_3d=true;view.size=Vector2i(768,576);view.transparent_bg=false;view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 root.add_child(view)
 var stage=Node3D.new();view.add_child(stage)
 var e=WorldEnvironment.new();e.environment=Environment.new();e.environment.background_mode=Environment.BG_COLOR;e.environment.background_color=Color("263344")
 e.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.environment.ambient_light_color=Color("d9e6ff");e.environment.ambient_light_energy=.75;stage.add_child(e)
 for i in 3:
  var l=DirectionalLight3D.new();l.rotation_degrees=[Vector3(-30,-35,0),Vector3(-25,45,0),Vector3(-15,150,0)][i];l.light_color=[Color("ffe2bd"),Color("b9d8ff"),Color("fff1c2")][i];l.light_energy=[1.35,.65,.8][i];stage.add_child(l)
 var c=Camera3D.new();c.projection=Camera3D.PROJECTION_ORTHOGONAL;c.size=1.65;stage.add_child(c);c.look_at_from_position(Vector3(0,.75,3.5),Vector3(0,.5,0));c.make_current()
 var S=load("res://scripts/honey_slug.gd")
 var a=S.new().build(false);stage.add_child(a);a.position.x=-.53;a.rotation.y=.5
 var b=S.new().build(true);stage.add_child(b);b.position.x=.53
 for i in 3:
  await process_frame;await RenderingServer.frame_post_draw
 view.get_texture().get_image().save_png(OS.get_environment("SLUG_PREVIEW")+"/godot-original-rest.png")
 b.swig=2.35;b.pose(.6,0.,0.,false);a.pose(.6,1.)
 for i in 3:
  await process_frame;await RenderingServer.frame_post_draw
 view.get_texture().get_image().save_png(OS.get_environment("SLUG_PREVIEW")+"/godot-original-sip.png")
 b.swig=0.;b.pose(.5,1.,1.,false);a.pose(.5,1.)
 for i in 3:
  await process_frame;await RenderingServer.frame_post_draw
 view.get_texture().get_image().save_png(OS.get_environment("SLUG_PREVIEW")+"/godot-original-flex.png")
 print("RENDER PASS")
 quit()
