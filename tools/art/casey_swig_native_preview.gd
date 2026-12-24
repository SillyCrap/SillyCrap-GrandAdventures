extends SceneTree
func _initialize():run.call_deferred()
func run():
 var args=OS.get_cmdline_user_args();var d:Dictionary={}
 for c:Dictionary in Characters.ALL:
  if c.model=="casey":d=c;break
 var p=load("res://scripts/pet.gd").new();p.setup(d,"p1_");root.add_child(p);p.set_process(false);p.set_physics_process(false)
 await process_frame
 var m=p._casey_overdrive;m._jaw_clock=3.
 var j=load("res://scripts/props/booze.gd").new().build(p);j.scripted=true;j.keep_after_drink=true;j.saddle_mount=true;j.native_saddle_shell=true
 p.add_child(j);m.attached_bottle=j;m.bottle_anchor=Booze.TIE;j.bottle.visible=true
 var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#26394a");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color.WHITE;env.environment.ambient_light_energy=.52;root.add_child(env)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-33,-25,0);sun.light_energy=.62;root.add_child(sun)
 var camera:=Camera3D.new();root.add_child(camera);camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.current=true;camera.size=1.72;camera.position=Vector3(-1.7,1.46,3.6);camera.look_at(Vector3(-.07,1.10,.58))
 var layer:=CanvasLayer.new();root.add_child(layer);var label:=Label.new();label.position=Vector2(12,14);label.add_theme_font_size_override("font_size",20);label.text=args[0].to_upper()+" · REAL GAME RIG";layer.add_child(label)
 var phase:=Label.new();phase.position=Vector2(12,550);phase.add_theme_font_size_override("font_size",18);layer.add_child(phase)
 p.anim.play("idle");j.flip();var last=-1
 for k in 220:
  await process_frame;await RenderingServer.frame_post_draw
  var f=int(floor(k*24./60.))
  if f==last:continue
  last=f;phase.text=j.trick if not j.trick.is_empty() else "settle"
  root.get_texture().get_image().save_png("res://contact_video/"+args[0]+"_%04d.png"%f)
 print("actual automatic native swig ",args[0]," frames ",last+1);p.free();quit()
