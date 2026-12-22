extends SceneTree
## The actual native terrain surface and arch construction, scoped to the
## player-size Ice Canyon. Do not render the entire assembled world in GL.
func _initialize()->void:call_deferred("run")
func run()->void:
 var args:=OS.get_cmdline_user_args()
 if args.is_empty() or DisplayServer.get_name()=="headless":quit(2);return
 var dest:=args[0];DirAccess.make_dir_recursive_absolute(dest)
 root.size=Vector2i(1280,800)
 var file:=FileAccess.open("/tmp/ice-canyon-native-terrain.bin",FileAccess.READ)
 if file==null:printerr("Run actual Main survey first");quit(3);return
 var d:Dictionary=file.get_var()
 var terrain_script=load("res://scripts/terrain.gd");var terrain=terrain_script.new()
 terrain.heights=d.heights;terrain.w=d.w;terrain.d=d.d;terrain.floors=d.floors
 var source:PackedVector3Array=d.vertices
 var rw:int=(terrain.w-1)*terrain.SUB+1;var step:float=terrain.STEP/terrain.SUB
 terrain_script._cache[str(terrain.floors.hash())]=[null,terrain.heights,terrain.w,terrain.d,source]
 var paths=load("res://scripts/paths.gd");var glacier=load("res://scripts/glacier_tarn.gd")
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var i0:=floori((-27.-terrain.X0)/step);var i1:=ceili((27.-terrain.X0)/step)
 var j0:=floori((-114.-terrain.Z0)/step);var j1:=ceili((-65.-terrain.Z0)/step)
 var cols:=i1-i0+1;var rows:=j1-j0+1
 for j in range(j0,j1+1):
  for i in range(i0,i1+1):
   var p:=source[j*rw+i]
   st.set_color(Color(maxf(paths.weight(p.x,p.z),glacier.trail_ink(p.x,p.z)),0.,maxf(paths.lush(p.x,p.z),glacier.bank_cover(p.x,p.z)),paths.thermal(p)))
   st.add_vertex(p)
 for j in rows-1:
  for i in cols-1:
   var a:=j*cols+i
   for index in [a,a+1,a+cols,a+1,a+cols+1,a+cols]:st.add_index(index)
 st.generate_normals()
 var visual:=MeshInstance3D.new();visual.mesh=st.commit();visual.material_override=terrain_script.land_material();terrain.add_child(visual);root.add_child(terrain)
 var level=load("res://scripts/level.gd").new()
 level._materials()
 level.snow_ground=load("res://scripts/snow_ground.gd").new();level.add_child(level.snow_ground)
 # Identical existing production ground and rock builders, not a
 # reimagined standalone terrain surface.
 level.ground(Vector3(-14,8.4,-78),Vector3(14,8.4,-44))
 level.ground(Vector3(-3,8.4,-98),Vector3(3,8.4,-78))
 level.ground(Vector3(-12,8.4,-112),Vector3(12,8.4,-98))
 level.rock(Vector3(-11,11.2,-89.6),Vector3(11,32.,-86.4),true)
 var ice=load("res://scripts/props/ice_block.gd").new().build(Vector3(0,9.8,-88),Vector3(6.,2.8,1.4))
 level.add_child(ice)
 root.add_child(level)
 level.snow_ground._upload_trail()
 var env:=WorldEnvironment.new();env.environment=Environment.new()
 env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#aebbcf")
 env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color("#d0e0ee");env.environment.ambient_light_energy=.48
 root.add_child(env)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-44,-35,0);sun.light_color=Color("#ffedd7");sun.light_energy=.79;sun.shadow_enabled=true;root.add_child(sun)
 var cam:=Camera3D.new();cam.fov=64.;cam.far=110.;root.add_child(cam);cam.current=true
 for row in [["gate-south",Vector3(-.62,10.14,-82.2),Vector3(.1,9.58,-87.9)],["gate-north",Vector3(-.62,10.14,-94.1),Vector3(.1,9.58,-88.4)],["arch-overview",Vector3(-1.5,22.,-72.),Vector3(0.,16.,-88.)]]:
  cam.position=row[1];cam.look_at(row[2])
  for i in 5:await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(dest.path_join(row[0]+".png"))
  print("ICE CANYON VIEW ",row[0])
 # Same native geometry, with the already-breakable gate removed just
 # to inspect fixed ice on the stone after passage.
 ice.hide()
 cam.position=Vector3(-.62,10.14,-82.2);cam.look_at(Vector3(.1,9.58,-93.8))
 for i in 5:await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(dest.path_join("gate-open.png"))
 print("ICE CANYON VIEW gate-open")
 quit()
