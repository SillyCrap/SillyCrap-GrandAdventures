extends SceneTree
func _initialize():run.call_deferred()
func run():
 var args=OS.get_cmdline_user_args()
 root.size=Vector2i(900,900)
 var d=GLTFDocument.new();var s=GLTFState.new();assert(d.append_from_file(args[0],s)==OK)
 var a=d.generate_scene(s);root.add_child(a)
 var sk=a.find_children("*","Skeleton3D",true,false)[0]
 for n in ["tongue","tongue_2","tongue_3"]:
  var i=sk.find_bone(n)
  sk.set_bone_pose_rotation(i,sk.get_bone_rest(i).basis.get_rotation_quaternion()*Quaternion(Vector3.RIGHT,deg_to_rad(float(args[1])/3.)))
 sk.force_update_all_bone_transforms()
 var w=WorldEnvironment.new();w.environment=Environment.new();w.environment.background_mode=Environment.BG_COLOR;w.environment.background_color=Color("#314257");w.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;w.environment.ambient_light_color=Color.WHITE;w.environment.ambient_light_energy=.68;root.add_child(w)
 for spec in [[Vector3(-35,-24,0),1.2],[Vector3(-20,145,0),.65]]:
  var l=DirectionalLight3D.new();l.rotation_degrees=spec[0];l.light_energy=spec[1];root.add_child(l)
 var c=Camera3D.new();c.projection=Camera3D.PROJECTION_ORTHOGONAL;c.size=.35;root.add_child(c);c.make_current()
 var center=Vector3(-.085,.416,.64)
 for i in 3:
  var q=[Vector3(-.15,.04,1),Vector3(-1,.025,.38),Vector3(.85,.025,.60)][i]
  c.look_at_from_position(center+q*3,center)
  for f in 4:await process_frame
  await RenderingServer.frame_post_draw
  assert(root.get_texture().get_image().save_png(args[2]+"-"+str(i)+".png")==OK)
 quit()
