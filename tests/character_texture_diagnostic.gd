extends SceneTree
func _initialize(): run.call_deferred()
func run():
 var args=OS.get_cmdline_user_args()
 root.size=Vector2i(900,900)
 var w=WorldEnvironment.new()
 w.environment=Environment.new()
 w.environment.background_mode=Environment.BG_COLOR
 w.environment.background_color=Color("#354456")
 w.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 w.environment.ambient_light_color=Color.WHITE
 w.environment.ambient_light_energy=.65
 root.add_child(w)
 for spec in [[Vector3(-35,-24,0),1.15],[Vector3(-22,145,0),.65]]:
  var light=DirectionalLight3D.new()
  light.rotation_degrees=spec[0]
  light.light_energy=spec[1]
  root.add_child(light)
 var d=GLTFDocument.new()
 var s=GLTFState.new()
 assert(d.append_from_file(args[0],s)==OK)
 var actor=d.generate_scene(s)
 root.add_child(actor)
 var a=AABB()
 var initial=true
 for mi:MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
  if mi.mesh==null:continue
  var box=mi.global_transform*mi.get_aabb()
  if initial:a=box;initial=false
  else:a=a.merge(box)
 var cam=Camera3D.new()
 cam.projection=Camera3D.PROJECTION_ORTHOGONAL
 root.add_child(cam)
 cam.make_current()
 cam.size=float(args[2])
 var center=a.get_center()
 var angle=float(args[3])
 cam.look_at_from_position(center+Vector3(sin(angle),.12,cos(angle))*5,center)
 for mode in 3:
  if mode>0:
   for mi:MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
    for j in mi.mesh.get_surface_count():
     var mat=mi.get_active_material(j).duplicate()
     if mat is BaseMaterial3D:
      mat.normal_enabled=false
      mat.roughness_texture=null
      if mode==1:mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
      else:
       mat.albedo_texture=null
       mat.albedo_color=Color("#c7c7c7")
       mat.shading_mode=BaseMaterial3D.SHADING_MODE_PER_PIXEL
      mi.set_surface_override_material(j,mat)
  for i in 4:await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(args[1]+"-"+str(mode)+".png")
 quit()
