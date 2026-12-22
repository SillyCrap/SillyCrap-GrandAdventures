extends SceneTree
## Cropped native terrain triangles sampled from the live assembled game.
## Render the actual production Hollow builder without full-world rendering.
func _initialize()->void:call_deferred("run")
func run()->void:
 var args:=OS.get_cmdline_user_args()
 if args.is_empty() or DisplayServer.get_name()=="headless":quit(2);return
 var dest:=args[0]
 DirAccess.make_dir_recursive_absolute(dest)
 root.size=Vector2i(1140,760)
 var file:=FileAccess.open("/tmp/medusa-hollow-native-terrain.bin",FileAccess.READ)
 if file==null:printerr("Run native survey first");quit(3);return
 var data:Dictionary=file.get_var()
 var terrain_script=load("res://scripts/terrain.gd")
 var terrain=terrain_script.new()
 terrain.heights=data.heights;terrain.w=data.w;terrain.d=data.d;terrain.floors=data.floors
 var source:PackedVector3Array=data.vertices
 var rw:int=(terrain.w-1)*terrain.SUB+1;var rd:int=(terrain.d-1)*terrain.SUB+1
 var step:float=terrain.STEP/terrain.SUB
 # Populate the same cached surface (seat_jade_verge uses the exact render vertices).
 terrain_script._cache[str(terrain.floors.hash())]=[null,terrain.heights,terrain.w,terrain.d,source]
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var i0:=floori((-79.-terrain.X0)/step);var i1:=ceili((-27.-terrain.X0)/step)
 var j0:=floori((-53.-terrain.Z0)/step);var j1:=ceili((-6.-terrain.Z0)/step)
 var cols:=i1-i0+1;var rows:=j1-j0+1
 for j in range(j0,j1+1):
  for i in range(i0,i1+1):
   var p:=source[j*rw+i]
   st.set_color(Color(load("res://scripts/paths.gd").weight(p.x,p.z),0,0,0))
   st.add_vertex(p)
 for j in rows-1:
  for i in cols-1:
   var a:=j*cols+i
   for index in [a,a+1,a+cols,a+1,a+cols+1,a+cols]:st.add_index(index)
 st.generate_normals()
 var mi:=MeshInstance3D.new();mi.mesh=st.commit();mi.material_override=terrain_script.land_material();terrain.add_child(mi)
 root.add_child(terrain)
 var hollow=load("res://scripts/medusa_hollow.gd").new().build(terrain);root.add_child(hollow)
 var env:=WorldEnvironment.new();env.environment=Environment.new()
 env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#adbccf")
 env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color("#c3d2e7");env.environment.ambient_light_energy=.46
 root.add_child(env)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-45,-35,0);sun.light_color=Color("#fff0d0");sun.light_energy=.76;sun.shadow_enabled=true;root.add_child(sun)
 var cam:=Camera3D.new();cam.fov=56.;cam.far=150.;root.add_child(cam);cam.current=true
 for row in [["hidden-retreat",Vector3(-55.,-5.,-20.5),Vector3(-50.,-11.,-34.)],["petrified-guests",Vector3(-44.,-10.2,-27.4),Vector3(-47.,-11.2,-30.4)],["approach",Vector3(-59.4,-15.1,-19.2),Vector3(-51.,-10.8,-32.)],["no-refunds",Vector3(-53.8,-10.74,-30.8),Vector3(-53.8,-11.45,-33.5)]]:
  cam.position=row[1];cam.look_at(row[2])
  for i in 4:await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(dest.path_join(row[0]+".png"))
  print("HOLLOW VIEW ",row[0])
 quit()
