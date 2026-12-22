extends SceneTree
## Native scoped construction views using actual production terrain samples,
## actual north gate, and real forest placement. No pretend full gameplay.
func _initialize()->void:call_deferred("run")
func run()->void:
 var args:=OS.get_cmdline_user_args()
 if args.is_empty() or DisplayServer.get_name()=="headless":quit(2);return
 var dest:=args[0];DirAccess.make_dir_recursive_absolute(dest)
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.size=Vector2i(1280,800)
 var before:bool="--before" in args
 var file:=FileAccess.open("/tmp/lantern-commons-native-terrain.bin" if before else "/tmp/jade-north-new-terrain.bin",FileAccess.READ)
 if file==null:printerr("Need actual prepared terrain samples");quit(3);return
 var data:Dictionary=file.get_var()
 var ts=load("res://scripts/terrain.gd");var t=ts.new()
 t.heights=data.heights;t.w=data.w;t.d=data.d;t.floors=data.floors
 var vv:PackedVector3Array=data.vertices
 var rw:int=(t.w-1)*t.SUB+1;var step:float=t.STEP/t.SUB
 ts._cache[str(t.floors.hash())]=[null,t.heights,t.w,t.d,vv]
 var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var i0:=floori((-151.-t.X0)/step);var i1:=ceili((-78.-t.X0)/step)
 var j0:=floori((-141.-t.Z0)/step);var j1:=ceili((-78.-t.Z0)/step)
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
 var gate=load("res://scripts/jade_heritage.gd").gateway(6.,5.,"NORTH GATE");gate.position=Vector3(-119.,-32.,-92.3);valley.add_child(gate)
 valley._forest(t,not before)
 var ward
 if not before:
  ward=load("res://scripts/jade_north_ward.gd").new().build(t);valley.add_child(ward)
  # Use the exact real existing rigs as visual fixtures at the real
  # authored vendor stops (the actual animated behavior is tested in Main).
  for i in ward.vendors.size():
   var spot:Array=ward.vendors[i]
   var model=["rat","ram","ralph"][i]
   var scene=load("res://assets/models/folk/%s.glb"%model)
   if scene:
    var n=scene.instantiate();n.position=spot[1];n.rotation.y=spot[2];n.scale=Vector3.ONE*.80;valley.add_child(n)
 var env:=WorldEnvironment.new();env.environment=Environment.new();env.environment.background_mode=Environment.BG_COLOR
 env.environment.background_color=Color("#acbfd0");env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color("#d4dce6");env.environment.ambient_light_energy=.63
 env.environment.fog_enabled=true;env.environment.fog_density=.012;env.environment.fog_light_color=Color("#b2c4d3")
 root.add_child(env)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-38,-32,0);sun.light_color=Color("#fff0d8");sun.light_energy=.89;sun.shadow_enabled=true;root.add_child(sun)
 var cam:=Camera3D.new();cam.fov=62.;cam.far=130.;root.add_child(cam);cam.current=true
 var views:=[["gate-branch",Vector3(-119.,-30.25,-93.8),Vector3(-109.9,-30.,-105.)],["wide-ward",Vector3(-124.,-17.4,-94.0),Vector3(-107.,-31.,-108.0)],["market-street",Vector3(-105.7,-29.65,-99.2),Vector3(-111.,-29.7,-108.)]]
 for row in views:
  cam.look_at_from_position(row[1],row[2])
  for i in 5:await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(dest.path_join(row[0]+".png"));print("NORTH WARD VIEW ",row[0])
 quit()
