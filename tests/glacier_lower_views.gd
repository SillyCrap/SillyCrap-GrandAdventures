extends SceneTree
## Actual sampled production terrain and Glacier builder, local shore only.
class FixtureHost extends Node:
 var force_mobile_budget:=true
func _initialize()->void:call_deferred("run")
func run()->void:
 var args:=OS.get_cmdline_user_args()
 if args.is_empty() or DisplayServer.get_name()=="headless":quit(2);return
 var dest:=args[0];DirAccess.make_dir_recursive_absolute(dest);root.size=Vector2i(832,520) if "--entry-only" in args else Vector2i(1280,800)
 var file:=FileAccess.open("/tmp/glacier-lower-native-terrain.bin",FileAccess.READ)
 if file==null:printerr("Run lower Glacier survey first");quit(3);return
 var data:Dictionary=file.get_var()
 var ts=load("res://scripts/terrain.gd");var t=ts.new()
 t.heights=data.heights;t.w=data.w;t.d=data.d;t.floors=data.floors
 var vv:PackedVector3Array=data.vertices
 var rw:int=(t.w-1)*t.SUB+1;var step:float=t.STEP/t.SUB
 ts._cache[str(t.floors.hash())]=[null,t.heights,t.w,t.d,vv]
 var paths=load("res://scripts/paths.gd");var glacier=load("res://scripts/glacier_tarn.gd")
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var i0:=floori((45.-t.X0)/step);var i1:=ceili((126.-t.X0)/step)
 var j0:=floori((-42.-t.Z0)/step);var j1:=ceili((28.-t.Z0)/step)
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
 var site=glacier.new().build(t);root.add_child(site)
 var host:=FixtureHost.new();root.add_child(host)
 var sluice=site.get_node("GlacierMeltwaterSluice")
 sluice._host=host;sluice.set_physics_process(false);sluice._start_race();sluice.wooden_float.freeze=true
 var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR
 env.environment.background_color=Color("#aebbcf");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.environment.ambient_light_color=Color("#d0e0ee");env.environment.ambient_light_energy=.55
 env.environment.fog_enabled=true;env.environment.fog_density=.009;env.environment.fog_light_color=Color("#b4c7d6")
 root.add_child(env)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-42,-34,0);sun.light_color=Color("#ffead0");sun.light_energy=.83;sun.shadow_enabled=true;root.add_child(sun)
 var cam:=Camera3D.new();cam.fov=60.;cam.far=120.;root.add_child(cam);cam.current=true
 var cameras:=[["south-bank",Vector2(76,13),Vector3(79,20.8,6)],["west-bank",Vector2(68.5,8),Vector3(78,20.7,8)],["overview",Vector2(70.,-3.),Vector3(81,22,7)],["route-entry",Vector2(65.5,-1.7),Vector3(69,22.5,4.2)],["raised-view",Vector2(66.,5.),Vector3(74.,20.5,8.)]]
 for row in cameras:
  if "--entry-only" in args and row[0]!="route-entry":continue
  var p:Vector2=row[1];var y:float=t.visual_surface_y(p.x,p.y,vv)
  print("GLACIER VIEW eye ",p," y=",y)
  cam.look_at_from_position(Vector3(p.x,y+(7.2 if row[0]=="raised-view" else 1.75),p.y),row[2])
  for i in 6:await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(dest.path_join(row[0]+".png"));print("GLACIER VIEW ",row[0])
 quit()
