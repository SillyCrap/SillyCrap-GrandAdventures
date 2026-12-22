extends SceneTree
## Render the actual native workshop construction on cropped live terrain.
func _initialize()->void:call_deferred("run")
func run()->void:
 var args:=OS.get_cmdline_user_args()
 if args.is_empty() or DisplayServer.get_name()=="headless":quit(2);return
 var dest:=args[0];DirAccess.make_dir_recursive_absolute(dest)
 root.size=Vector2i(1280,800)
 var file:=FileAccess.open("/tmp/jade-north-new-terrain.bin",FileAccess.READ)
 if file==null:printerr("Run live workshop survey first");quit(3);return
 var data:Dictionary=file.get_var()
 var terrain_script=load("res://scripts/terrain.gd");var terrain=terrain_script.new()
 terrain.heights=data.heights;terrain.w=data.w;terrain.d=data.d;terrain.floors=data.floors
 var source:PackedVector3Array=data.vertices
 var rw:int=(terrain.w-1)*terrain.SUB+1;var step:float=terrain.STEP/terrain.SUB
 terrain_script._cache[str(terrain.floors.hash())]=[null,terrain.heights,terrain.w,terrain.d,source]
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var i0:=floori((-220.-terrain.X0)/step);var i1:=ceili((-140.-terrain.X0)/step)
 var j0:=floori((-94.-terrain.Z0)/step);var j1:=ceili((-38.-terrain.Z0)/step)
 var cols:=i1-i0+1;var rows:=j1-j0+1
 var paths=load("res://scripts/paths.gd")
 var glacier=load("res://scripts/glacier_tarn.gd")
 for j in range(j0,j1+1):
  for i in range(i0,i1+1):
   var p:=source[j*rw+i]
   st.set_color(Color(maxf(paths.weight(p.x,p.z),glacier.trail_ink(p.x,p.z)),0.,maxf(paths.lush(p.x,p.z),glacier.bank_cover(p.x,p.z)),paths.thermal(p)));st.add_vertex(p)
 for j in rows-1:
  for i in cols-1:
   var a:=j*cols+i
   for index in [a,a+1,a+cols,a+1,a+cols+1,a+cols]:st.add_index(index)
 st.generate_normals()
 var ground:=MeshInstance3D.new();ground.mesh=st.commit();ground.material_override=terrain_script.land_material();terrain.add_child(ground);root.add_child(terrain)
 var bog=load("res://scripts/honey_bog.gd").new()
 bog.y=-32.;root.add_child(bog);bog._bank_hamlet(terrain)
 bog._willow_plan=load("res://scripts/bog_willow_village.gd")
 var village=bog._willow_plan.new().build(terrain);bog.add_child(village)
 var pool_finish=load("res://scripts/bog_atmosphere.gd").pool_material()
 for i in [3,4]:
  var pool:Vector3=bog.POOLS[i];var shore:PackedFloat32Array=bog._shore_profile(pool,terrain)
  bog._amber_basin(pool,i,pool_finish,shore);bog._marsh_shore(pool,i,terrain,shore)
 for i in range(7):
  var segment:Array=bog.WALKS[i];bog._boardwalk(segment[0],segment[1])
 bog._bank_groves();bog._wetland_groves(terrain)
 var env:=WorldEnvironment.new();env.environment=Environment.new()
 env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#aab3c1")
 env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_energy=.49;env.environment.ambient_light_color=Color("#d7d1ba");root.add_child(env)
 var sun:=DirectionalLight3D.new();sun.light_color=Color("#fff0d2");sun.light_energy=.83;sun.rotation_degrees=Vector3(-45,-40,0);sun.shadow_enabled=true;root.add_child(sun)
 var cam:=Camera3D.new();cam.fov=59.;cam.far=115.;root.add_child(cam);cam.current=true
 for shot in [["willow-overview",Vector3(-162.,-9.,-42.),Vector3(-187.,-30.,-60.)],["willow-winding-lane",Vector3(-191.,-29.2,-68.0),Vector3(-188.,-29.4,-55.9)],["willow-market",Vector3(-176.,-29.3,-46.2),Vector3(-184.,-29.2,-52.)]]:
  cam.look_at_from_position(shot[1],shot[2])
  for i in 5:await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(dest.path_join(shot[0]+".png"))
  print("WILLOW VILLAGE VIEW ",shot[0])
 quit()
