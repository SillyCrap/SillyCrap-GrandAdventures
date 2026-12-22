extends SceneTree
## Matched production Summit Camp pine stand, before/after detailed native spruce.
func _initialize()->void:call_deferred("run")
func run()->void:
 var args:=OS.get_cmdline_user_args()
 if args.is_empty() or DisplayServer.get_name()=="headless":quit(2);return
 var dest:=args[0];DirAccess.make_dir_recursive_absolute(dest);root.size=Vector2i(1280,800)
 var file:=FileAccess.open("/tmp/summit-camp-native-terrain.bin",FileAccess.READ)
 if file==null:printerr("Run Summit Camp foot QA with --sample first");quit(3);return
 var data:Dictionary=file.get_var()
 var ts=load("res://scripts/terrain.gd");var t=ts.new()
 t.heights=data.heights;t.w=data.w;t.d=data.d;t.floors=data.floors
 var vv:PackedVector3Array=data.vertices
 var rw:int=(t.w-1)*t.SUB+1;var step:float=t.STEP/t.SUB
 ts._cache[str(t.floors.hash())]=[null,t.heights,t.w,t.d,vv]
 var paths=load("res://scripts/paths.gd");var glacier=load("res://scripts/glacier_tarn.gd")
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var i0:=floori((-38.-t.X0)/step);var i1:=ceili((38.-t.X0)/step)
 var j0:=floori((-238.-t.Z0)/step);var j1:=ceili((-143.-t.Z0)/step)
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
 var level=load("res://scripts/level.gd").new();level._materials()
 level.snow_ground=load("res://scripts/snow_ground.gd").new();level.add_child(level.snow_ground)
 level.ground(Vector3(-12,13,-190),Vector3(12,13,-166),true)
 level._walkways()
 level._trees(false)
 load("res://scripts/decor.gd").flags(level,Vector3(-10,18,-182),Vector3(10,18,-186))
 root.add_child(level)
 if "--before" not in args:
  load("res://scripts/summit_waystation.gd").attach(level,level.snow_ground)
 level.snow_ground._upload_trail()
 load("res://scripts/summit_cliff_relief.gd").install(level,t)
 var env:=WorldEnvironment.new();env.environment=Environment.new()
 env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color("#aebbcf")
 env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color("#d0e0ee");env.environment.ambient_light_energy=.52
 root.add_child(env)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-42,-34,0);sun.light_color=Color("#ffead0");sun.light_energy=.72;sun.shadow_enabled=true;root.add_child(sun)
 var cam:=Camera3D.new();cam.fov=60.;cam.far=130.;root.add_child(cam);cam.current=true
 var cameras:=[["spruce-stand",Vector3(3.7,14.88,-176.45),Vector3(10.0,15.37,-176.45)],["old-landing",Vector3(3.4,14.64,-170.9),Vector3(6.30,14.4,-170.8)],["camp-overview",Vector3(-5.1,17.8,-166.5),Vector3(3.3,14.2,-176.8)]]
 for phase in ["before","after"]:
  if phase=="after":
   var changed:=0
   for tree in level.get_children():
    if tree is StaticBody3D and tree.has_method("upgrade_summit") and tree.position.z < -165.5 and tree.position.z > -190. and absf(tree.position.y-13.)<.01:
     tree.upgrade_summit();changed+=1
   print("SUMMIT SPRUCE VIEWS changed ",changed)
  for row in cameras:
   cam.position=row[1];cam.look_at(row[2])
   for i in 5:await process_frame
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png(dest.path_join(phase+"-"+row[0]+".png"));print("SUMMIT SPRUCE VIEW ",phase," ",row[0])
 quit()
