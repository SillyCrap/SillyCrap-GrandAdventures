extends SceneTree
## Scoped actual West Pass terrain from assembled Main plus production route
## dressing. Same walking-camera positions before and after.
func _initialize()->void:call_deferred("run")
func run()->void:
 var args:=OS.get_cmdline_user_args()
 if args.is_empty() or DisplayServer.get_name()=="headless":quit(2);return
 var dest:=args[0];DirAccess.make_dir_recursive_absolute(dest);root.size=Vector2i(1280,800)
 var file:=FileAccess.open("/tmp/west-pass-native-terrain.bin",FileAccess.READ)
 if file==null:printerr("Run West Pass Main survey first");quit(3);return
 var data:Dictionary=file.get_var()
 var ts=load("res://scripts/terrain.gd");var t=ts.new()
 t.heights=data.heights;t.w=data.w;t.d=data.d;t.floors=data.floors
 var vv:PackedVector3Array=data.vertices
 var rw:int=(t.w-1)*t.SUB+1;var step:float=t.STEP/t.SUB
 ts._cache[str(t.floors.hash())]=[null,t.heights,t.w,t.d,vv]
 var paths=load("res://scripts/paths.gd");var glacier=load("res://scripts/glacier_tarn.gd")
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var i0:=floori((-110.-t.X0)/step);var i1:=ceili((22.-t.X0)/step)
 var j0:=floori((-58.-t.Z0)/step);var j1:=ceili((16.-t.Z0)/step)
 var cols:=i1-i0+1;var rows:=j1-j0+1
 for j in range(j0,j1+1):
  for i in range(i0,i1+1):
   var p:=vv[j*rw+i]
   st.set_color(Color(maxf(paths.weight(p.x,p.z),glacier.trail_ink(p.x,p.z)),0.,maxf(paths.lush(p.x,p.z),glacier.bank_cover(p.x,p.z)),paths.thermal(p)))
   st.add_vertex(p)
 for j in rows-1:
  for i in cols-1:
   var a:=j*cols+i
   for index in [a,a+1,a+cols,a+1,a+cols+1,a+cols]:st.add_index(index)
 st.generate_normals()
 var geom:=MeshInstance3D.new();geom.mesh=st.commit();geom.material_override=ts.land_material();t.add_child(geom);root.add_child(t)
 var valley=load("res://scripts/valley.gd").new();root.add_child(valley)
 valley._trail_dressing(t)
 load("res://scripts/jade_survey_perch.gd").attach(valley,t)
 if "--town" in args:
  var level=load("res://scripts/level.gd").new();level._materials()
  level.snow_ground=load("res://scripts/snow_ground.gd").new();level.add_child(level.snow_ground)
  level.ground(Vector3(-18,0,-14),Vector3(18,0,16))
  level._town();level._walkways()
  # Real honey counter which the new approach deliberately skirts.
  var folk=load("res://scripts/folk.gd").new()
  folk._stall(Vector3(-11.2,0,5.),PI*.5,"HONEY",Color(1.,.72,.15))
  for child in folk.get_children():
   folk.remove_child(child);level.add_child(child)
  folk.free()
  root.add_child(level);level.snow_ground._upload_trail()
 var env:=WorldEnvironment.new();env.environment=Environment.new()
 env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#aebbcf")
 env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color("#d0e0ee");env.environment.ambient_light_energy=.52
 root.add_child(env)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-42,-34,0);sun.light_color=Color("#ffead0");sun.light_energy=.72;sun.shadow_enabled=true;root.add_child(sun)
 var cam:=Camera3D.new();cam.fov=60.;cam.far=130.;root.add_child(cam);cam.current=true
 var cameras:=[["upper-descent",Vector2(-23,1.65),Vector2(-35,-4.8)],["camp-bend",Vector2(-43,-4.6),Vector2(-54,-10.)],["medusa-turn",Vector2(-58,-14.1),Vector2(-65,-27.)],["last-bend",Vector2(-79,-39.8),Vector2(-90,-44.)]]
 if "--town" in args:
  cameras.append(["town-west-exit",Vector2(-18.8,5.55),Vector2(-10.4,6.75)])
 for row in cameras:
  var eye:Vector2=row[1];var aim:Vector2=row[2];cam.position=Vector3(eye.x,(0. if row[0]=="town-west-exit" else t.visual_surface_y(eye.x,eye.y,vv))+1.65,eye.y)
  cam.look_at(Vector3(aim.x,t.visual_surface_y(aim.x,aim.y,vv)+1.45,aim.y))
  for i in 5:await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(dest.path_join(row[0]+".png"));print("WEST PASS VIEW ",row[0])
 quit()
