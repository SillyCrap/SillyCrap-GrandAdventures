extends SceneTree
## Raw authored source, neutral multi-angle render and native texture binding checks.
func _initialize(): run.call_deferred()
func run():
 var args=OS.get_cmdline_user_args()
 var ledger=JSON.parse_string(FileAccess.get_file_as_string(args[0]))
 var out=args[1]
 root.size=Vector2i(500,500)
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
 var w=WorldEnvironment.new()
 w.environment=Environment.new()
 w.environment.background_mode=Environment.BG_COLOR
 w.environment.background_color=Color("#354456")
 w.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 w.environment.ambient_light_color=Color("#f5f1e8")
 w.environment.ambient_light_energy=.65
 root.add_child(w)
 for spec in [[Vector3(-35,-24,0),1.15],[Vector3(-22,145,0),.65]]:
  var light=DirectionalLight3D.new()
  light.rotation_degrees=spec[0]
  light.light_energy=spec[1]
  root.add_child(light)
 var cam=Camera3D.new()
 cam.projection=Camera3D.PROJECTION_ORTHOGONAL
 root.add_child(cam)
 cam.make_current()
 var failed=0
 var count=0
 for path in ledger["results"]:
  var d=GLTFDocument.new()
  var s=GLTFState.new()
  if d.append_from_file("res://"+path,s)!=OK:
   failed+=1
   continue
  var actor=d.generate_scene(s)
  root.add_child(actor)
  var a=AABB()
  var initial=true
  var textured=0
  var nonempty=0
  for mi:MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
   if mi.mesh==null:continue
   var box=mi.global_transform*mi.get_aabb()
   if initial:a=box;initial=false
   else:a=a.merge(box)
   for j in mi.mesh.get_surface_count():
    var mat=mi.get_active_material(j)
    if mat is BaseMaterial3D and mat.albedo_texture!=null:
     textured+=1
     if mat.albedo_texture.get_width()>0 and mat.albedo_texture.get_height()>0:nonempty+=1
  if textured==0 or nonempty!=textured or initial:
   push_error(path+" missing native texture or bounds")
   failed+=1
   actor.queue_free()
   await process_frame
   continue
  var center=a.get_center()
  var rad=maxf(a.size.length(),.01)
  cam.size=rad*.92
  cam.far=rad*12+10
  cam.near=maxf(rad*.001,.001)
  for k in 3:
   var angle=[.38,1.7,3.64][k]
   var v=Vector3(sin(angle),.16,cos(angle)).normalized()
   cam.look_at_from_position(center+v*rad*2.4, center)
   for i in 3:await process_frame
   await RenderingServer.frame_post_draw
   var file=out+"/"+path.get_file().get_basename()+"-"+str(k)+".jpg"
   if root.get_texture().get_image().save_jpg(file,.91)!=OK:failed+=1
  print("VISUAL ",path," ",textured,"/",nonempty," bounds=",a.size)
  count+=1
  actor.queue_free()
  await process_frame
 print("TEXTURE VISUAL SWEEP ",count," / ",ledger["results"].size()," failures ",failed)
 quit(failed)
