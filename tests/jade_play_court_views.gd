extends SceneTree
## Native scoped construction views using actual production terrain samples,
## actual north gate, and real forest placement. No pretend full gameplay.
func _initialize()->void:call_deferred("run")
func run()->void:
 var args:=OS.get_cmdline_user_args()
 if args.is_empty() or DisplayServer.get_name()=="headless":quit(2);return
 var dest:=args[0];DirAccess.make_dir_recursive_absolute(dest)
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(1280,800)
 var before:bool=false
 var file:=FileAccess.open("/tmp/lantern-commons-native-terrain.bin" if before else "/tmp/jade-north-new-terrain.bin",FileAccess.READ)
 if file==null:printerr("Need actual prepared terrain samples");quit(3);return
 var data:Dictionary=file.get_var()
 var ts=load("res://scripts/terrain.gd");var t=ts.new()
 t.heights=data.heights;t.w=data.w;t.d=data.d;t.floors=data.floors
 var vv:PackedVector3Array=data.vertices
 var rw:int=(t.w-1)*t.SUB+1;var step:float=t.STEP/t.SUB
 ts._cache[str(t.floors.hash())]=[null,t.heights,t.w,t.d,vv]
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var i0:=floori((-149.-t.X0)/step);var i1:=ceili((-90.-t.X0)/step)
 var j0:=floori((-94.-t.Z0)/step);var j1:=ceili((-45.-t.Z0)/step)
 var cols:=i1-i0+1;var rows:=j1-j0+1
 for j in range(j0,j1+1):
  for i in range(i0,i1+1):
   var p:=vv[j*rw+i];st.set_color(Color(0.08,0.,0.,0.));st.add_vertex(p)
 for j in rows-1:
  for i in cols-1:
   var a:=j*cols+i
   for index in [a,a+1,a+cols,a+1,a+cols+1,a+cols]:st.add_index(index)
 st.generate_normals()
 var mesh:=MeshInstance3D.new();mesh.mesh=st.commit();mesh.material_override=ts.land_material();t.add_child(mesh);root.add_child(t)
 var valley=load("res://scripts/valley.gd").new();root.add_child(valley)
 valley._city(t)
 var market=load("res://scripts/jade_river_market.gd").new();root.add_child(market);market.build(t)
 var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR
 env.environment.background_color=Color("#acbfd0");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color("#d4dce6");env.environment.ambient_light_energy=.63
 env.environment.fog_enabled=true;env.environment.fog_density=.012;env.environment.fog_light_color=Color("#b2c4d3")
 root.add_child(env)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-38,-32,0);sun.light_color=Color("#fff0d8");sun.light_energy=.89;sun.shadow_enabled=true;root.add_child(sun)
 var cam:=Camera3D.new();cam.fov=62.;cam.far=130.;root.add_child(cam);cam.current=true
 var views:=[["court-overview",Vector3(-125.,-15.,-53.),Vector3(-107.,-27.5,-68.)],["play-court",Vector3(-115.,-29.7,-63.1),Vector3(-108.5,-30.8,-69.2)],["watchtower",Vector3(-108.,-25.5,-59.),Vector3(-101.8,-25.5,-69.1)]]
 for row in views:
  cam.look_at_from_position(row[1],row[2])
  for i in 5:await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(dest.path_join(row[0]+".png"));print("JADE PLAY COURT VIEW ",row[0])
 quit()
